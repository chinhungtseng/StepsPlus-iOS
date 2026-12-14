import XCTest

@testable import GaitFit

final class AppStoreComplianceTests: XCTestCase {
    func testMainBundleIncludesValidPrivacyManifest() throws {
        let manifestURL = try XCTUnwrap(
            Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
            "PrivacyInfo.xcprivacy must be bundled in the main app target"
        )
        let data = try Data(contentsOf: manifestURL)
        let plist = try XCTUnwrap(
            try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )

        XCTAssertEqual(plist["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((plist["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty, true)

        let apiTypes = try XCTUnwrap(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let userDefaultsEntry = apiTypes.first {
            ($0["NSPrivacyAccessedAPIType"] as? String) == "NSPrivacyAccessedAPICategoryUserDefaults"
        }
        let reasons = try XCTUnwrap(userDefaultsEntry?["NSPrivacyAccessedAPITypeReasons"] as? [String])
        XCTAssertTrue(reasons.contains("CA92.1"))
    }

    func testInfoPlistMeetsAppStoreComplianceRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]

        // Export compliance must be declared explicitly as false
        XCTAssertEqual(info["ITSAppUsesNonExemptEncryption"] as? Bool, false)

        // Guideline 2.5.4: silent background audio mode must NOT be declared
        let backgroundModes = info["UIBackgroundModes"] as? [String] ?? []
        XCTAssertFalse(backgroundModes.contains("audio"))

        // Bundle identifier must be a valid reverse-DNS identifier
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        XCTAssertFalse(bundleID.isEmpty)
        XCTAssertTrue(bundleID.contains("."))

        // HealthKit usage descriptions must be present and non-empty
        let shareDesc = info["NSHealthShareUsageDescription"] as? String ?? ""
        let updateDesc = info["NSHealthUpdateUsageDescription"] as? String ?? ""
        XCTAssertFalse(shareDesc.isEmpty)
        XCTAssertFalse(updateDesc.isEmpty)
        XCTAssertFalse(updateDesc.localizedCaseInsensitiveContains("simulated"))
    }
}
