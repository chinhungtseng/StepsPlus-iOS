import XCTest

@testable import GaitFit

final class WalkPresetStoreTests: XCTestCase {
    @MainActor
    private func makeIsolatedDefaults() -> (suiteName: String, defaults: UserDefaults) {
        let suiteName = "com.test.GaitFit.WalkPresetStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        return (suiteName, defaults)
    }

    @MainActor
    func testLoadsDefaultPresetsOnFreshInstall() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = WalkPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(store.presets.map(\.name), ["Stroll", "Brisk", "Jog", "Endurance"])
    }

    @MainActor
    func testAddUpdateRemoveAndPersistPresets() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = WalkPresetStore(defaults: ctx.defaults)
        let addResult = store.addPreset(
            name: "  Evening Walk  ",
            icon: "moon.fill",
            minutesText: "25",
            paceText: "110"
        )
        guard case .success(let added) = addResult else {
            XCTFail("Expected valid preset addition to succeed")
            return
        }
        XCTAssertEqual(added.name, "Evening Walk")
        XCTAssertEqual(added.estimatedSteps, 2_750)

        let updateResult = store.updatePreset(
            id: added.id,
            name: "Night Stroll",
            icon: "unknown.symbol",
            minutesText: "40",
            paceText: "95"
        )
        guard case .success(let updated) = updateResult else {
            XCTFail("Expected preset update to succeed")
            return
        }
        XCTAssertEqual(updated.name, "Night Stroll")
        XCTAssertEqual(updated.icon, "figure.walk")
        XCTAssertEqual(updated.minutes, 40)
        XCTAssertEqual(updated.pace, 95)

        // Reload from UserDefaults and confirm persistence
        let reloaded = WalkPresetStore(defaults: ctx.defaults)
        XCTAssertTrue(reloaded.presets.contains { $0.id == added.id && $0.name == "Night Stroll" })

        reloaded.removePreset(id: added.id)
        XCTAssertFalse(reloaded.presets.contains { $0.id == added.id })

        reloaded.restoreDefaults()
        XCTAssertEqual(reloaded.presets.count, WalkPresetStore.defaultPresets.count)
    }

    @MainActor
    func testValidationRejectsInvalidInputsAndEnforcesCap() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = WalkPresetStore(defaults: ctx.defaults)

        if case .failure(.emptyTitle) = store.addPreset(
            name: "   ", icon: "leaf.fill", minutesText: "30", paceText: "100")
        {
            // expected
        } else {
            XCTFail("Expected emptyTitle error")
        }

        let longTitle = String(repeating: "A", count: WalkPresetStore.maxTitleLength + 1)
        if case .failure(.titleTooLong) = store.addPreset(
            name: longTitle,
            icon: "leaf.fill",
            minutesText: "30",
            paceText: "100"
        ) {
            // expected
        } else {
            XCTFail("Expected titleTooLong error")
        }

        if case .failure(.invalidDuration) = store.addPreset(
            name: "Bad Dur",
            icon: "leaf.fill",
            minutesText: "999",
            paceText: "100"
        ) {
            // expected
        } else {
            XCTFail("Expected invalidDuration error")
        }

        if case .failure(.invalidPace) = store.addPreset(
            name: "Bad Pace",
            icon: "leaf.fill",
            minutesText: "30",
            paceText: "0"
        ) {
            // expected
        } else {
            XCTFail("Expected invalidPace error")
        }

        // Fill up to maxPresetCount and verify the next addition is rejected
        while store.presets.count < WalkPresetStore.maxPresetCount {
            let idx = store.presets.count + 1
            _ = store.addPreset(name: "Preset \(idx)", icon: "leaf.fill", minutesText: "10", paceText: "100")
        }
        if case .failure(.presetLimitReached) = store.addPreset(
            name: "Overflow",
            icon: "leaf.fill",
            minutesText: "10",
            paceText: "100"
        ) {
            // expected
        } else {
            XCTFail("Expected presetLimitReached error")
        }
    }

    @MainActor
    func testCorruptedStorageFallsBackToDefaultsSafely() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(Data("not-valid-json".utf8), forKey: AppSettingsKey.walkPresets)
        let store = WalkPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(store.presets.map(\.name), WalkPresetStore.defaultPresets.map(\.name))
    }
}
