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

    func testPersistsAndResolvesAllSupportedLanguages() {
        let suiteName = "com.test.GaitFit.AppLanguagePersist.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defer { defaults.removePersistentDomain(forName: suiteName) }

        for language in AppLanguage.allCases {
            defaults.set(language.rawValue, forKey: AppSettingsKey.appLanguage)
            let settings = AppSettingsReader.load(from: defaults)
            XCTAssertEqual(settings.appLanguage, language)
            XCTAssertFalse(language.displayName.isEmpty)
        }

        XCTAssertEqual(L10n.string(.settingsTitle, language: .english), "Settings")
        XCTAssertEqual(L10n.string(.settingsTitle, language: .traditionalChinese), "設定")
        XCTAssertEqual(L10n.string(.settingsTitle, language: .japanese), "設定")
        XCTAssertEqual(L10n.string(.settingsTitle, language: .korean), "설정")
    }

    func testEveryL10nKeyIsNonEmptyAcrossAllLanguages() {
        for language in AppLanguage.allCases {
            for key in L10nKey.allCases {
                let text = L10n.string(key, language: language)
                XCTAssertFalse(
                    text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "Missing translation for \(key) in \(language.rawValue)"
                )
            }
        }
    }

    func testLocalizedWalkPresetNamesAcrossLanguagesPreserveCustomTitles() {
        XCTAssertEqual(AppLanguage.english.localizedWalkPresetName("Stroll"), "Stroll")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Stroll"), "散步")
        XCTAssertEqual(AppLanguage.japanese.localizedWalkPresetName("Stroll"), "散歩")
        XCTAssertEqual(AppLanguage.korean.localizedWalkPresetName("Stroll"), "산책")

        XCTAssertEqual(AppLanguage.english.localizedWalkPresetName("Endurance"), "Endurance")
        XCTAssertEqual(AppLanguage.traditionalChinese.localizedWalkPresetName("Endurance"), "耐力健走")
        XCTAssertEqual(AppLanguage.japanese.localizedWalkPresetName("Endurance"), "持久ウォーク")
        XCTAssertEqual(AppLanguage.korean.localizedWalkPresetName("Endurance"), "지구력 걷기")

        for language in AppLanguage.allCases {
            XCTAssertEqual(language.localizedWalkPresetName("Evening Walk"), "Evening Walk")
        }
    }

    @MainActor
    func testStepManagerUsesLocalizedDailyLimitMessages() async {
        let expectedSnippets: [(AppLanguage, String)] = [
            (.english, "Daily Limit Reached"),
            (.traditionalChinese, "已達每日步數上限"),
            (.japanese, "1日の上限に達しました"),
            (.korean, "일일 상한에 도달했습니다"),
        ]

        for (language, snippet) in expectedSnippets {
            let suiteName = "com.test.GaitFit.StepManagerLang.\(UUID().uuidString)"
            let defaults = UserDefaults(suiteName: suiteName) ?? .standard
            defer { defaults.removePersistentDomain(forName: suiteName) }

            defaults.set(language.rawValue, forKey: AppSettingsKey.appLanguage)
            let store = MockHealthStepStore(initialEntries: [24_500])
            let manager = StepManager(store: store, defaults: defaults)

            let result = await manager.injectSafely(steps: 1_000)
            XCTAssertFalse(result.success)
            XCTAssertTrue(
                result.message?.contains(snippet) == true,
                "Expected '\(snippet)' in '\(result.message ?? "")' for \(language.rawValue)"
            )
        }
    }
}
