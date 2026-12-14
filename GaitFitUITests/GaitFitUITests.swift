import XCTest

final class GaitFitUITests: XCTestCase {
    private let uiTimeout: TimeInterval = 15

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
    private func scrollToVisible(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 4) {
        var attempts = 0
        while (!element.exists || !element.isHittable) && attempts < maxSwipes {
            app.swipeUp()
            attempts += 1
        }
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
    func testQuickInjectUpdatesTodayCounterAndStatsTab() {
        let app = launchApp()

        let title = app.staticTexts["quick.title"]
        XCTAssertTrue(title.waitForExistence(timeout: uiTimeout))

        let preset1000 = app.buttons["quick.preset.1000"]
        XCTAssertTrue(preset1000.waitForExistence(timeout: uiTimeout))
        scrollToVisible(preset1000, in: app)
        preset1000.tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Add"].tap()

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: uiTimeout))
        let updatedPredicate = NSPredicate(format: "label == %@", "1,000")
        expectation(for: updatedPredicate, evaluatedWith: todaySteps)
        waitForExpectations(timeout: uiTimeout)

        // Switch to Stats tab and verify deduplicated total + GaitFit source row
        app.tabBars.buttons["Stats"].tap()
        let statsTotal = app.staticTexts["stats.totalSteps"]
        XCTAssertTrue(statsTotal.waitForExistence(timeout: uiTimeout))
        let statsPredicate = NSPredicate(format: "label == %@", "1,000")
        expectation(for: statsPredicate, evaluatedWith: statsTotal)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testDeductFlowReducesSeededSteps() {
        let app = launchApp(extraArguments: ["--uitesting-seed-steps"])

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(todaySteps.label, "1,500")

        app.buttons["quick.mode.deduct"].tap()
        let preset1000 = app.buttons["quick.preset.1000"]
        scrollToVisible(preset1000, in: app)
        preset1000.tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Deduct"].tap()

        let updatedPredicate = NSPredicate(format: "label == %@", "500")
        expectation(for: updatedPredicate, evaluatedWith: todaySteps)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testQuickCustomPresetsAddInjectAndRemove() {
        let app = launchApp()

        let addButton = app.buttons["quick.presets.addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: uiTimeout))
        scrollToVisible(addButton, in: app)
        addButton.tap()

        let amountField = app.textFields["quick.presetEditor.amountField"]
        XCTAssertTrue(amountField.waitForExistence(timeout: uiTimeout))
        amountField.tap()
        amountField.typeText("2500")

        dismissKeyboardIfPresent(in: app)
        let saveButton = app.buttons["quick.presetEditor.saveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: uiTimeout))
        scrollToVisible(saveButton, in: app)
        saveButton.tap()

        let customPreset = app.buttons["quick.preset.2500"]
        XCTAssertTrue(customPreset.waitForExistence(timeout: uiTimeout))
        scrollToVisible(customPreset, in: app)
        customPreset.tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Add"].tap()

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: uiTimeout))
        let injectedPredicate = NSPredicate(format: "label == %@", "2,500")
        expectation(for: injectedPredicate, evaluatedWith: todaySteps)
        waitForExpectations(timeout: uiTimeout)

        // Enter Edit mode and delete the custom 2,500 preset
        let editButton = app.buttons["quick.presets.editButton"]
        if !editButton.isHittable {
            app.swipeDown()
        }
        editButton.tap()

        let deleteCustom = app.buttons["quick.preset.delete.2500"]
        XCTAssertTrue(deleteCustom.waitForExistence(timeout: uiTimeout))
        scrollToVisible(deleteCustom, in: app)
        deleteCustom.tap()

        let gonePredicate = NSPredicate(format: "exists == false")
        expectation(for: gonePredicate, evaluatedWith: customPreset)
        waitForExpectations(timeout: uiTimeout)

        // Adjust Custom Amount maximum cap directly from Quick tab (50,000 -> 100,000) and verify in Settings
        let capEditButton = app.buttons["quick.customCap.editButton"]
        XCTAssertTrue(capEditButton.waitForExistence(timeout: uiTimeout))
        scrollToVisible(capEditButton, in: app)
        capEditButton.tap()

        let capField = app.textFields["quick.customCap.customField"]
        XCTAssertTrue(capField.waitForExistence(timeout: uiTimeout))
        replaceText(in: capField, with: "100000")
        dismissKeyboardIfPresent(in: app)

        let capSave = app.buttons["quick.customCap.saveButton"]
        XCTAssertTrue(capSave.waitForExistence(timeout: uiTimeout))
        scrollToVisible(capSave, in: app)
        capSave.tap()

        app.tabBars.buttons["Settings"].tap()
        let singleLimitValue = app.staticTexts["settings.singleLimit.value"]
        XCTAssertTrue(singleLimitValue.waitForExistence(timeout: uiTimeout))
        scrollToVisible(singleLimitValue, in: app)
        XCTAssertEqual(singleLimitValue.label, "100,000 steps")
    }

    @MainActor
    func testAutoWalkStartPauseResumeAndStopFlow() {
        let app = launchApp()
        app.tabBars.buttons["Auto Walk"].tap()

        let strollPreset = app.buttons["autowalk.preset.stroll"]
        XCTAssertTrue(strollPreset.waitForExistence(timeout: uiTimeout))
        scrollToVisible(strollPreset, in: app)
        strollPreset.tap()

        let estimatedTotal = app.staticTexts["autowalk.estimatedTotal"]
        XCTAssertTrue(estimatedTotal.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(estimatedTotal.label, "2,550 steps")

        let startButton = app.buttons["autowalk.startButton"]
        scrollToVisible(startButton, in: app)
        startButton.tap()

        let statusLabel = app.staticTexts["autowalk.statusLabel"]
        XCTAssertTrue(statusLabel.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(statusLabel.label, "WALKING")

        let pauseResume = app.buttons["autowalk.pauseResumeButton"]
        XCTAssertTrue(pauseResume.waitForExistence(timeout: uiTimeout))
        scrollToVisible(pauseResume, in: app)
        pauseResume.tap()
        XCTAssertEqual(statusLabel.label, "PAUSED")

        pauseResume.tap()
        XCTAssertEqual(statusLabel.label, "WALKING")

        let stopButton = app.buttons["autowalk.stopButton"]
        scrollToVisible(stopButton, in: app)
        stopButton.tap()
        let stopAlert = app.alerts["Stop Auto Walk?"]
        XCTAssertTrue(stopAlert.waitForExistence(timeout: uiTimeout))
        stopAlert.buttons["Stop Walk"].tap()

        XCTAssertTrue(app.buttons["autowalk.startButton"].waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(statusLabel.label, "READY")
    }

    @MainActor
    private func dismissKeyboardIfPresent(in app: XCUIApplication) {
        let doneButton = app.toolbars.buttons["Done"]
        if doneButton.exists && doneButton.isHittable {
            doneButton.tap()
        }
    }

    @MainActor
    func testAutoWalkCustomPresetsAddRemoveAndHumanizeToggle() {
        let app = launchApp()
        app.tabBars.buttons["Auto Walk"].tap()

        // Verify Options starts collapsed, then expands to reveal Humanize Pace & Keep Screen Awake
        let optionsToggle = app.buttons["autowalk.optionsToggle"]
        XCTAssertTrue(optionsToggle.waitForExistence(timeout: uiTimeout))
        scrollToVisible(optionsToggle, in: app)
        let humanizeToggle = app.switches["autowalk.humanizeToggle"]
        XCTAssertFalse(humanizeToggle.exists)

        optionsToggle.tap()
        XCTAssertTrue(humanizeToggle.waitForExistence(timeout: uiTimeout))
        scrollToVisible(humanizeToggle, in: app)
        XCTAssertEqual(humanizeToggle.value as? String, "1")
        humanizeToggle.switches.firstMatch.tap()
        XCTAssertEqual(humanizeToggle.value as? String, "0")
        humanizeToggle.switches.firstMatch.tap()
        XCTAssertEqual(humanizeToggle.value as? String, "1")

        let keepAwakeToggle = app.switches["autowalk.keepAwakeToggle"]
        XCTAssertTrue(keepAwakeToggle.waitForExistence(timeout: uiTimeout))
        scrollToVisible(keepAwakeToggle, in: app)
        XCTAssertEqual(keepAwakeToggle.value as? String, "1")
        keepAwakeToggle.switches.firstMatch.tap()
        XCTAssertEqual(keepAwakeToggle.value as? String, "0")
        keepAwakeToggle.switches.firstMatch.tap()
        XCTAssertEqual(keepAwakeToggle.value as? String, "1")

        // Collapse Options again cleanly
        if !optionsToggle.isHittable {
            app.swipeDown()
        }
        optionsToggle.tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: humanizeToggle)
        waitForExpectations(timeout: uiTimeout)

        // Scroll back up to Presets header if needed, then add a custom preset ("Evening", 20m, 120 spm)
        let addButton = app.buttons["autowalk.presets.addButton"]
        XCTAssertTrue(addButton.waitForExistence(timeout: uiTimeout))
        if !addButton.isHittable {
            app.swipeDown()
        }
        addButton.tap()

        let titleField = app.textFields["autowalk.presetEditor.titleField"]
        XCTAssertTrue(titleField.waitForExistence(timeout: uiTimeout))
        titleField.tap()
        titleField.typeText("Evening")

        let durationField = app.textFields["autowalk.presetEditor.durationField"]
        XCTAssertTrue(durationField.waitForExistence(timeout: uiTimeout))
        replaceText(in: durationField, with: "20")

        let paceField = app.textFields["autowalk.presetEditor.paceField"]
        XCTAssertTrue(paceField.waitForExistence(timeout: uiTimeout))
        replaceText(in: paceField, with: "120")

        dismissKeyboardIfPresent(in: app)
        let saveButton = app.buttons["autowalk.presetEditor.saveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: uiTimeout))
        scrollToVisible(saveButton, in: app)
        saveButton.tap()

        let customPreset = app.buttons["autowalk.preset.evening"]
        XCTAssertTrue(customPreset.waitForExistence(timeout: uiTimeout))

        let estimatedTotal = app.staticTexts["autowalk.estimatedTotal"]
        XCTAssertTrue(estimatedTotal.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(estimatedTotal.label, "2,400 steps")

        // Enter Edit mode, scroll presets to reveal Evening, and delete it
        let editButton = app.buttons["autowalk.presets.editButton"]
        if !editButton.isHittable {
            app.swipeDown()
        }
        editButton.tap()
        let strollPreset = app.buttons["autowalk.preset.stroll"]
        if strollPreset.exists {
            strollPreset.swipeLeft()
        }
        let deleteEvening = app.buttons["autowalk.preset.delete.evening"]
        XCTAssertTrue(deleteEvening.waitForExistence(timeout: uiTimeout))
        deleteEvening.tap()

        let gonePredicate = NSPredicate(format: "exists == false")
        expectation(for: gonePredicate, evaluatedWith: customPreset)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testSettingsThemeToggleAndCustomDailyLimit() {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        let darkToggle = app.switches["settings.darkThemeToggle"]
        XCTAssertTrue(darkToggle.waitForExistence(timeout: uiTimeout))
        // Default theme must be Light (switch OFF = "0")
        XCTAssertEqual(darkToggle.value as? String, "0")

        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "1")

        // Switch back to Light
        darkToggle.switches.firstMatch.tap()
        XCTAssertEqual(darkToggle.value as? String, "0")

        // Increment Daily Step Limit from 25,000 -> 26,000
        let limitValue = app.staticTexts["settings.dailyLimit.value"]
        XCTAssertTrue(limitValue.waitForExistence(timeout: uiTimeout))
        scrollToVisible(limitValue, in: app)
        XCTAssertEqual(limitValue.label, "25,000 steps")

        let incrementButton = app.buttons["settings.dailyLimit.increment"]
        scrollToVisible(incrementButton, in: app)
        incrementButton.tap()
        XCTAssertEqual(limitValue.label, "26,000 steps")

        // Open custom daily limit sheet and enter 120,000
        let editButton = app.buttons["settings.dailyLimit.editButton"]
        scrollToVisible(editButton, in: app)
        editButton.tap()

        let customField = app.textFields["settings.dailyLimit.customField"]
        XCTAssertTrue(customField.waitForExistence(timeout: uiTimeout))
        replaceText(in: customField, with: "120000")

        let saveButton = app.buttons["settings.dailyLimit.saveButton"]
        XCTAssertTrue(saveButton.waitForExistence(timeout: uiTimeout))
        saveButton.tap()

        let updatedLimitPredicate = NSPredicate(format: "label == %@", "120,000 steps")
        expectation(for: updatedLimitPredicate, evaluatedWith: limitValue)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testSettingsLanguageDropdownSwitchesAllLanguages() {
        let app = launchApp()
        app.tabBars.buttons["Settings"].tap()

        // Default language must be English
        let settingsTitle = app.staticTexts["settings.title"]
        XCTAssertTrue(settingsTitle.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(settingsTitle.label, "Settings")

        let languageMenu = app.buttons["settings.language.menu"]
        XCTAssertTrue(languageMenu.waitForExistence(timeout: uiTimeout))

        // Switch to 繁體中文 via dropdown
        languageMenu.tap()
        let zhOption = app.buttons["繁體中文"]
        XCTAssertTrue(zhOption.waitForExistence(timeout: uiTimeout))
        zhOption.tap()

        expectation(for: NSPredicate(format: "label == %@", "設定"), evaluatedWith: settingsTitle)
        waitForExpectations(timeout: uiTimeout)
        XCTAssertTrue(app.tabBars.buttons["快速"].waitForExistence(timeout: uiTimeout))

        // Switch to 日本語 via dropdown
        languageMenu.tap()
        let jaOption = app.buttons["日本語"]
        XCTAssertTrue(jaOption.waitForExistence(timeout: uiTimeout))
        jaOption.tap()

        XCTAssertTrue(app.tabBars.buttons["クイック"].waitForExistence(timeout: uiTimeout))

        // Switch to 한국어 via dropdown
        languageMenu.tap()
        let koOption = app.buttons["한국어"]
        XCTAssertTrue(koOption.waitForExistence(timeout: uiTimeout))
        koOption.tap()

        expectation(for: NSPredicate(format: "label == %@", "설정"), evaluatedWith: settingsTitle)
        waitForExpectations(timeout: uiTimeout)
        XCTAssertTrue(app.tabBars.buttons["빠른 입력"].waitForExistence(timeout: uiTimeout))

        // Switch back to English via dropdown
        languageMenu.tap()
        let enOption = app.buttons["English"]
        XCTAssertTrue(enOption.waitForExistence(timeout: uiTimeout))
        enOption.tap()

        expectation(for: NSPredicate(format: "label == %@", "Settings"), evaluatedWith: settingsTitle)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testStatsChartsGranularitySwitcherAndInsights() {
        let app = launchApp(extraArguments: ["--uitesting-seed-steps", "--uitesting-seed-multisource"])
        app.tabBars.buttons["Stats"].tap()

        let totalSteps = app.staticTexts["stats.totalSteps"]
        XCTAssertTrue(totalSteps.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(totalSteps.label, "2,900")

        let activeHours = app.staticTexts["stats.kpi.activeHours"]
        XCTAssertTrue(activeHours.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(activeHours.label, "1h")

        let callout = app.staticTexts["stats.activityChart.callout"]
        XCTAssertTrue(callout.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(callout.label.contains("2,900"))

        // Verify source category filter chips exist and filter the chart callout
        let iPhoneChip = app.buttons["stats.chart.source.iphone"]
        XCTAssertTrue(iPhoneChip.waitForExistence(timeout: uiTimeout))
        scrollToVisible(iPhoneChip, in: app)
        iPhoneChip.tap()
        expectation(for: NSPredicate(format: "label CONTAINS %@", "800"), evaluatedWith: callout)
        waitForExpectations(timeout: uiTimeout)

        let allSourcesChip = app.buttons["stats.chart.source.all"]
        XCTAssertTrue(allSourcesChip.waitForExistence(timeout: uiTimeout))
        allSourcesChip.tap()
        expectation(for: NSPredicate(format: "label CONTAINS %@", "2,900"), evaluatedWith: callout)
        waitForExpectations(timeout: uiTimeout)

        // Switch to 60 Min (5-minute buckets)
        let minutesButton = app.buttons["stats.chart.range.minutes"]
        XCTAssertTrue(minutesButton.waitForExistence(timeout: uiTimeout))
        if !minutesButton.isHittable {
            app.swipeDown()
        }
        minutesButton.tap()
        XCTAssertTrue(callout.label.contains("2,900"))

        // Switch to 7 Days
        let weeklyButton = app.buttons["stats.chart.range.weekly"]
        XCTAssertTrue(weeklyButton.waitForExistence(timeout: uiTimeout))
        weeklyButton.tap()
        let avgPredicate = NSPredicate(format: "label CONTAINS %@", "7-day avg")
        expectation(for: avgPredicate, evaluatedWith: callout)
        waitForExpectations(timeout: uiTimeout)

        // Verify cumulative curve card exists on Stats
        let cumulativeChart = app.otherElements["stats.cumulativeChart"]
        scrollToVisible(cumulativeChart, in: app)
        XCTAssertTrue(cumulativeChart.exists)
    }

    @MainActor
    func testQuickActionAddPresetInjectsDirectlyWithoutOpeningSheetOrKeyboard() {
        let app = launchApp(extraArguments: [
            "--uitesting-seed-steps",
            "--uitesting-quick-action=add1000",
        ])

        // Seeded 1,500 steps + 1,000 preset quick action = 2,500 steps directly with no confirmation sheet
        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: uiTimeout))
        expectation(for: NSPredicate(format: "label == %@", "2,500"), evaluatedWith: todaySteps)
        waitForExpectations(timeout: uiTimeout)

        // Ensure no text field was forced into focus
        let customField = app.textFields["quick.customField"]
        if customField.exists {
            XCTAssertFalse((customField.value(forKey: "hasKeyboardFocus") as? Bool) == true)
        }
    }

    @MainActor
    func testQuickActionAutoWalkLaunchesDirectlyToAutoWalkTab() {
        let app = launchApp(extraArguments: ["--uitesting-quick-action=autowalk"])

        let statusLabel = app.staticTexts["autowalk.statusLabel"]
        XCTAssertTrue(statusLabel.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(statusLabel.label, "READY")

        let startButton = app.buttons["autowalk.startButton"]
        XCTAssertTrue(startButton.waitForExistence(timeout: uiTimeout))
    }

    @MainActor
    func testQuickWhenPillExpandsCardBackdatesAndAutoResetsToNow() {
        // Launch with seeded today steps (1,500) and a custom date 3 days ago pre-selected
        let app = launchApp(extraArguments: [
            "--uitesting-seed-steps",
            "--uitesting-backdate-days=3",
        ])

        let todaySteps = app.staticTexts["quick.todaySteps"]
        XCTAssertTrue(todaySteps.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(todaySteps.label, "1,500")

        // Expand collapsible date/time card, switch to Natural Walk, verify Auto-reset to Now defaults ON
        let whenPill = app.buttons["quick.whenPill"]
        XCTAssertTrue(whenPill.waitForExistence(timeout: uiTimeout))
        whenPill.tap()

        let naturalWalkButton = app.buttons["quick.when.spread.naturalWalk"]
        XCTAssertTrue(naturalWalkButton.waitForExistence(timeout: uiTimeout))
        naturalWalkButton.tap()

        let autoResetToggle = app.switches["quick.when.autoResetToggle"]
        XCTAssertTrue(autoResetToggle.waitForExistence(timeout: uiTimeout))
        XCTAssertEqual(autoResetToggle.value as? String, "1")

        // Inject 1,000 steps into that past date
        let preset1000 = app.buttons["quick.preset.1000"]
        scrollToVisible(preset1000, in: app)
        preset1000.tap()

        let confirmAlert = app.alerts["Confirm Action"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Add"].tap()

        // Wait for Auto-reset to Now to restore "When: Now" on the pill
        if !whenPill.isHittable {
            app.swipeDown()
        }
        expectation(for: NSPredicate(format: "label CONTAINS %@", "When: Now"), evaluatedWith: whenPill)
        waitForExpectations(timeout: uiTimeout)

        // Today's live counter must stay at 1,500 (backdated steps went to 3 days ago, not Today)
        XCTAssertEqual(todaySteps.label, "1,500")
    }

    @MainActor
    func testManuallyPickingYesterdayFromCalendarUpdatesWhenPill() {
        let app = launchApp()

        let whenPill = app.buttons["quick.whenPill"]
        XCTAssertTrue(whenPill.waitForExistence(timeout: uiTimeout))
        XCTAssertTrue(whenPill.label.contains("When: Now"))

        whenPill.tap()

        let datePicker = app.datePickers["quick.whenDatePicker"]
        XCTAssertTrue(datePicker.waitForExistence(timeout: uiTimeout))
        // Tap the date button inside the compact DatePicker to open the calendar popover
        let dateButton = datePicker.buttons.element(boundBy: 0)
        XCTAssertTrue(dateButton.waitForExistence(timeout: uiTimeout))
        dateButton.tap()

        let calendar = Calendar.current
        let today = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today.addingTimeInterval(-86_400)
        if calendar.component(.day, from: today) == 1 {
            let prevMonth = app.buttons["Previous Month"]
            if prevMonth.waitForExistence(timeout: 5) {
                prevMonth.tap()
            }
        }

        let usLocale = Locale(identifier: "en_US")
        let yesterdayMonthDay = yesterday.formatted(.dateTime.month(.wide).day().locale(usLocale))
        let dayPredicate = NSPredicate(format: "label CONTAINS %@", yesterdayMonthDay)
        let yesterdayCell = app.buttons.matching(dayPredicate).firstMatch
        XCTAssertTrue(yesterdayCell.waitForExistence(timeout: uiTimeout))
        yesterdayCell.tap()

        // Dismiss the calendar popover by tapping outside the modal popover
        let dismissRegion = app.otherElements["PopoverDismissRegion"]
        if dismissRegion.exists {
            dismissRegion.tap()
        } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        }

        let expectedShortDate = yesterday.formatted(.dateTime.month(.abbreviated).day().locale(usLocale))
        expectation(for: NSPredicate(format: "label CONTAINS %@", expectedShortDate), evaluatedWith: whenPill)
        waitForExpectations(timeout: uiTimeout)

        // Reset button should appear and restore "When: Now"
        let resetButton = app.buttons["quick.whenReset"]
        XCTAssertTrue(resetButton.waitForExistence(timeout: uiTimeout))
        resetButton.tap()
        expectation(for: NSPredicate(format: "label CONTAINS %@", "When: Now"), evaluatedWith: whenPill)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testEraseGaitFitStepsByDayFromSettingsAndStatsPreservesExternalSources() {
        let app = launchApp(extraArguments: [
            "--uitesting-seed-steps",
            "--uitesting-seed-multisource",
            "--uitesting-seed-yesterday",
        ])

        // 1. Open Erase GaitFit Steps from Settings -> Data Management and erase Yesterday (3,200 steps)
        app.tabBars.buttons["Settings"].tap()
        let eraseRow = app.buttons["settings.eraseStepsButton"]
        XCTAssertTrue(eraseRow.waitForExistence(timeout: uiTimeout))
        scrollToVisible(eraseRow, in: app)
        eraseRow.tap()

        let yesterdayPreset = app.buttons["erase.preset.yesterday"]
        XCTAssertTrue(yesterdayPreset.waitForExistence(timeout: uiTimeout))
        yesterdayPreset.tap()

        let previewSteps = app.staticTexts["erase.preview.steps"]
        XCTAssertTrue(previewSteps.waitForExistence(timeout: uiTimeout))
        expectation(for: NSPredicate(format: "label == %@", "3,200 steps"), evaluatedWith: previewSteps)
        waitForExpectations(timeout: uiTimeout)

        let confirmButton = app.buttons["erase.confirmButton"]
        scrollToVisible(confirmButton, in: app)
        confirmButton.tap()

        let confirmAlert = app.alerts["Erase GaitFit Steps?"]
        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Erase Permanently"].tap()

        // Verify sheet dismisses and toast confirms 3,200 steps erased
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: confirmButton)
        waitForExpectations(timeout: uiTimeout)
        let toastText = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "3,200")).firstMatch
        XCTAssertTrue(toastText.waitForExistence(timeout: uiTimeout))

        // 2. Switch to Stats: Today total must still be 2,900 (1,500 GaitFit + 800 iPhone + 600 Apple Watch)
        app.tabBars.buttons["Stats"].tap()
        let statsTotal = app.staticTexts["stats.totalSteps"]
        XCTAssertTrue(statsTotal.waitForExistence(timeout: uiTimeout))
        expectation(for: NSPredicate(format: "label == %@", "2,900"), evaluatedWith: statsTotal)
        waitForExpectations(timeout: uiTimeout)

        // Open Erase shortcut from Stats -> By Source, erase Today's GaitFit steps (1,500)
        let statsEraseButton = app.buttons["stats.eraseStepsButton"]
        scrollToVisible(statsEraseButton, in: app, maxSwipes: 6)
        XCTAssertTrue(statsEraseButton.waitForExistence(timeout: uiTimeout))
        statsEraseButton.tap()

        XCTAssertTrue(previewSteps.waitForExistence(timeout: uiTimeout))
        expectation(for: NSPredicate(format: "label == %@", "1,500 steps"), evaluatedWith: previewSteps)
        waitForExpectations(timeout: uiTimeout)

        scrollToVisible(confirmButton, in: app)
        confirmButton.tap()

        XCTAssertTrue(confirmAlert.waitForExistence(timeout: uiTimeout))
        confirmAlert.buttons["Erase Permanently"].tap()

        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: confirmButton)
        waitForExpectations(timeout: uiTimeout)

        // Scroll back to top of Stats and verify external sources (800 iPhone + 600 Watch = 1,400) survived
        var upAttempts = 0
        while (!statsTotal.exists || !statsTotal.isHittable) && upAttempts < 6 {
            app.swipeDown()
            upAttempts += 1
        }
        expectation(for: NSPredicate(format: "label == %@", "1,400"), evaluatedWith: statsTotal)
        waitForExpectations(timeout: uiTimeout)
    }

    @MainActor
    func testPrivacyPolicySheetOpensFromSettingsAndDismissesCleanly() {
        let app = launchApp()

        app.tabBars.buttons["Settings"].tap()
        let privacyRow = app.buttons["settings.privacyPolicyButton"]
        scrollToVisible(privacyRow, in: app, maxSwipes: 6)
        XCTAssertTrue(privacyRow.waitForExistence(timeout: uiTimeout))
        privacyRow.tap()

        let badgeTitle = app.staticTexts["privacyPolicy.badgeTitle"]
        XCTAssertTrue(badgeTitle.waitForExistence(timeout: uiTimeout))

        let doneButton = app.buttons["privacyPolicy.doneButton"]
        XCTAssertTrue(doneButton.waitForExistence(timeout: uiTimeout))
        doneButton.tap()

        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: badgeTitle)
        waitForExpectations(timeout: uiTimeout)
    }
}
