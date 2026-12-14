import Foundation
import Observation
import UIKit

nonisolated enum HomeQuickAction: String, CaseIterable, Equatable, Sendable {
    case add100 = "quickAdd100"
    case add1000 = "quickAdd1000"
    case add10000 = "quickAdd10000"
    case autoWalk = "autoWalk"

    static var defaultBundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "com.chinhungtseng.GaitFit"
    }

    func shortcutType(bundleIdentifier: String = defaultBundleIdentifier) -> String {
        "\(bundleIdentifier).\(rawValue)"
    }

    var stepAmount: Int? {
        switch self {
        case .add100:
            return 100
        case .add1000:
            return 1_000
        case .add10000:
            return 10_000
        case .autoWalk:
            return nil
        }
    }

    /// Only Auto Walk navigates to a specific tab; preset step additions execute directly without jumping tabs.
    var targetTabIndex: Int? {
        switch self {
        case .add100, .add1000, .add10000:
            return nil
        case .autoWalk:
            return 1
        }
    }

    var symbolName: String {
        switch self {
        case .add100, .add1000:
            return "plus.circle.fill"
        case .add10000:
            return "bolt.circle.fill"
        case .autoWalk:
            return "figure.walk"
        }
    }

    func title(language: AppLanguage) -> String {
        if let amount = stepAmount {
            return L10n.quickActionAddStepsTitle(amount, language: language)
        }
        return language.str(.quickActionAutoWalkTitle)
    }

    func subtitle(language: AppLanguage) -> String {
        if stepAmount != nil {
            return language.str(.quickActionAddSubtitle)
        }
        return language.str(.quickActionAutoWalkSubtitle)
    }

    /// Strict allowlist parser — ignores unknown or untrusted shortcut identifiers.
    static func from(
        shortcutType: String,
        bundleIdentifier: String = defaultBundleIdentifier
    ) -> HomeQuickAction? {
        let prefix = "\(bundleIdentifier)."
        guard shortcutType.hasPrefix(prefix) else { return nil }
        let suffix = String(shortcutType.dropFirst(prefix.count))
        return HomeQuickAction(rawValue: suffix)
    }

    /// Strict allowlist parser for widget deep links (`gaitfit://autowalk`).
    static func from(deepLink url: URL) -> HomeQuickAction? {
        guard url.scheme?.lowercased() == "gaitfit" else { return nil }
        switch url.host?.lowercased() {
        case "autowalk":
            return .autoWalk
        default:
            return nil
        }
    }

    static func from(testingArgument: String) -> HomeQuickAction? {
        switch testingArgument.lowercased() {
        case "add100":
            return .add100
        case "add1000":
            return .add1000
        case "add10000":
            return .add10000
        case "autowalk":
            return .autoWalk
        default:
            return nil
        }
    }
}

@MainActor
@Observable
final class QuickActionRouter {
    static let shared = QuickActionRouter()

    private(set) var pendingAction: HomeQuickAction?

    init() {}

    nonisolated deinit {}

    #if DEBUG
        func resetForTesting() {
            pendingAction = nil
        }
    #endif

    @discardableResult
    func handle(shortcutItem: UIApplicationShortcutItem) -> Bool {
        guard let action = HomeQuickAction.from(shortcutType: shortcutItem.type) else {
            return false
        }
        enqueue(action)
        return true
    }

    @discardableResult
    func handle(url: URL) -> Bool {
        guard let action = HomeQuickAction.from(deepLink: url) else {
            return false
        }
        enqueue(action)
        return true
    }

    func enqueue(_ action: HomeQuickAction) {
        pendingAction = action
    }

    /// Consumes the pending Home Screen Quick Action once.
    func consumePendingAction() -> HomeQuickAction? {
        guard let action = pendingAction else { return nil }
        pendingAction = nil
        return action
    }

    static func makeShortcutItems(
        language: AppLanguage,
        bundleIdentifier: String = HomeQuickAction.defaultBundleIdentifier
    ) -> [UIApplicationShortcutItem] {
        HomeQuickAction.allCases.map { action in
            UIApplicationShortcutItem(
                type: action.shortcutType(bundleIdentifier: bundleIdentifier),
                localizedTitle: action.title(language: language),
                localizedSubtitle: action.subtitle(language: language),
                icon: UIApplicationShortcutIcon(systemImageName: action.symbolName),
                userInfo: nil
            )
        }
    }

    static func syncShortcutItems(language: AppLanguage) {
        UIApplication.shared.shortcutItems = makeShortcutItems(language: language)
    }
}
