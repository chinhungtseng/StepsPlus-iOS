import Foundation
import Observation

nonisolated enum WalkPresetIconCatalog {
    static let allowedIcons: [String] = [
        "figure.walk",
        "figure.walk.motion",
        "figure.run",
        "leaf.fill",
        "bolt.fill",
        "flame.fill",
        "pawprint.fill",
        "moon.fill",
    ]

    static func sanitized(_ icon: String) -> String {
        allowedIcons.contains(icon) ? icon : "figure.walk"
    }
}

nonisolated struct WalkPreset: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let icon: String
    let minutes: Int
    let pace: Int

    var minutesString: String { String(minutes) }
    var paceString: String { String(pace) }
    var estimatedSteps: Int { minutes * pace }

    init(id: UUID = UUID(), name: String, icon: String, minutes: Int, pace: Int) {
        self.id = id
        self.name = name
        self.icon = WalkPresetIconCatalog.sanitized(icon)
        self.minutes = minutes
        self.pace = pace
    }
}

nonisolated enum WalkPresetValidationError: LocalizedError, Equatable, Sendable {
    case emptyTitle
    case titleTooLong(max: Int)
    case invalidDuration(range: ClosedRange<Int>)
    case invalidPace(range: ClosedRange<Int>)
    case presetLimitReached(max: Int)

    var errorDescription: String? {
        switch self {
        case .emptyTitle:
            return L10n.tr("Enter a preset title.", zhHant: "請輸入預設名稱。")
        case .titleTooLong(let max):
            return L10n.tr(
                "Preset title must be \(max) characters or fewer.",
                zhHant: "預設名稱不可超過 \(max) 個字元。"
            )
        case .invalidDuration(let range):
            return L10n.tr(
                "Duration must be between \(range.lowerBound) and \(range.upperBound) minutes.",
                zhHant: "時長必須介於 \(range.lowerBound) 到 \(range.upperBound) 分鐘之間。"
            )
        case .invalidPace(let range):
            return L10n.tr(
                "Pace must be between \(range.lowerBound) and \(range.upperBound) steps/min.",
                zhHant: "步頻必須介於 \(range.lowerBound) 到 \(range.upperBound) 步/分之間。"
            )
        case .presetLimitReached(let max):
            return L10n.tr(
                "You can save up to \(max) presets.",
                zhHant: "最多只能儲存 \(max) 組預設。"
            )
        }
    }
}

@MainActor
@Observable
final class WalkPresetStore {
    static let shared = WalkPresetStore()

    nonisolated static let maxTitleLength = 24
    nonisolated static let maxPresetCount = 24
    nonisolated static let durationRange = 1...Int(StepInputValidator.maxWalkDurationMinutes)
    nonisolated static let paceRange = 1...Int(StepInputValidator.maxWalkPaceSPM)

    nonisolated static let defaultPresets: [WalkPreset] = [
        WalkPreset(
            id: UUID(uuidString: "A1000001-0000-4000-8000-000000000001") ?? UUID(),
            name: "Stroll",
            icon: "figure.walk",
            minutes: 30,
            pace: 85
        ),
        WalkPreset(
            id: UUID(uuidString: "A1000001-0000-4000-8000-000000000002") ?? UUID(),
            name: "Brisk",
            icon: "figure.walk.motion",
            minutes: 45,
            pace: 115
        ),
        WalkPreset(
            id: UUID(uuidString: "A1000001-0000-4000-8000-000000000003") ?? UUID(),
            name: "Jog",
            icon: "figure.run",
            minutes: 30,
            pace: 140
        ),
        WalkPreset(
            id: UUID(uuidString: "A1000001-0000-4000-8000-000000000004") ?? UUID(),
            name: "Pikmin",
            icon: "leaf.fill",
            minutes: 60,
            pace: 110
        ),
    ]

    private(set) var presets: [WalkPreset]
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.presets = Self.loadPresets(from: defaults)
    }

    nonisolated deinit {}

    #if DEBUG
        func resetForTesting() {
            defaults.removeObject(forKey: AppSettingsKey.walkPresets)
            presets = Self.defaultPresets
        }
    #endif

    @discardableResult
    func addPreset(
        name: String,
        icon: String,
        minutesText: String,
        paceText: String
    ) -> Result<WalkPreset, WalkPresetValidationError> {
        guard presets.count < Self.maxPresetCount else {
            return .failure(.presetLimitReached(max: Self.maxPresetCount))
        }

        switch Self.validate(name: name, icon: icon, minutesText: minutesText, paceText: paceText) {
        case .failure(let error):
            return .failure(error)
        case .success(let validated):
            let preset = WalkPreset(
                name: validated.name,
                icon: validated.icon,
                minutes: validated.minutes,
                pace: validated.pace
            )
            presets.append(preset)
            persist()
            return .success(preset)
        }
    }

    @discardableResult
    func updatePreset(
        id: UUID,
        name: String,
        icon: String,
        minutesText: String,
        paceText: String
    ) -> Result<WalkPreset, WalkPresetValidationError> {
        switch Self.validate(name: name, icon: icon, minutesText: minutesText, paceText: paceText) {
        case .failure(let error):
            return .failure(error)
        case .success(let validated):
            let updated = WalkPreset(
                id: id,
                name: validated.name,
                icon: validated.icon,
                minutes: validated.minutes,
                pace: validated.pace
            )
            if let index = presets.firstIndex(where: { $0.id == id }) {
                presets[index] = updated
            } else {
                presets.append(updated)
            }
            persist()
            return .success(updated)
        }
    }

    func removePreset(id: UUID) {
        presets.removeAll { $0.id == id }
        persist()
    }

    func restoreDefaults() {
        presets = Self.defaultPresets
        persist()
    }

    nonisolated static func validate(
        name: String,
        icon: String,
        minutesText: String,
        paceText: String
    ) -> Result<(name: String, icon: String, minutes: Int, pace: Int), WalkPresetValidationError> {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            return .failure(.emptyTitle)
        }
        guard trimmedName.count <= maxTitleLength else {
            return .failure(.titleTooLong(max: maxTitleLength))
        }

        let cleanedMinutes = minutesText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let minutes = Int(cleanedMinutes), durationRange.contains(minutes) else {
            return .failure(.invalidDuration(range: durationRange))
        }

        let cleanedPace = paceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let pace = Int(cleanedPace), paceRange.contains(pace) else {
            return .failure(.invalidPace(range: paceRange))
        }

        return .success((trimmedName, WalkPresetIconCatalog.sanitized(icon), minutes, pace))
    }

    private func persist() {
        if let encoded = try? JSONEncoder().encode(presets) {
            defaults.set(encoded, forKey: AppSettingsKey.walkPresets)
        }
    }

    private static func loadPresets(from defaults: UserDefaults) -> [WalkPreset] {
        guard let data = defaults.data(forKey: AppSettingsKey.walkPresets) else {
            return defaultPresets
        }
        guard let decoded = try? JSONDecoder().decode([WalkPreset].self, from: data) else {
            return defaultPresets
        }
        return
            decoded
            .prefix(maxPresetCount)
            .compactMap { item in
                let trimmed = item.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty,
                    trimmed.count <= maxTitleLength,
                    durationRange.contains(item.minutes),
                    paceRange.contains(item.pace)
                else {
                    return nil
                }
                return WalkPreset(
                    id: item.id,
                    name: trimmed,
                    icon: WalkPresetIconCatalog.sanitized(item.icon),
                    minutes: item.minutes,
                    pace: item.pace
                )
            }
    }
}
