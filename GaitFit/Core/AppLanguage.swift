import Foundation
import SwiftUI

nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case traditionalChinese = "zh-Hant"
    case japanese = "ja"
    case korean = "ko"

    static let defaultLanguage: AppLanguage = .english

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .traditionalChinese:
            return "繁體中文"
        case .japanese:
            return "日本語"
        case .korean:
            return "한국어"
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

    func str(_ key: L10nKey) -> String {
        L10n.string(key, language: self)
    }

    /// Translates the 4 built-in Auto Walk preset names while keeping custom user titles verbatim.
    func localizedWalkPresetName(_ name: String) -> String {
        switch name {
        case "Stroll":
            switch self {
            case .english: return "Stroll"
            case .traditionalChinese: return "散步"
            case .japanese: return "散歩"
            case .korean: return "산책"
            }
        case "Brisk":
            switch self {
            case .english: return "Brisk"
            case .traditionalChinese: return "快走"
            case .japanese: return "早歩き"
            case .korean: return "빠르게 걷기"
            }
        case "Jog":
            switch self {
            case .english: return "Jog"
            case .traditionalChinese: return "慢跑"
            case .japanese: return "ジョギング"
            case .korean: return "조깅"
            }
        case "Endurance":
            switch self {
            case .english: return "Endurance"
            case .traditionalChinese: return "耐力健走"
            case .japanese: return "持久ウォーク"
            case .korean: return "지구력 걷기"
            }
        default:
            return name
        }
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
