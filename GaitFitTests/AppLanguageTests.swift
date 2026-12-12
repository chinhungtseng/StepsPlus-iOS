import XCTest

@testable import GaitFit

final class AppLanguageTests: XCTestCase {
    func testDefaultsToEnglishWhenUnsetOrInvalid() {
        let suiteName = "com.test.GaitFit.AppLanguageTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        XCTAssertEqual(AppLanguage.current(from: defaults), .english)
        XCTAssertEqual(AppSettingsReader.load(from: defaults).appLanguage, .english)

        defaults.set("invalid-locale", forKey: AppSettingsKey.appLanguage)
        XCTAssertEqual(AppLanguage.current(from: defaults), .english)
    }

    func testPersistsAndResolvesTraditionalChinese() {
        let suiteName = "com.test.GaitFit.AppLanguagePersist.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(AppLanguage.traditionalChinese.rawValue, forKey: AppSettingsKey.appLanguage)
        let settings = AppSettingsReader.load(from: defaults)
        XCTAssertEqual(settings.appLanguage, .traditionalChinese)
        XCTAssertEqual(settings.appLanguage.displayName, "繁體中文")
        XCTAssertEqual(
            L10n.tr("Settings", zhHant: "設定", defaults: defaults),
            "設定"
        )
    }

    func testLocalizedWalkPresetNamesPreserveCustomTitles() {
        XCTAssertEqual(AppLanguage.english.localizedWalkPresetName("Stroll"), "Stroll")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Stroll"), "散步")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Brisk"), "快走")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Jog"), "慢跑")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Pikmin"), "皮克敏")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Evening Walk"), "Evening Walk")
    }

    @MainActor
    func testStepManagerUsesTraditionalChineseLimitMessage() async {
        let suiteName = "com.test.GaitFit.StepManagerZh.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(AppLanguage.traditionalChinese.rawValue, forKey: AppSettingsKey.appLanguage)
        let store = MockHealthStepStore(initialEntries: [24_500])
        let manager = StepManager(store: store, defaults: defaults)

        let result = await manager.injectSafely(steps: 1_000)
        XCTAssertFalse(result.success)
        XCTAssertTrue(result.message?.contains("已達每日步數上限") == true)
    }
}
