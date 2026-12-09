import ActivityKit
import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class AutoWalkManager {
    static let shared = AutoWalkManager()

    var minutesString: String = "30"
    var stepsPerMinuteString: String = "100"

    private(set) var isRunning: Bool = false
    private(set) var isPaused: Bool = false
    private(set) var timeRemaining: TimeInterval = 0
    private(set) var totalStepsInjected: Double = 0
    private(set) var actuallyInjectedToHealthKit: Double = 0
    private(set) var targetTotalSteps: Int = 0

    // Alerts
    var showAlert: Bool = false
    var alertMessage: String = ""
    var showWarningAlert: Bool = false
    var warningMessage: String = ""

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var liveActivity: Activity<WalkAttributes>?
    @ObservationIgnored private var targetEndDate: Date?
    @ObservationIgnored private var sessionRate: Double = 0
    @ObservationIgnored private var sessionDuration: TimeInterval = 0
    @ObservationIgnored private var sessionMinutesLabel: String = ""
    @ObservationIgnored private var lastBatchTime: Date?
    @ObservationIgnored private var lastLiveActivityUpdate: Date?
    @ObservationIgnored private var hasShownThresholdWarning: Bool = false
    @ObservationIgnored private var hasCheckedRestoration: Bool = false

    private enum StorageKey {
        static let isRunning = "saved_isRunning"
        static let timeRemaining = "saved_timeRemaining"
        static let totalSteps = "saved_totalSteps"
        static let injectedUI = "saved_injectedUI"
        static let injectedHK = "saved_injectedHK"
        static let rate = "saved_rate"
        static let minutesString = "saved_minutesString"
        static let rateString = "saved_rateString"
    }

    var projectedTotalSteps: Int {
        guard let mins = Double(minutesString),
              let rate = Double(stepsPerMinuteString),
              mins > 0, rate > 0 else {
            return 0
        }
        let product = mins * rate
        guard product.isFinite, product <= Double(Int.max) else {
            return Int(StepManager.maxSingleInjection)
        }
        return Int(product.rounded())
    }

    var dialProgress: CGFloat {
        guard isRunning else { return 0 }
        let total = max(1.0, Double(targetTotalSteps > 0 ? targetTotalSteps : projectedTotalSteps))
        return CGFloat(min(1.0, max(0.02, totalStepsInjected / total)))
    }

    var displaySeconds: TimeInterval {
        if isRunning {
            return timeRemaining
        }
        return (Double(minutesString) ?? 0) * 60
    }

    func restoreSessionIfNeeded() {
        guard !hasCheckedRestoration else { return }
        hasCheckedRestoration = true
        guard !isRunning, timer == nil else { return }

        let defaults = UserDefaults.standard
        let savedRunning = defaults.bool(forKey: StorageKey.isRunning)
        let savedRemaining = defaults.double(forKey: StorageKey.timeRemaining)
        let savedRate = defaults.double(forKey: StorageKey.rate)

        guard savedRunning, savedRemaining > 0, savedRate > 0 else { return }

        minutesString = defaults.string(forKey: StorageKey.minutesString) ?? "30"
        stepsPerMinuteString = defaults.string(forKey: StorageKey.rateString) ?? "100"
        timeRemaining = savedRemaining
        totalStepsInjected = defaults.double(forKey: StorageKey.injectedUI)
        actuallyInjectedToHealthKit = defaults.double(forKey: StorageKey.injectedHK)
        targetTotalSteps = max(1, defaults.integer(forKey: StorageKey.totalSteps))
        sessionRate = savedRate
        sessionDuration = max(savedRemaining, (Double(minutesString) ?? 0) * 60)
        sessionMinutesLabel = minutesString

        beginEngine(startPaused: true)
    }

    func startWalk() {
        guard projectedTotalSteps > 0,
              let minutes = Double(minutesString), minutes > 0,
              let parsedRate = Double(stepsPerMinuteString), parsedRate > 0 else {
            return
        }

        // Contextual permission priming: ask for notification banner only when the user actually starts a walk
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }

        sessionRate = parsedRate
        sessionDuration = minutes * 60
        sessionMinutesLabel = minutesString
        targetTotalSteps = projectedTotalSteps
        timeRemaining = sessionDuration
        totalStepsInjected = 0
        actuallyInjectedToHealthKit = 0

        saveCheckpoint(isRunning: true)
        beginEngine(startPaused: false)
    }

    func togglePause() {
        guard isRunning else { return }
        if isPaused {
            resumeWalk()
        } else {
            pauseWalk(updateActivity: true)
        }
    }

    func resumeFromWarning() {
        guard isRunning, isPaused else { return }
        resumeWalk()
    }

    @discardableResult
    func stopWalk() -> Int {
        let savedSteps = Int(actuallyInjectedToHealthKit.rounded())
        let finalDisplaySteps = Int(totalStepsInjected.rounded())
        let activityToEnd = liveActivity
        liveActivity = nil

        timer?.invalidate()
        timer = nil
        targetEndDate = nil
        lastBatchTime = nil
        lastLiveActivityUpdate = nil

        isRunning = false
        isPaused = false
        timeRemaining = 0
        totalStepsInjected = 0
        actuallyInjectedToHealthKit = 0
        targetTotalSteps = 0

        clearCheckpoint()
        BackgroundAudioManager.shared.stop()

        Task { @MainActor in
            let finalState = WalkAttributes.ContentState(
                timeRemaining: "Finished",
                stepsInjected: finalDisplaySteps,
                endDate: nil,
                isPaused: true
            )
            let content = ActivityContent(state: finalState, staleDate: nil)
            if let activityToEnd {
                await activityToEnd.end(content, dismissalPolicy: .immediate)
            }
            for remaining in Activity<WalkAttributes>.activities {
                await remaining.end(content, dismissalPolicy: .immediate)
            }
        }

        return savedSteps
    }

    func formattedTime(_ totalSeconds: TimeInterval) -> String {
        let clamped = max(0, Int(totalSeconds.rounded(.up)))
        let seconds = clamped % 60
        let minutes = clamped / 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    // --- PRIVATE ENGINE ---

    private func beginEngine(startPaused: Bool) {
        timer?.invalidate()
        timer = nil

        hasShownThresholdWarning = false
        isRunning = true
        isPaused = startPaused

        let now = Date()
        if startPaused {
            targetEndDate = nil
            lastBatchTime = nil
            lastLiveActivityUpdate = nil
            BackgroundAudioManager.shared.stop()
        } else {
            targetEndDate = now.addingTimeInterval(timeRemaining)
            lastBatchTime = now
            lastLiveActivityUpdate = now
            BackgroundAudioManager.shared.start()
        }

        startLiveActivityIfEnabled(startPaused: startPaused)
        scheduleTickTimer()
    }

    private func pauseWalk(updateActivity: Bool) {
        if let endDate = targetEndDate {
            timeRemaining = max(0, endDate.timeIntervalSinceNow)
        }
        isPaused = true
        targetEndDate = nil
        lastBatchTime = nil
        BackgroundAudioManager.shared.stop()
        saveCheckpoint(isRunning: true)

        if updateActivity {
            pushLiveActivityUpdate(timeText: "Paused", endDate: nil, paused: true)
        }
    }

    private func resumeWalk() {
        let now = Date()
        isPaused = false
        targetEndDate = now.addingTimeInterval(timeRemaining)
        lastBatchTime = now
        lastLiveActivityUpdate = now
        BackgroundAudioManager.shared.start()
        pushLiveActivityUpdate(timeText: formattedTime(timeRemaining), endDate: targetEndDate, paused: false)
    }

    private func scheduleTickTimer() {
        let newTimer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleTick()
            }
        }
        newTimer.tolerance = 0.1
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }

    private func handleTick() {
        guard isRunning, !isPaused, let endDate = targetEndDate else { return }

        let now = Date()
        let remaining = max(0, endDate.timeIntervalSince(now))
        timeRemaining = remaining

        let targetAsDouble = Double(targetTotalSteps)
        let elapsed = max(0, sessionDuration - remaining)
        let stepsPerSecond = sessionRate / 60.0
        totalStepsInjected = min(targetAsDouble, elapsed * stepsPerSecond)

        let isFinalTick = (remaining <= 0)
        if isFinalTick {
            timer?.invalidate()
            timer = nil
            targetEndDate = nil
        }

        // 1. HEALTHKIT BATCH WRITE (Every ~10s of wall-clock time or on final tick)
        let elapsedSinceBatch = lastBatchTime.map { now.timeIntervalSince($0) } ?? 10.0
        if elapsedSinceBatch >= 10.0 || isFinalTick {
            lastBatchTime = now
            let remainingToInject = max(0, targetAsDouble - actuallyInjectedToHealthKit)
            let stepsToInject: Double

            if isFinalTick {
                stepsToInject = remainingToInject.rounded()
            } else {
                // Read humanizeData dynamically so mid-walk setting toggles apply immediately
                let humanize = (UserDefaults.standard.object(forKey: "humanizeData") as? Bool) ?? true
                let variance = humanize ? Double.random(in: 0.85...1.15) : 1.0
                let rawBatch = (stepsPerSecond * elapsedSinceBatch * variance).rounded()
                stepsToInject = min(remainingToInject, rawBatch)
            }

            saveCheckpoint(isRunning: true)

            if stepsToInject > 0 {
                actuallyInjectedToHealthKit += stepsToInject
                saveCheckpoint(isRunning: true)

                let targetCopy = targetTotalSteps
                let minutesCopy = sessionMinutesLabel

                StepManager.shared.injectSafely(steps: stepsToInject) { [weak self] success, errorMessage, warning in
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if success {
                            if isFinalTick {
                                self.triggerCompletionBanner(steps: targetCopy, minutes: minutesCopy)
                                self.stopWalk()
                            } else if let warningText = warning, !self.hasShownThresholdWarning {
                                self.hasShownThresholdWarning = true
                                self.pauseWalk(updateActivity: true)
                                self.warningMessage = warningText
                                self.showWarningAlert = true
                            }
                        } else {
                            self.actuallyInjectedToHealthKit = max(0, self.actuallyInjectedToHealthKit - stepsToInject)
                            self.saveCheckpoint(isRunning: true)
                            self.stopWalk()
                            self.alertMessage = errorMessage ?? "Failed to inject steps."
                            self.showAlert = true
                        }
                    }
                }
            } else if isFinalTick {
                triggerCompletionBanner(steps: targetTotalSteps, minutes: sessionMinutesLabel)
                stopWalk()
            }
        }

        // 2. LIVE ACTIVITY STEP SYNC (Countdown itself is driven natively by iOS via endDate)
        if !isFinalTick {
            let interval = max(1, UserDefaults.standard.object(forKey: "liveActivityInterval") as? Int ?? 15)
            let elapsedSinceLiveUpdate = lastLiveActivityUpdate.map { now.timeIntervalSince($0) } ?? Double(interval)
            if elapsedSinceLiveUpdate >= Double(interval) {
                lastLiveActivityUpdate = now
                pushLiveActivityUpdate(timeText: formattedTime(remaining), endDate: endDate, paused: false)
            }
        }
    }

    private func startLiveActivityIfEnabled(startPaused: Bool) {
        let enabled = (UserDefaults.standard.object(forKey: "enableLiveActivity") as? Bool) ?? true
        guard enabled, ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = WalkAttributes(targetTotal: targetTotalSteps)
        let initialState = WalkAttributes.ContentState(
            timeRemaining: startPaused ? "Paused" : formattedTime(timeRemaining),
            stepsInjected: Int(totalStepsInjected.rounded()),
            endDate: startPaused ? nil : targetEndDate,
            isPaused: startPaused
        )

        Task { @MainActor in
            for existing in Activity<WalkAttributes>.activities {
                await existing.end(nil, dismissalPolicy: .immediate)
            }

            let content = ActivityContent(state: initialState, staleDate: nil)
            do {
                liveActivity = try Activity.request(attributes: attributes, content: content)
            } catch {
                print("Failed Live Activity: \(error)")
            }
        }
    }

    private func pushLiveActivityUpdate(timeText: String, endDate: Date?, paused: Bool) {
        guard let activity = liveActivity else { return }
        let steps = Int(totalStepsInjected.rounded())
        Task { @MainActor in
            let state = WalkAttributes.ContentState(
                timeRemaining: timeText,
                stepsInjected: steps,
                endDate: endDate,
                isPaused: paused
            )
            let content = ActivityContent(state: state, staleDate: nil)
            await activity.update(content)
        }
    }

    private func saveCheckpoint(isRunning: Bool) {
        let defaults = UserDefaults.standard
        defaults.set(isRunning, forKey: StorageKey.isRunning)
        defaults.set(timeRemaining, forKey: StorageKey.timeRemaining)
        defaults.set(targetTotalSteps, forKey: StorageKey.totalSteps)
        defaults.set(totalStepsInjected, forKey: StorageKey.injectedUI)
        defaults.set(actuallyInjectedToHealthKit, forKey: StorageKey.injectedHK)
        defaults.set(sessionRate, forKey: StorageKey.rate)
        defaults.set(minutesString, forKey: StorageKey.minutesString)
        defaults.set(stepsPerMinuteString, forKey: StorageKey.rateString)
    }

    private func clearCheckpoint() {
        let defaults = UserDefaults.standard
        defaults.set(false, forKey: StorageKey.isRunning)
        defaults.set(0.0, forKey: StorageKey.timeRemaining)
        defaults.set(0, forKey: StorageKey.totalSteps)
        defaults.set(0.0, forKey: StorageKey.injectedUI)
        defaults.set(0.0, forKey: StorageKey.injectedHK)
        defaults.set(0.0, forKey: StorageKey.rate)
        defaults.set("", forKey: StorageKey.minutesString)
        defaults.set("", forKey: StorageKey.rateString)
    }

    private func triggerCompletionBanner(steps: Int, minutes: String) {
        let content = UNMutableNotificationContent()
        content.title = "Auto Walk Complete!"
        content.body = "Successfully added \(steps.formatted(.number)) steps over \(minutes) minutes."
        content.sound = UNNotificationSound.default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
