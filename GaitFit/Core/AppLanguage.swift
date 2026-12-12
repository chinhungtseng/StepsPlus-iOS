import Foundation
import SwiftUI

nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case traditionalChinese = "zh-Hant"

    static let defaultLanguage: AppLanguage = .english

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .traditionalChinese:
            return "繁體中文"
        }
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    static func resolved(from rawValue: String?) -> AppLanguage {
        guard let rawValue, let language = AppLanguage(rawValue: rawValue) else {
            return defaultLanguage
        }
        return language
    }

    static func current(from defaults: UserDefaults = .standard) -> AppLanguage {
        resolved(from: defaults.string(forKey: AppSettingsKey.appLanguage))
    }

    /// Returns the localized string for this language.
    func t(_ english: String, zhHant: String) -> String {
        switch self {
        case .english:
            return english
        case .traditionalChinese:
            return zhHant
        }
    }

    /// Translates the 4 built-in Auto Walk preset names while keeping custom user titles verbatim.
    func localizedWalkPresetName(_ name: String) -> String {
        guard self == .traditionalChinese else { return name }
        switch name {
        case "Stroll":
            return "散步"
        case "Brisk":
            return "快走"
        case "Jog":
            return "慢跑"
        case "Pikmin":
            return "皮克敏"
        default:
            return name
        }
    }
}

nonisolated enum L10n {
    static func tr(
        _ english: String,
        zhHant: String,
        language: AppLanguage? = nil,
        defaults: UserDefaults = .standard
    ) -> String {
        let active = language ?? AppLanguage.current(from: defaults)
        return active.t(english, zhHant: zhHant)
    }
}

private struct AppLanguageEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .defaultLanguage
}

extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageEnvironmentKey.self] }
        set { self[AppLanguageEnvironmentKey.self] = newValue }
    }
}
