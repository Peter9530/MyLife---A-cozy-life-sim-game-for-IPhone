import Foundation
import Testing
@testable import MyLife

/// What App Store Connect checks on upload (milestone 12). The tests run inside the app, so `Bundle.main` is MyLife.app.
struct ReleaseTests {

    @Test func thePrivacyManifestShipsAndDeclaresNoTracking() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let data = try Data(contentsOf: url)
        let object = try PropertyListSerialization.propertyList(from: data, format: nil)
        let plist = object as? [String: Any] ?? [:]
        #expect(!plist.isEmpty)
        #expect(plist["NSPrivacyTracking"] as? Bool == false)
        #expect((plist["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
        let apis = plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
        let categories = apis.compactMap { $0["NSPrivacyAccessedAPIType"] as? String }
        #expect(categories.contains("NSPrivacyAccessedAPICategorySystemBootTime"))
    }

    @Test func theAppIsReadyForUpload() {
        let info = Bundle.main.infoDictionary ?? [:]
        #expect(info["CFBundleShortVersionString"] as? String == "1.0")
        #expect(info["CFBundleDisplayName"] as? String == "MyLife")
        #expect(info["ITSAppUsesNonExemptEncryption"] as? Bool == false)
        #expect(info["UILaunchScreen"] != nil)
        let build = Int(info["CFBundleVersion"] as? String ?? "") ?? 0
        #expect(build >= 1)
    }
}
