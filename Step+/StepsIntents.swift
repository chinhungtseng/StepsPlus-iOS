import AppIntents
import HealthKit

// 1. The Action
struct QuickInjectIntent: AppIntent {
    static var title: LocalizedStringResource = "Inject Custom Steps"
    static var description = IntentDescription("Asks for a step count and confirms before injecting.")

    @Parameter(
        title: "Step Count",
        description: "How many steps to inject?",
        requestValueDialog: "How many steps would you like to add?"
    )
    var stepCount: Int

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard stepCount > 0 else {
            return .result(dialog: "Step count must be greater than 0.")
        }

        let maxSteps = Int(StepManager.maxSingleInjection)
        guard stepCount <= maxSteps else {
            return .result(dialog: "Step count cannot exceed the single-injection limit of \(maxSteps.formatted(.number)) steps.")
        }

        guard HKHealthStore.isHealthDataAvailable() else {
            return .result(dialog: "Error: HealthKit is not available on this device.")
        }

        try await requestConfirmation(
            actionName: .add,
            dialog: "Are you sure you want to add \(stepCount.formatted(.number)) steps to Apple Health?"
        )

        let result = await StepManager.shared.injectSafely(steps: Double(stepCount))

        if result.success {
            if let warning = result.warning {
                return .result(dialog: "Added \(stepCount.formatted(.number)) steps. Notice: \(warning)")
            }
            return .result(dialog: "Successfully added \(stepCount.formatted(.number)) steps!")
        } else {
            let reason = result.message ?? "Injection failed. Ensure phone is unlocked and Health permissions are granted."
            return .result(dialog: "\(reason)")
        }
    }
}

// 2. The Provider
struct StepsShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: QuickInjectIntent(),
            phrases: [
                "Inject steps in \(.applicationName)"
            ],
            shortTitle: "Custom Inject",
            systemImageName: "figure.walk.circle.fill"
        )
    }
}
