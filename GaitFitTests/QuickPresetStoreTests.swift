import XCTest

@testable import GaitFit

final class QuickPresetStoreTests: XCTestCase {
    @MainActor
    private func makeIsolatedDefaults() -> (suiteName: String, defaults: UserDefaults) {
        let suiteName = "com.test.GaitFit.QuickPresetStoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        return (suiteName, defaults)
    }

    @MainActor
    func testLoadsDefaultPresetsOnFreshInstall() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(store.presets, [100, 1_000, 2_000, 3_000, 5_000, 10_000])
    }

    @MainActor
    func testAddUpdateRemoveRestoreAndPersistence() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = QuickPresetStore(defaults: ctx.defaults)
        let addResult = store.addPreset(text: " 2,500 ")
        XCTAssertEqual(addResult, .success(2_500))
        XCTAssertEqual(store.presets, [100, 1_000, 2_000, 2_500, 3_000, 5_000, 10_000])

        let updateResult = store.updatePreset(oldAmount: 2_500, newText: "750")
        XCTAssertEqual(updateResult, .success(750))
        XCTAssertEqual(store.presets, [100, 750, 1_000, 2_000, 3_000, 5_000, 10_000])

        // Reload from UserDefaults to verify persistence
        let reloaded = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(reloaded.presets, [100, 750, 1_000, 2_000, 3_000, 5_000, 10_000])

        reloaded.removePreset(750)
        XCTAssertFalse(reloaded.presets.contains(750))

        reloaded.restoreDefaults()
        XCTAssertEqual(reloaded.presets, QuickPresetStore.defaultPresets)
    }

    @MainActor
    func testValidationRejectsInvalidDuplicatesAndCapOverflow() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        let store = QuickPresetStore(defaults: ctx.defaults)

        if case .failure(.invalidAmount) = store.addPreset(text: "") {
        } else {
            XCTFail("Expected invalidAmount for empty input")
        }

        if case .failure(.invalidAmount) = store.addPreset(text: "0") {
        } else {
            XCTFail("Expected invalidAmount for zero")
        }

        if case .failure(.invalidAmount) = store.addPreset(text: "50001") {
        } else {
            XCTFail("Expected invalidAmount above single injection cap")
        }

        if case .failure(.duplicateAmount(1_000)) = store.addPreset(text: "1,000") {
        } else {
            XCTFail("Expected duplicateAmount for existing preset")
        }

        // Updating to the same value is allowed; updating to another existing value is rejected
        XCTAssertEqual(store.updatePreset(oldAmount: 1_000, newText: "1000"), .success(1_000))
        if case .failure(.duplicateAmount(2_000)) = store.updatePreset(oldAmount: 1_000, newText: "2000") {
        } else {
            XCTFail("Expected duplicateAmount when colliding with another preset")
        }

        var nextAmount = 500
        while store.presets.count < QuickPresetStore.maxPresetCount {
            _ = store.addPreset(text: String(nextAmount))
            nextAmount += 100
        }
        if case .failure(.presetLimitReached) = store.addPreset(text: "12345") {
        } else {
            XCTFail("Expected presetLimitReached error")
        }
    }

    @MainActor
    func testCorruptedAndDirtyStorageIsSanitizedSafely() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(Data("corrupted".utf8), forKey: AppSettingsKey.quickPresets)
        let fallbackStore = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(fallbackStore.presets, QuickPresetStore.defaultPresets)

        let dirtyValues = [500, -10, 0, 500, 999_999, 250]
        if let encoded = try? JSONEncoder().encode(dirtyValues) {
            ctx.defaults.set(encoded, forKey: AppSettingsKey.quickPresets)
        }
        let sanitizedStore = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(sanitizedStore.presets, [250, 500])
    }

    @MainActor
    func testRespectsConfiguredSingleInjectionCapAndPersistsHighPresets() {
        let ctx = makeIsolatedDefaults()
        defer { ctx.defaults.removePersistentDomain(forName: ctx.suiteName) }

        ctx.defaults.set(100_000, forKey: AppSettingsKey.maxSingleInjection)
        let store = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertEqual(store.addPreset(text: "75,000"), .success(75_000))

        let reloaded = QuickPresetStore(defaults: ctx.defaults)
        XCTAssertTrue(reloaded.presets.contains(75_000))
    }
}
