import Foundation

enum StepValidationError: LocalizedError, Equatable, Sendable {
    case invalidNumber
    case nonPositive
    case exceedsSingleInjectionCap(max: Int)

    var errorDescription: String? {
        switch self {
        case .invalidNumber:
            return "Please enter a valid number of steps."
        case .nonPositive:
            return "Steps must be greater than 0."
        case .exceedsSingleInjectionCap(let max):
            return "Step count cannot exceed the single-injection limit of \(max.formatted(.number)) steps."
        }
    }
}

enum StepInputValidator {
    nonisolated static let maxSingleInjection: Double = 50_000
    nonisolated static let maxWalkDurationMinutes: Double = 720
    nonisolated static let maxWalkPaceSPM: Double = 300

    /// Parses and sanitizes user step text, clamping to `maxSingleInjection` when `clampToCap` is true.
    nonisolated static func parseStepCount(
        _ rawText: String,
        clampToCap: Bool = true
    ) -> Result<Double, StepValidationError> {
        let sanitized =
            rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "_", with: "")

        guard !sanitized.isEmpty, let parsed = Double(sanitized), parsed.isFinite else {
            return .failure(.invalidNumber)
        }

        let rounded = parsed.rounded()
        guard rounded > 0 else {
            return .failure(.nonPositive)
        }

        if rounded > maxSingleInjection {
            if clampToCap {
                return .success(maxSingleInjection)
            }
            return .failure(.exceedsSingleInjectionCap(max: Int(maxSingleInjection)))
        }

        return .success(rounded)
    }

    /// Validates an integer step count strictly (used by App Intents and API boundaries).
    nonisolated static func validateStepCount(_ count: Int) -> Result<Double, StepValidationError> {
        guard count > 0 else {
            return .failure(.nonPositive)
        }
        let maxInt = Int(maxSingleInjection)
        guard count <= maxInt else {
            return .failure(.exceedsSingleInjectionCap(max: maxInt))
        }
        return .success(Double(count))
    }

    /// Safely computes projected Auto Walk total steps without integer overflow.
    nonisolated static func projectedWalkSteps(minutesText: String, paceText: String) -> Int {
        guard let mins = Double(minutesText.trimmingCharacters(in: .whitespacesAndNewlines)),
            let rate = Double(paceText.trimmingCharacters(in: .whitespacesAndNewlines)),
            mins.isFinite, rate.isFinite,
            mins > 0, rate > 0
        else {
            return 0
        }

        let clampedMins = min(mins, maxWalkDurationMinutes)
        let clampedRate = min(rate, maxWalkPaceSPM)
        let product = clampedMins * clampedRate
        guard product.isFinite, product <= maxSingleInjection else {
            return Int(maxSingleInjection)
        }
        return Int(product.rounded())
    }
}
