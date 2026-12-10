import XCTest

final class GaitFitUITests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"] + extraArguments
        app.launch()
        return app
    }

    @MainActor
    func testQuickInjectUpdatesTodayCounterAndStatsTab() {
        let app = launchApp()

        let title = app.staticTexts["quick.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))

        let preset1000 = app.buttons["quick.preset.1000"]
        XCTAssertTrue(preset1000.waitForExistence(timeout: 5))
        preset1000.tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: 5))
        confirmAlert.buttons["Add"].tap()

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: 5))
        XCTAssertEqual(todaySteps.label, "1,000")

        // Switch to Stats tab and verify deduplicated total + GaitFit source row
        app.tabBars.buttons["Stats"].tap()
        let statsTotal = app.staticTexts["stats.totalSteps"]
        XCTAssertTrue(statsTotal.waitForExistence(timeout: 5))
        XCTAssertEqual(statsTotal.label, "1,000")
    }

    @MainActor
    func testDeductFlowReducesSeededSteps() {
        let app = launchApp(extraArguments: ["--uitesting-seed-steps"])

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: 5))
        XCTAssertEqual(todaySteps.label, "1,500")

        app.buttons["quick.mode.deduct"].tap()
        app.buttons["quick.preset.1000"].tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: 5))
        confirmAlert.buttons["Deduct"].tap()

        let updatedPredicate = NSPredicate(format: "label == %@", "500")
        expectation(for: updatedPredicate, evaluatedWith: todaySteps)
        waitForExpectations(timeout: 5)
    }

    @MainActor
    func testAutoWalkStartPauseResumeAndStopFlow() {
        let app = launchApp()
        app.tabBars.buttons["Auto Walk"].tap()

        let strollPreset = app.buttons["autowalk.preset.stroll"]
        XCTAssertTrue(strollPreset.waitForExistence(timeout: 5))
        strollPreset.tap()

        let estimatedTotal = app.staticTexts["autowalk.estimatedTotal"]
        XCTAssertTrue(estimatedTotal.waitForExistence(timeout: 5))
        XCTAssertEqual(estimatedTotal.label, "2,550 steps")

        app.buttons["autowalk.startButton"].tap()

        let statusLabel = app.staticTexts["autowalk.statusLabel"]
        XCTAssertTrue(statusLabel.waitForExistence(timeout: 5))
        XCTAssertEqual(statusLabel.label, "WALKING")

        let pauseResume = app.buttons["autowalk.pauseResumeButton"]
        XCTAssertTrue(pauseResume.waitForExistence(timeout: 5))
        pauseResume.tap()
        XCTAssertEqual(statusLabel.label, "PAUSED")

        pauseResume.tap()
        XCTAssertEqual(statusLabel.label, "WALKING")

        app.buttons["autowalk.stopButton"].tap()
        let stopAlert = app.alerts["Stop Auto Walk?"]
        XCTAssertTrue(stopAlert.waitForExistence(timeout: 5))
        stopAlert.buttons["Stop Walk"].tap()

        XCTAssertTrue(app.buttons["autowalk.startButton"].waitForExistence(timeout: 5))
        XCTAssertEqual(statusLabel.label, "READY")
    }

    @MainActor
    func testConfigsThemeToggleAndSafeguardSteppers() {
        let app = launchApp()
        app.tabBars.buttons["Configs"].tap()

        let darkToggle = app.switches["configs.darkThemeToggle"]
        XCTAssertTrue(darkToggle.waitForExistence(timeout: 5))
        // Default theme must be Light (switch OFF = "0")
        XCTAssertEqual(darkToggle.value as? String, "0")

        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "1")

        // Switch back to Light
        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "0")

        // Increment Daily Step Limit from 25,000 -> 26,000
        let limitValue = app.staticTexts["configs.dailyLimit.value"]
        XCTAssertTrue(limitValue.waitForExistence(timeout: 5))
        XCTAssertEqual(limitValue.label, "25,000 steps")

        app.buttons["configs.dailyLimit.increment"].tap()
        XCTAssertEqual(limitValue.label, "26,000 steps")
    }
}
