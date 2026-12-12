import Foundation

enum StepValidationError: LocalizedError, Equatable, Sendable {
    case invalidNumber
    case nonPositive
    case exceedsSingleInjectionCap(max: Int)

    var errorDescription: String? {
        switch self {
        case .invalidNumber:
            return L10n.tr("Please enter a valid number of steps.", zhHant: "請輸入有效的步數。")
        case .nonPositive:
            return L10n.tr("Steps must be greater than 0.", zhHant: "步數必須大於 0。")
        case .exceedsSingleInjectionCap(let max):
            let formatted = max.formatted(.number)
            return L10n.tr(
                "Step count cannot exceed the single-injection limit of \(formatted) steps.",
                zhHant: "步數不可超過單次寫入上限 \(formatted) 步。"
            )
        }
    }
}

enum StepInputValidator {
    nonisolated static let defaultMaxSingleInjection: Double = Double(AppSettingsBounds.defaultMaxSingleInjection)
    nonisolated static let maxWalkDurationMinutes: Double = 720
    nonisolated static let maxWalkPaceSPM: Double = 300

    /// Parses and sanitizes user step text against `maxCap`, clamping when `clampToCap` is true.
    nonisolated static func parseStepCount(
        _ rawText: String,
        maxCap: Double = defaultMaxSingleInjection,
        clampToCap: Bool = true
    ) -> Result<Double, StepValidationError> {
        let sanitized =
            rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: " ", with: "")

        guard !sanitized.isEmpty, let parsed = Double(sanitized), parsed.isFinite else {
            return .failure(.invalidNumber)
        }

        let rounded = parsed.rounded()
        guard rounded > 0 else {
            return .failure(.nonPositive)
        }

        let safeCap = max(1, maxCap.rounded())
        if rounded > safeCap {
            if clampToCap {
                return .success(safeCap)
            }
            return .failure(.exceedsSingleInjectionCap(max: Int(safeCap)))
        }

        return .success(rounded)
    }

    /// Validates an integer step count strictly (used by App Intents and API boundaries).
    nonisolated static func validateStepCount(
        _ count: Int,
        maxCap: Int = AppSettingsBounds.defaultMaxSingleInjection
    ) -> Result<Double, StepValidationError> {
        guard count > 0 else {
            return .failure(.nonPositive)
        }
        let safeCap = max(1, maxCap)
        guard count <= safeCap else {
            return .failure(.exceedsSingleInjectionCap(max: safeCap))
        }
        return .success(Double(count))
    }

    /// Safely computes projected Auto Walk total steps without integer overflow.
    nonisolated static func projectedWalkSteps(
        minutesText: String,
        paceText: String,
        maxCap: Int = AppSettingsBounds.defaultMaxSingleInjection
    ) -> Int {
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
        let safeCap = Double(max(1, maxCap))
        guard product.isFinite, product <= safeCap else {
            return Int(safeCap)
        }
        return Int(product.rounded())
    }
}
