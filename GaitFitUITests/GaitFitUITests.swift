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
    private func replaceText(in field: XCUIElement, with text: String) {
        // Tap near the trailing edge so the cursor lands after the last character even in right-aligned fields
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let existingCount = (field.value as? String)?.count ?? 6
        let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(6, existingCount + 2))
        field.typeText(deleteString)
        field.typeText(text)
    }

    @MainActor
    func testAutoWalkCustomPresetsAddRemoveAndHumanizeToggle() {
        let app = launchApp()
        app.tabBars.buttons["Auto Walk"].tap()

        // Verify Humanize Pace toggle lives in Auto Walk and defaults ON ("1")
        let humanizeToggle = app.switches["autowalk.humanizeToggle"]
        XCTAssertTrue(humanizeToggle.waitForExistence(timeout: 5))
        XCTAssertEqual(humanizeToggle.value as? String, "1")
        humanizeToggle.switches.firstMatch.tap()
        XCTAssertEqual(humanizeToggle.value as? String, "0")
        humanizeToggle.switches.firstMatch.tap()
        XCTAssertEqual(humanizeToggle.value as? String, "1")

        // Add a custom preset ("Evening", 20 min, 120 spm -> 2,400 steps)
        let addButton = app.buttons["autowalk.presets.addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 5))
        addButton.tap()

        let titleField = app.textFields["autowalk.presetEditor.titleField"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 5))
        titleField.tap()
        titleField.typeText("Evening")

        let durationField = app.textFields["autowalk.presetEditor.durationField"]
        replaceText(in: durationField, with: "20")

        let paceField = app.textFields["autowalk.presetEditor.paceField"]
        replaceText(in: paceField, with: "120")

        app.buttons["autowalk.presetEditor.saveButton"].tap()

        let customPreset = app.buttons["autowalk.preset.evening"]
        XCTAssertTrue(customPreset.waitForExistence(timeout: 5))

        let estimatedTotal = app.staticTexts["autowalk.estimatedTotal"]
        XCTAssertTrue(estimatedTotal.waitForExistence(timeout: 5))
        XCTAssertEqual(estimatedTotal.label, "2,400 steps")

        // Enter Edit mode, scroll presets to reveal Evening, and delete it
        app.buttons["autowalk.presets.editButton"].tap()
        let strollPreset = app.buttons["autowalk.preset.stroll"]
        if strollPreset.exists {
            strollPreset.swipeLeft()
        }
        let deleteEvening = app.buttons["autowalk.preset.delete.evening"]
        XCTAssertTrue(deleteEvening.waitForExistence(timeout: 5))
        deleteEvening.tap()

        let gonePredicate = NSPredicate(format: "exists == false")
        expectation(for: gonePredicate, evaluatedWith: customPreset)
        waitForExpectations(timeout: 5)
    }

    @MainActor
    func testSettingsThemeToggleAndCustomDailyLimit() {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        let darkToggle = app.switches["settings.darkThemeToggle"]
        XCTAssertTrue(darkToggle.waitForExistence(timeout: 5))
        // Default theme must be Light (switch OFF = "0")
        XCTAssertEqual(darkToggle.value as? String, "0")

        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "1")

        // Switch back to Light
        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "0")

        // Increment Daily Step Limit from 25,000 -> 26,000
        let limitValue = app.staticTexts["settings.dailyLimit.value"]
        XCTAssertTrue(limitValue.waitForExistence(timeout: 5))
        XCTAssertEqual(limitValue.label, "25,000 steps")

        app.buttons["settings.dailyLimit.increment"].tap()
        XCTAssertEqual(limitValue.label, "26,000 steps")

        // Open custom daily limit sheet and enter 120,000
        app.buttons["settings.dailyLimit.editButton"].tap()
        let customField = app.textFields["settings.dailyLimit.customField"]
        XCTAssertTrue(customField.waitForExistence(timeout: 5))
        replaceText(in: customField, with: "120000")
        app.buttons["settings.dailyLimit.saveButton"].tap()

        let updatedLimitPredicate = NSPredicate(format: "label == %@", "120,000 steps")
        expectation(for: updatedLimitPredicate, evaluatedWith: limitValue)
        waitForExpectations(timeout: 5)
    }
}
