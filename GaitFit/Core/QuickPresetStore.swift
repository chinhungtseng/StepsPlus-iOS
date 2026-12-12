import Foundation
import Observation

nonisolated enum QuickPresetValidationError: LocalizedError, Equatable, Sendable {
    case invalidAmount(range: ClosedRange<Int>)
    case duplicateAmount(Int)
    case presetLimitReached(max: Int)

    var errorDescription: String? {
        switch self {
        case .invalidAmount(let range):
            let lower = range.lowerBound.formatted(.number)
            let upper = range.upperBound.formatted(.number)
            return L10n.tr(
                "Enter a step count between \(lower) and \(upper).",
                zhHant: "請輸入 \(lower) 到 \(upper) 之間的步數。"
            )
        case .duplicateAmount(let amount):
            let formatted = amount.formatted(.number)
            return L10n.tr(
                "\(formatted) steps is already in your presets.",
                zhHant: "\(formatted) 步已在您的預設清單中。"
            )
        case .presetLimitReached(let max):
            return L10n.tr(
                "You can save up to \(max) quick presets.",
                zhHant: "最多只能儲存 \(max) 組快速預設。"
            )
        }
    }
}

@MainActor
@Observable
final class QuickPresetStore {
    static let shared = QuickPresetStore()

    nonisolated static let defaultPresets: [Int] = [100, 1_000, 2_000, 3_000, 5_000, 10_000]
    nonisolated static let absoluteStorageRange = 1...AppSettingsBounds.maxSingleInjectionRange.upperBound
    nonisolated static let maxPresetCount = 12

    private(set) var presets: [Int]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.presets = Self.loadPresets(from: defaults)
    }

    nonisolated deinit {}

    var currentAllowedRange: ClosedRange<Int> {
        let cap = AppSettingsReader.load(from: defaults).maxSingleInjection
        return 1...max(1, cap)
    }

    #if DEBUG
        func resetForTesting() {
            defaults.removeObject(forKey: AppSettingsKey.quickPresets)
            presets = Self.defaultPresets
        }
    #endif

    @discardableResult
    func addPreset(text: String) -> Result<Int, QuickPresetValidationError> {
        guard presets.count < Self.maxPresetCount else {
            return .failure(.presetLimitReached(max: Self.maxPresetCount))
        }

        switch Self.parseAmount(text, allowedRange: currentAllowedRange) {
        case .failure(let error):
            return .failure(error)
        case .success(let amount):
            guard !presets.contains(amount) else {
                return .failure(.duplicateAmount(amount))
            }
            presets.append(amount)
            presets.sort()
            persist()
            return .success(amount)
        }
    }

    @discardableResult
    func updatePreset(oldAmount: Int, newText: String) -> Result<Int, QuickPresetValidationError> {
        switch Self.parseAmount(newText, allowedRange: currentAllowedRange) {
        case .failure(let error):
            return .failure(error)
        case .success(let newAmount):
            if newAmount == oldAmount {
                return .success(newAmount)
            }
            guard !presets.contains(newAmount) else {
                return .failure(.duplicateAmount(newAmount))
            }
            if let index = presets.firstIndex(of: oldAmount) {
                presets[index] = newAmount
            } else {
                guard presets.count < Self.maxPresetCount else {
                    return .failure(.presetLimitReached(max: Self.maxPresetCount))
                }
                presets.append(newAmount)
            }
            presets.sort()
            persist()
            return .success(newAmount)
        }
    }

    func removePreset(_ amount: Int) {
        presets.removeAll { $0 == amount }
        persist()
    }

    func restoreDefaults() {
        presets = Self.defaultPresets
        persist()
    }

    nonisolated static func parseAmount(
        _ rawText: String,
        allowedRange: ClosedRange<Int> = 1...AppSettingsBounds.defaultMaxSingleInjection
    ) -> Result<Int, QuickPresetValidationError> {
        let cleaned =
            rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: " ", with: "")
        guard !cleaned.isEmpty,
            cleaned.allSatisfy(\.isNumber),
            let parsed = Int(cleaned),
            allowedRange.contains(parsed)
        else {
            return .failure(.invalidAmount(range: allowedRange))
        }
        return .success(parsed)
    }

    private func persist() {
        if let encoded = try? JSONEncoder().encode(presets) {
            defaults.set(encoded, forKey: AppSettingsKey.quickPresets)
        }
    }

    private static func loadPresets(from defaults: UserDefaults) -> [Int] {
        guard let data = defaults.data(forKey: AppSettingsKey.quickPresets) else {
            return defaultPresets
        }
        guard let decoded = try? JSONDecoder().decode([Int].self, from: data) else {
            return defaultPresets
        }
        var seen = Set<Int>()
        let sanitized =
            decoded
            .filter { absoluteStorageRange.contains($0) && seen.insert($0).inserted }
            .prefix(maxPresetCount)
            .sorted()
        return Array(sanitized)
    }
}
