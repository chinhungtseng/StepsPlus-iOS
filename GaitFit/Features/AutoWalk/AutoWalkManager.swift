import ActivityKit
import Foundation
import OSLog
import Observation
import UIKit
import UserNotifications

@MainActor
private final class WalkLiveActivityController {
    private var activity: Activity<WalkAttributes>?

    nonisolated deinit {}

    func start(
        targetTotal: Int,
        timeText: String,
        steps: Int,
        endDate: Date?,
        isPaused: Bool,
        logger: Logger
    ) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = WalkAttributes(targetTotal: targetTotal)
        let initialState = WalkAttributes.ContentState(
            timeRemaining: timeText,
            stepsInjected: steps,
            endDate: endDate,
            isPaused: isPaused
        )

        Task { @MainActor [weak self] in
            for existing in Activity<WalkAttributes>.activities {
                await existing.end(nil, dismissalPolicy: .immediate)
            }

            let content = ActivityContent(state: initialState, staleDate: nil)
            do {
                self?.activity = try Activity.request(attributes: attributes, content: content)
            } catch {
                logger.error("Failed to request Live Activity.")
            }
        }
    }

    func update(timeText: String, steps: Int, endDate: Date?, isPaused: Bool) {
        guard let activity else { return }
        Task { @MainActor in
            let state = WalkAttributes.ContentState(
                timeRemaining: timeText,
                stepsInjected: steps,
                endDate: endDate,
                isPaused: isPaused
            )
            let content = ActivityContent(state: state, staleDate: nil)
            await activity.update(content)
        }
    }

    func end(finalSteps: Int) {
        let activityToEnd = activity
        activity = nil
        Task { @MainActor in
            let finalState = WalkAttributes.ContentState(
                timeRemaining: "Finished",
                stepsInjected: finalSteps,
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
    }
}

@MainActor
@Observable
final class AutoWalkManager {
    static let shared = AutoWalkManager()
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.chinhungtseng.GaitFit",
        category: "AutoWalk"
    )
    private static let completionNotificationIdentifier = "gaitfit.autowalk.completion"

    var minutesString: String = "30"
    var stepsPerMinuteString: String = "100"

    private(set) var isRunning: Bool = false
    private(set) var isPaused: Bool = false
    private(set) var timeRemaining: TimeInterval = 0
    private(set) var totalStepsInjected: Double = 0
    private(set) var actuallyInjectedToHealthKit: Double = 0
    private(set) var targetTotalSteps: Int = 0

    var showAlert: Bool = false
    var alertMessage: String = ""
    var showWarningAlert: Bool = false
    var warningMessage: String = ""

    @ObservationIgnored private let stepManager: StepManager
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let nowProvider: () -> Date
    @ObservationIgnored private let varianceProvider: () -> Double
    @ObservationIgnored private var idleTimerControlEnabled: Bool
    @ObservationIgnored private var liveActivityEnabled: Bool
    @ObservationIgnored private var notificationsEnabled: Bool
    @ObservationIgnored private var scheduleTimersAutomatically: Bool

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private let liveActivityController = WalkLiveActivityController()
    @ObservationIgnored private var targetEndDate: Date?
    @ObservationIgnored private var sessionRate: Double = 0
    @ObservationIgnored private var sessionDuration: TimeInterval = 0
    @ObservationIgnored private var sessionMinutesLabel: String = ""
    @ObservationIgnored private var lastBatchTime: Date?
    @ObservationIgnored private var lastLiveActivityUpdate: Date?
    @ObservationIgnored private var hasShownThresholdWarning: Bool = false
    @ObservationIgnored private var hasCheckedRestoration: Bool = false

    enum StorageKey {
        static let isRunning = "saved_isRunning"
        static let timeRemaining = "saved_timeRemaining"
        static let totalSteps = "saved_totalSteps"
        static let injectedUI = "saved_injectedUI"
        static let injectedHK = "saved_injectedHK"
        static let rate = "saved_rate"
        static let minutesString = "saved_minutesString"
        static let rateString = "saved_rateString"
    }

    init(
        stepManager: StepManager = .shared,
        defaults: UserDefaults = .standard,
        nowProvider: @escaping () -> Date = Date.init,
        varianceProvider: @escaping () -> Double = { Double.random(in: 0.85...1.15) },
        idleTimerControlEnabled: Bool = true,
        liveActivityEnabled: Bool = true,
        notificationsEnabled: Bool = true,
        scheduleTimersAutomatically: Bool = true
    ) {
        self.stepManager = stepManager
        self.defaults = defaults
        self.nowProvider = nowProvider
        self.varianceProvider = varianceProvider
        self.idleTimerControlEnabled = idleTimerControlEnabled
        self.liveActivityEnabled = liveActivityEnabled
        self.notificationsEnabled = notificationsEnabled
        self.scheduleTimersAutomatically = scheduleTimersAutomatically
    }

    nonisolated deinit {}

    #if DEBUG
        func configureForUITesting() {
            idleTimerControlEnabled = false
            liveActivityEnabled = false
            notificationsEnabled = false
            hasCheckedRestoration = true
        }
    #endif

    static func clearSavedCheckpoint(in defaults: UserDefaults = .standard) {
        defaults.set(false, forKey: StorageKey.isRunning)
        defaults.set(0.0, forKey: StorageKey.timeRemaining)
        defaults.set(0, forKey: StorageKey.totalSteps)
        defaults.set(0.0, forKey: StorageKey.injectedUI)
        defaults.set(0.0, forKey: StorageKey.injectedHK)
        defaults.set(0.0, forKey: StorageKey.rate)
        defaults.set("", forKey: StorageKey.minutesString)
        defaults.set("", forKey: StorageKey.rateString)
    }

    var projectedTotalSteps: Int {
        StepInputValidator.projectedWalkSteps(
            minutesText: minutesString,
            paceText: stepsPerMinuteString
        )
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
        let mins = Double(minutesString.trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
        guard mins.isFinite, mins > 0 else { return 0 }
        return min(mins, StepInputValidator.maxWalkDurationMinutes) * 60
    }

    func restoreSessionIfNeeded() {
        guard !hasCheckedRestoration else { return }
        hasCheckedRestoration = true
        guard !isRunning, timer == nil else { return }

        let savedRunning = defaults.bool(forKey: StorageKey.isRunning)
        let savedRemaining = defaults.double(forKey: StorageKey.timeRemaining)
        let savedRate = defaults.double(forKey: StorageKey.rate)

        guard savedRunning, savedRemaining.isFinite, savedRemaining > 0, savedRate.isFinite, savedRate > 0 else {
            return
        }

        minutesString = defaults.string(forKey: StorageKey.minutesString) ?? "30"
        stepsPerMinuteString = defaults.string(forKey: StorageKey.rateString) ?? "100"
        timeRemaining = savedRemaining
        totalStepsInjected = max(0, defaults.double(forKey: StorageKey.injectedUI))
        actuallyInjectedToHealthKit = max(0, defaults.double(forKey: StorageKey.injectedHK))
        targetTotalSteps = max(1, defaults.integer(forKey: StorageKey.totalSteps))
        sessionRate = min(savedRate, StepInputValidator.maxWalkPaceSPM)
        sessionDuration = max(savedRemaining, (Double(minutesString) ?? 0) * 60)
        sessionMinutesLabel = minutesString

        beginEngine(startPaused: true)
    }

    func startWalk() {
        guard projectedTotalSteps > 0,
            let rawMinutes = Double(minutesString.trimmingCharacters(in: .whitespacesAndNewlines)),
            rawMinutes.isFinite, rawMinutes > 0,
            let rawRate = Double(stepsPerMinuteString.trimmingCharacters(in: .whitespacesAndNewlines)),
            rawRate.isFinite, rawRate > 0
        else {
            return
        }

        if notificationsEnabled {
            requestNotificationPermissionIfNeeded()
        }

        let clampedMinutes = min(rawMinutes, StepInputValidator.maxWalkDurationMinutes)
        let clampedRate = min(rawRate, StepInputValidator.maxWalkPaceSPM)

        sessionRate = clampedRate
        sessionDuration = clampedMinutes * 60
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

        Self.clearSavedCheckpoint(in: defaults)
        cancelScheduledCompletionNotification()
        syncIdleTimer()

        if liveActivityEnabled {
            liveActivityController.end(finalSteps: finalDisplaySteps)
        }

        return savedSteps
    }

    /// Catches up any wall-clock elapsed time when returning to the foreground.
    func handleSceneDidBecomeActive() {
        if isRunning && !isPaused {
            handleTick()
        }
        syncIdleTimer()
    }

    func refreshIdleTimer() {
        syncIdleTimer()
    }

    func formattedTime(_ totalSeconds: TimeInterval) -> String {
        guard totalSeconds.isFinite else { return "00:00" }
        let clamped = max(0, Int(totalSeconds.rounded(.up)))
        let seconds = clamped % 60
        let minutes = clamped / 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Processes a single wall-clock tick; exposed internally so unit tests can simulate exact time steps.
    func handleTick() {
        guard isRunning, !isPaused, let endDate = targetEndDate else { return }

        let now = nowProvider()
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

        let settings = AppSettingsReader.load(from: defaults)

        // 1. HealthKit batch write every ~10s of wall-clock time or on final tick
        let elapsedSinceBatch = lastBatchTime.map { now.timeIntervalSince($0) } ?? 10.0
        if elapsedSinceBatch >= 10.0 || isFinalTick {
            lastBatchTime = now
            let remainingToInject = max(0, targetAsDouble - actuallyInjectedToHealthKit)
            let stepsToInject: Double

            if isFinalTick {
                stepsToInject = remainingToInject.rounded()
            } else {
                let variance = settings.humanizeData ? varianceProvider() : 1.0
                let rawBatch = (stepsPerSecond * elapsedSinceBatch * variance).rounded()
                stepsToInject = min(remainingToInject, rawBatch)
            }

            saveCheckpoint(isRunning: true)

            if stepsToInject > 0 {
                actuallyInjectedToHealthKit += stepsToInject
                saveCheckpoint(isRunning: true)

                let targetCopy = targetTotalSteps
                let minutesCopy = sessionMinutesLabel

                stepManager.injectSafely(steps: stepsToInject) { [weak self] result in
                    guard let self else { return }
                    if result.success {
                        if isFinalTick {
                            self.triggerCompletionBanner(steps: targetCopy, minutes: minutesCopy)
                            self.stopWalk()
                        } else if let warningText = result.warning, !self.hasShownThresholdWarning {
                            self.hasShownThresholdWarning = true
                            self.pauseWalk(updateActivity: true)
                            self.warningMessage = warningText
                            self.showWarningAlert = true
                        }
                    } else {
                        self.actuallyInjectedToHealthKit = max(
                            0,
                            self.actuallyInjectedToHealthKit - stepsToInject
                        )
                        self.saveCheckpoint(isRunning: true)
                        self.stopWalk()
                        self.alertMessage =
                            result.message
                            ?? L10n.string(.failedInjectSteps, defaults: self.defaults)
                        self.showAlert = true
                    }
                }
            } else if isFinalTick {
                triggerCompletionBanner(steps: targetTotalSteps, minutes: sessionMinutesLabel)
                stopWalk()
            }
        }

        // 2. Live Activity step sync (countdown itself is driven natively by iOS via endDate)
        if !isFinalTick && liveActivityEnabled {
            let interval = Double(settings.liveActivityInterval)
            let elapsedSinceLiveUpdate = lastLiveActivityUpdate.map { now.timeIntervalSince($0) } ?? interval
            if elapsedSinceLiveUpdate >= interval {
                lastLiveActivityUpdate = now
                pushLiveActivityUpdate(timeText: formattedTime(remaining), endDate: endDate, paused: false)
            }
        }
    }

    // --- PRIVATE ENGINE ---

    private func beginEngine(startPaused: Bool) {
        timer?.invalidate()
        timer = nil

        hasShownThresholdWarning = false
        isRunning = true
        isPaused = startPaused

        let now = nowProvider()
        if startPaused {
            targetEndDate = nil
            lastBatchTime = nil
            lastLiveActivityUpdate = nil
            cancelScheduledCompletionNotification()
        } else {
            targetEndDate = now.addingTimeInterval(timeRemaining)
            lastBatchTime = now
            lastLiveActivityUpdate = now
            scheduleCompletionNotification(in: timeRemaining, steps: targetTotalSteps, minutes: sessionMinutesLabel)
        }
        syncIdleTimer()

        startLiveActivityIfEnabled(startPaused: startPaused)
        if scheduleTimersAutomatically {
            scheduleTickTimer()
        }
    }

    private func pauseWalk(updateActivity: Bool) {
        if let endDate = targetEndDate {
            timeRemaining = max(0, endDate.timeIntervalSince(nowProvider()))
        }
        isPaused = true
        targetEndDate = nil
        lastBatchTime = nil
        cancelScheduledCompletionNotification()
        syncIdleTimer()
        saveCheckpoint(isRunning: true)

        if updateActivity {
            pushLiveActivityUpdate(timeText: "Paused", endDate: nil, paused: true)
        }
    }

    private func resumeWalk() {
        let now = nowProvider()
        isPaused = false
        targetEndDate = now.addingTimeInterval(timeRemaining)
        lastBatchTime = now
        lastLiveActivityUpdate = now
        scheduleCompletionNotification(in: timeRemaining, steps: targetTotalSteps, minutes: sessionMinutesLabel)
        syncIdleTimer()
        pushLiveActivityUpdate(
            timeText: formattedTime(timeRemaining),
            endDate: targetEndDate,
            paused: false
        )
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

    private func startLiveActivityIfEnabled(startPaused: Bool) {
        guard liveActivityEnabled else { return }
        let settings = AppSettingsReader.load(from: defaults)
        guard settings.enableLiveActivity else { return }

        liveActivityController.start(
            targetTotal: targetTotalSteps,
            timeText: startPaused ? "Paused" : formattedTime(timeRemaining),
            steps: Int(totalStepsInjected.rounded()),
            endDate: startPaused ? nil : targetEndDate,
            isPaused: startPaused,
            logger: Self.logger
        )
    }

    private func pushLiveActivityUpdate(timeText: String, endDate: Date?, paused: Bool) {
        guard liveActivityEnabled else { return }
        liveActivityController.update(
            timeText: timeText,
            steps: Int(totalStepsInjected.rounded()),
            endDate: endDate,
            isPaused: paused
        )
    }

    private func saveCheckpoint(isRunning: Bool) {
        defaults.set(isRunning, forKey: StorageKey.isRunning)
        defaults.set(timeRemaining, forKey: StorageKey.timeRemaining)
        defaults.set(targetTotalSteps, forKey: StorageKey.totalSteps)
        defaults.set(totalStepsInjected, forKey: StorageKey.injectedUI)
        defaults.set(actuallyInjectedToHealthKit, forKey: StorageKey.injectedHK)
        defaults.set(sessionRate, forKey: StorageKey.rate)
        defaults.set(minutesString, forKey: StorageKey.minutesString)
        defaults.set(stepsPerMinuteString, forKey: StorageKey.rateString)
    }

    private func syncIdleTimer() {
        guard idleTimerControlEnabled else { return }
        let keepAwake = AppSettingsReader.load(from: defaults).keepScreenAwake
        UIApplication.shared.isIdleTimerDisabled = isRunning && !isPaused && keepAwake
    }

    private func requestNotificationPermissionIfNeeded() {
        Task { @MainActor in
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            guard settings.authorizationStatus == .notDetermined else { return }
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        }
    }

    private func scheduleCompletionNotification(in seconds: TimeInterval, steps: Int, minutes: String) {
        guard notificationsEnabled, seconds.isFinite, seconds >= 1 else { return }
        cancelScheduledCompletionNotification()
        let lang = AppLanguage.current(from: defaults)
        let content = UNMutableNotificationContent()
        content.title = lang.str(.autoWalkCompleteTitle)
        content.body = L10n.autoWalkCompleteBody(steps: steps, minutes: minutes, language: lang)
        content.sound = UNNotificationSound.default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.completionNotificationIdentifier,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelScheduledCompletionNotification() {
        guard notificationsEnabled else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [Self.completionNotificationIdentifier]
        )
    }

    private func triggerCompletionBanner(steps: Int, minutes: String) {
        guard notificationsEnabled else { return }
        cancelScheduledCompletionNotification()
        let lang = AppLanguage.current(from: defaults)
        let content = UNMutableNotificationContent()
        content.title = lang.str(.autoWalkCompleteTitle)
        content.body = L10n.autoWalkCompleteBody(steps: steps, minutes: minutes, language: lang)
        content.sound = UNNotificationSound.default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}
