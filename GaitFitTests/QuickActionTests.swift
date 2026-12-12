import UIKit
import XCTest

@testable import GaitFit

final class QuickActionTests: XCTestCase {
    func testShortcutTypeAllowlistParsesKnownAndRejectsUnknown() {
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "com.test.GaitFit.quickAdd"), .addCustomSteps)
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "com.test.GaitFit.quickDeduct"), .deductCustomSteps)
        XCTAssertEqual(HomeQuickAction.from(shortcutType: "com.test.GaitFit.autoWalk"), .autoWalk)

        XCTAssertNil(HomeQuickAction.from(shortcutType: ""))
        XCTAssertNil(HomeQuickAction.from(shortcutType: "com.test.GaitFit.unknown"))
        XCTAssertNil(HomeQuickAction.from(shortcutType: "com.evil.inject"))
    }

    func testTestingArgumentParserHandlesValidAndInvalidValues() {
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "add"), .addCustomSteps)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "ADD"), .addCustomSteps)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "deduct"), .deductCustomSteps)
        XCTAssertEqual(HomeQuickAction.from(testingArgument: "autowalk"), .autoWalk)
        XCTAssertNil(HomeQuickAction.from(testingArgument: "stats"))
        XCTAssertNil(HomeQuickAction.from(testingArgument: ""))
    }

    @MainActor
    func testRouterHandlesValidShortcutsAndSingleConsumesActions() {
        let router = QuickActionRouter()

        let addItem = UIApplicationShortcutItem(
            type: HomeQuickAction.addCustomSteps.rawValue,
            localizedTitle: "Add"
        )
        XCTAssertTrue(router.handle(shortcutItem: addItem))
        XCTAssertEqual(router.pendingAction, .addCustomSteps)

        let consumedAdd = router.consumePendingAction()
        XCTAssertEqual(consumedAdd, .addCustomSteps)
        XCTAssertNil(router.pendingAction)
        XCTAssertEqual(router.pendingQuickFocusMode, .add)
        XCTAssertEqual(router.consumeQuickFocusMode(), .add)
        XCTAssertNil(router.consumeQuickFocusMode())

        let deductItem = UIApplicationShortcutItem(
            type: HomeQuickAction.deductCustomSteps.rawValue,
            localizedTitle: "Deduct"
        )
        XCTAssertTrue(router.handle(shortcutItem: deductItem))
        XCTAssertEqual(router.consumePendingAction(), .deductCustomSteps)
        XCTAssertEqual(router.consumeQuickFocusMode(), .deduct)

        let autoWalkItem = UIApplicationShortcutItem(
            type: HomeQuickAction.autoWalk.rawValue,
            localizedTitle: "Auto Walk"
        )
        XCTAssertTrue(router.handle(shortcutItem: autoWalkItem))
        let consumedWalk = router.consumePendingAction()
        XCTAssertEqual(consumedWalk, .autoWalk)
        XCTAssertEqual(consumedWalk?.targetTabIndex, 1)
        XCTAssertNil(router.pendingQuickFocusMode)
    }

    @MainActor
    func testRouterRejectsUnknownShortcutIdentifierWithoutMutatingState() {
        let router = QuickActionRouter()
        let invalidItem = UIApplicationShortcutItem(
            type: "com.test.GaitFit.malicious",
            localizedTitle: "Bad"
        )

        XCTAssertFalse(router.handle(shortcutItem: invalidItem))
        XCTAssertNil(router.pendingAction)
        XCTAssertNil(router.pendingQuickFocusMode)
    }

    @MainActor
    func testMakeShortcutItemsProducesLocalizedItemsForAllLanguages() {
        for language in AppLanguage.allCases {
            let items = QuickActionRouter.makeShortcutItems(language: language)
            XCTAssertEqual(items.count, HomeQuickAction.allCases.count)
            XCTAssertEqual(
                items.map(\.type),
                [
                    HomeQuickAction.addCustomSteps.rawValue,
                    HomeQuickAction.deductCustomSteps.rawValue,
                    HomeQuickAction.autoWalk.rawValue,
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
}
