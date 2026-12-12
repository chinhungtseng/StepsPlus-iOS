import Foundation
import Observation
import UIKit

nonisolated enum HomeQuickAction: String, CaseIterable, Equatable, Sendable {
    case addCustomSteps = "com.test.GaitFit.quickAdd"
    case deductCustomSteps = "com.test.GaitFit.quickDeduct"
    case autoWalk = "com.test.GaitFit.autoWalk"

    var targetTabIndex: Int {
        switch self {
        case .addCustomSteps, .deductCustomSteps:
            return 0
        case .autoWalk:
            return 1
        }
    }

    var symbolName: String {
        switch self {
        case .addCustomSteps:
            return "plus.circle.fill"
        case .deductCustomSteps:
            return "minus.circle.fill"
        case .autoWalk:
            return "figure.walk"
        }
    }

    func title(language: AppLanguage) -> String {
        switch self {
        case .addCustomSteps:
            return language.str(.quickActionAddTitle)
        case .deductCustomSteps:
            return language.str(.quickActionDeductTitle)
        case .autoWalk:
            return language.str(.quickActionAutoWalkTitle)
        }
    }

    func subtitle(language: AppLanguage) -> String {
        switch self {
        case .addCustomSteps:
            return language.str(.quickActionAddSubtitle)
        case .deductCustomSteps:
            return language.str(.quickActionDeductSubtitle)
        case .autoWalk:
            return language.str(.quickActionAutoWalkSubtitle)
        }
    }

    /// Strict allowlist parser — ignores unknown or untrusted shortcut identifiers.
    static func from(shortcutType: String) -> HomeQuickAction? {
        HomeQuickAction(rawValue: shortcutType)
    }

    static func from(testingArgument: String) -> HomeQuickAction? {
        switch testingArgument.lowercased() {
        case "add":
            return .addCustomSteps
        case "deduct":
            return .deductCustomSteps
        case "autowalk":
            return .autoWalk
        default:
            return nil
        }
    }
}

nonisolated enum QuickFocusMode: Equatable, Sendable {
    case add
    case deduct
}

@MainActor
@Observable
final class QuickActionRouter {
    static let shared = QuickActionRouter()

    private(set) var pendingAction: HomeQuickAction?
    private(set) var pendingQuickFocusMode: QuickFocusMode?

    init() {}

    nonisolated deinit {}

    #if DEBUG
        func resetForTesting() {
            pendingAction = nil
            pendingQuickFocusMode = nil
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

    func enqueue(_ action: HomeQuickAction) {
        pendingAction = action
    }

    /// Consumes the pending Home Screen Quick Action for tab navigation and primes Quick tab focus if needed.
    func consumePendingAction() -> HomeQuickAction? {
        guard let action = pendingAction else { return nil }
        pendingAction = nil

        switch action {
        case .addCustomSteps:
            pendingQuickFocusMode = .add
        case .deductCustomSteps:
            pendingQuickFocusMode = .deduct
        case .autoWalk:
            pendingQuickFocusMode = nil
        }

        return action
    }

    /// Consumes the pending Quick tab Add/Deduct focus request once.
    func consumeQuickFocusMode() -> QuickFocusMode? {
        guard let mode = pendingQuickFocusMode else { return nil }
        pendingQuickFocusMode = nil
        return mode
    }

    static func makeShortcutItems(language: AppLanguage) -> [UIApplicationShortcutItem] {
        HomeQuickAction.allCases.map { action in
            UIApplicationShortcutItem(
                type: action.rawValue,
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
