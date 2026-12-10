import Foundation

extension Bundle {
    var appName: String {
        if let displayName = object(forInfoDictionaryKey: "CFBundleDisplayName") as? String,
            !displayName.isEmpty
        {
            return displayName
        }
        if let bundleName = object(forInfoDictionaryKey: "CFBundleName") as? String,
            !bundleName.isEmpty
        {
            return bundleName
        }
        return "GaitFit"
    }

    var appVersion: String {
        if let version = object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
            !version.isEmpty
        {
            return version
        }
        return "2.0.0"
    }
}
