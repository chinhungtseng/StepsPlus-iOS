import AppIntents
import HealthKit

struct QuickInjectIntent: AppIntent {
    static let title: LocalizedStringResource = "Inject Custom Steps"
    static let description = IntentDescription("Asks for a step count and confirms before injecting.")

    @Parameter(
        title: "Step Count",
        description: "How many steps to inject?",
        requestValueDialog: "How many steps would you like to add?"
    )
    var stepCount: Int

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let maxCap = AppSettingsReader.load().maxSingleInjection
        let validatedSteps: Double
        switch StepInputValidator.validateStepCount(stepCount, maxCap: maxCap) {
        case .success(let steps):
            validatedSteps = steps
        case .failure(let error):
            return .result(dialog: "\(error.localizedDescription)")
        }

        guard HKHealthStore.isHealthDataAvailable() else {
            return .result(dialog: "Error: HealthKit is not available on this device.")
        }

        try await requestConfirmation(
            actionName: .add,
            dialog: "Are you sure you want to add \(stepCount.formatted(.number)) steps to Apple Health?"
        )

        let result = await StepManager.shared.injectSafely(steps: validatedSteps)

        if result.success {
            if let warning = result.warning {
                return .result(dialog: "Added \(stepCount.formatted(.number)) steps. Notice: \(warning)")
            }
            return .result(dialog: "Successfully added \(stepCount.formatted(.number)) steps!")
        } else {
            let reason =
                result.message
                ?? "Injection failed. Ensure phone is unlocked and Health permissions are granted."
            return .result(dialog: "\(reason)")
        }
    }
}

struct GaitFitShortcutsProvider: AppShortcutsProvider {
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
