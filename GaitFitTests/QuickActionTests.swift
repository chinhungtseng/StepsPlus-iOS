import UIKit
import XCTest

@testable import GaitFit

final class QuickActionTests: XCTestCase {
    func testShortcutTypeAllowlistParsesKnownAndRejectsUnknown() {
        let bundleID = HomeQuickAction.defaultBundleIdentifier
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "\(bundleID).quickAdd100"), .add100)
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "\(bundleID).quickAdd1000"), .add1000)
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "\(bundleID).quickAdd10000"), .add10000)
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "\(bundleID).autoWalk"), .autoWalk)

        // Custom bundle identifier scoping works and rejects mismatched prefixes
        XCTAssertEqual(
            HomeQuickAction.from(shortcutType: "com.example.App.quickAdd100", bundleIdentifier: "com.example.App"),
            .add100
        )
        XCTAssertNil(
            HomeQuickAction.from(shortcutType: "com.other.App.quickAdd100", bundleIdentifier: "com.example.App")
        )

        // Removed/unknown shortcut IDs must be rejected
        XCTAssertNil(HomeQuickAction.from(shortcutType: "\(bundleID).quickDeduct"))
        XCTAssertNil(HomeQuickAction.from(shortcutType: "\(bundleID).quickAdd"))
        XCTAssertNil(HomeQuickAction.from(shortcutType: ""))
        XCTAssertNil(HomeQuickAction.from(shortcutType: "com.evil.inject"))
    }

    func testStepAmountsAndTabRoutingInvariants() {
        XCTAssertEqual(HomeQuickAction.add100.stepAmount, 100)
        XCTAssertEqual(HomeQuickAction.add1000.stepAmount, 1_000)
        XCTAssertEqual(HomeQuickAction.add10000.stepAmount, 10_000)
        XCTAssertNil(HomeQuickAction.autoWalk.stepAmount)

        // Add presets must NOT jump tabs; only Auto Walk jumps to tab 1
        XCTAssertNil(HomeQuickAction.add100.targetTabIndex)
        XCTAssertNil(HomeQuickAction.add1000.targetTabIndex)
        XCTAssertNil(HomeQuickAction.add10000.targetTabIndex)
        XCTAssertEqual(HomeQuickAction.autoWalk.targetTabIndex, 1)
    }

    func testTestingArgumentAndDeepLinkParsersEnforceAllowlist() throws {
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "add100"), .add100)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "ADD1000"), .add1000)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "add10000"), .add10000)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "autowalk"), .autoWalk)
        XCTAssertNil(HomeQuickAction.from(testingArgument: "deduct"))
        XCTAssertNil(HomeQuickAction.from(testingArgument: ""))

        let validURL = try XCTUnwrap(URL(string: "gaitfit://autowalk"))
        XCTAssertEqual(HomeQuickAction.from(deepLink: validURL), .autoWalk)

        let wrongHost = try XCTUnwrap(URL(string: "gaitfit://inject?steps=999999"))
        XCTAssertNil(HomeQuickAction.from(deepLink: wrongHost))

        let wrongScheme = try XCTUnwrap(URL(string: "https://autowalk"))
        XCTAssertNil(HomeQuickAction.from(deepLink: wrongScheme))
    }

    @MainActor
    func testRouterHandlesValidShortcutsDeepLinksAndSingleConsumes() throws {
        let router = QuickActionRouter()

        let add1000Item = UIApplicationShortcutItem(
            type: HomeQuickAction.add1000.shortcutType(),
            localizedTitle: "Add 1,000 Steps"
        )
        XCTAssertTrue(router.handle(shortcutItem: add1000Item))
        XCTAssertEqual(router.pendingAction, .add1000)
        XCTAssertEqual(router.consumePendingAction(), .add1000)
        XCTAssertNil(router.pendingAction)
        XCTAssertNil(router.consumePendingAction())

        let autoWalkURL = try XCTUnwrap(URL(string: "gaitfit://autowalk"))
        XCTAssertTrue(router.handle(url: autoWalkURL))
        XCTAssertEqual(router.consumePendingAction(), .autoWalk)
    }

    @MainActor
    func testRouterRejectsUnknownShortcutAndURLWithoutMutatingState() throws {
        let router = QuickActionRouter()
        let invalidItem = UIApplicationShortcutItem(
            type: "\(HomeQuickAction.defaultBundleIdentifier).quickDeduct",
            localizedTitle: "Deduct"
        )
        XCTAssertFalse(router.handle(shortcutItem: invalidItem))
        XCTAssertNil(router.pendingAction)

        let invalidURL = try XCTUnwrap(URL(string: "gaitfit://unknown"))
        XCTAssertFalse(router.handle(url: invalidURL))
        XCTAssertNil(router.pendingAction)
    }

    @MainActor
    func testMakeShortcutItemsProducesFourLocalizedItemsForAllLanguages() {
        for language in AppLanguage.allCases {
            let items = QuickActionRouter.makeShortcutItems(language: language)
            XCTAssertEqual(items.count, 4)
            XCTAssertEqual(
                items.map(\.type),
                [
                    HomeQuickAction.add100.shortcutType(),
                    HomeQuickAction.add1000.shortcutType(),
                    HomeQuickAction.add10000.shortcutType(),
                    HomeQuickAction.autoWalk.shortcutType(),
                ]
            )

            for item in items {
                XCTAssertFalse(
                    item.localizedTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "Empty shortcut title for \(item.type) in \(language.rawValue)"
                )
                XCTAssertFalse(
                    (item.localizedSubtitle ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "Empty shortcut subtitle for \(item.type) in \(language.rawValue)"
                )
                XCTAssertNotNil(item.icon)
            }
        }
    }

    @MainActor
    func testInteractiveWidgetSpecAndZeroOpenIntentContract() {
        XCTAssertEqual(QuickStepsWidgetSpec.allowedPresetAmounts, [100, 1_000, 10_000])
        XCTAssertTrue(QuickStepsWidgetSpec.isAllowedPreset(100))
        XCTAssertTrue(QuickStepsWidgetSpec.isAllowedPreset(1_000))
        XCTAssertTrue(QuickStepsWidgetSpec.isAllowedPreset(10_000))
        XCTAssertFalse(QuickStepsWidgetSpec.isAllowedPreset(0))
        XCTAssertFalse(QuickStepsWidgetSpec.isAllowedPreset(-100))
        XCTAssertFalse(QuickStepsWidgetSpec.isAllowedPreset(500))
        XCTAssertFalse(QuickStepsWidgetSpec.isAllowedPreset(999_999))

        // Interactive Home Screen Widget intent must NEVER force-open the app
        XCTAssertFalse(QuickAddPresetStepsIntent.openAppWhenRun)
    }

    func testWidgetFeedbackStateSavesLoadsAndExpires() {
        let suiteName = "com.test.GaitFit.WidgetFeedback.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let baseDate = Date(timeIntervalSince1970: 1_700_000_000)
        WidgetFeedbackState.save(message: "+1,000", isError: false, now: baseDate, defaults: defaults)

        let recent = WidgetFeedbackState.loadRecent(
            now: baseDate.addingTimeInterval(5),
            maxAge: 12,
            defaults: defaults
        )
        XCTAssertEqual(recent?.message, "+1,000")
        XCTAssertEqual(recent?.isError, false)

        let expired = WidgetFeedbackState.loadRecent(
            now: baseDate.addingTimeInterval(20),
            maxAge: 12,
            defaults: defaults
        )
        XCTAssertNil(expired)

        WidgetFeedbackState.clear(defaults: defaults)
        XCTAssertNil(WidgetFeedbackState.loadRecent(now: baseDate, defaults: defaults))
    }
}
