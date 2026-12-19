import AppKit

assert(AppAppearance.system.appearance == nil)
assert(AppAppearance.dark.appearance?.name == .darkAqua)
assert(AppAppearance.light.appearance?.name == .aqua)
assert(SleepStatus.paused(.ac).isPaused)
assert(SleepStatus.paused(.battery).isPaused)
for status in [SleepStatus.active, .off, .lowBattery(20), .unknown] {
    assert(!status.isPaused)
}

for source in Source.allCases {
    for threshold in [1, 20, 45, 99] {
        let ac = Power(isOnBattery: false, percent: 0)
        let low = Power(isOnBattery: true, percent: threshold)
        let charged = Power(isOnBattery: true, percent: threshold + 1)
        let unknown = Power(isOnBattery: true, percent: nil)

        assert(ac.mode(source: source, threshold: threshold) == (source == .battery ? .paused : .active))
        assert(low.mode(source: source, threshold: threshold) == .low)
        assert(charged.mode(source: source, threshold: threshold) == (source == .ac ? .paused : .active))
        assert(unknown.mode(source: source, threshold: threshold) == .unavailable)
    }
}

print("48 power checks passed")

/** Read the translations shipped for one language. */
func translations(_ language: String) throws -> [String: String] {
    let url = URL(fileURLWithPath: "Assets/\(language).lproj/Localizable.strings")
    return try PropertyListDecoder().decode([String: String].self, from: Data(contentsOf: url))
}

let english = try translations("en")
let languages = AppLanguage.allCases.filter { $0 != .system }.map(\.rawValue)
for language in languages {
    let strings = try translations(language)
    assert(strings.keys == english.keys, "Mismatched keys for \(language)")
    for (key, value) in strings {
        assert(!value.isEmpty, "Missing translation for \(language): \(key)")
        for token in ["%lld", "%%", "%@"] {
            assert(key.components(separatedBy: token).count == value.components(separatedBy: token).count,
                   "Invalid format for \(language): \(key)")
        }
    }
}

print("\(english.count) strings checked in \(languages.count) languages")

let infoData = try Data(contentsOf: URL(fileURLWithPath: "Info.plist"))
let info = try PropertyListSerialization.propertyList(from: infoData, format: nil) as! [String: Any]
assert(info["SUEnableAutomaticChecks"] as? Bool == false)
assert(info["SUScheduledCheckInterval"] as? Int == 86_400)
assert(info["SUAllowsAutomaticUpdates"] as? Bool == false)
assert(info["SUSendProfileInfo"] as? Bool == false)
assert(info["SURequireSignedFeed"] as? Bool == true)
assert(info["SURequireFeedBundleIdentifier"] as? Bool == true)
assert(info["SUVerifyUpdateBeforeExtraction"] as? Bool == true)
assert(info["SUFeedURL"] as? String == "https://github.com/VladislavDegtyarenko/MyMacNeverSleeps/releases/latest/download/appcast.xml")
print("Sparkle update policy checks passed")

assert(info["CFBundleIdentifier"] as? String == "local.keepmymacawake.app")
assert(info["CFBundleName"] as? String == "MyMacNeverSleeps")
assert(info["CFBundleExecutable"] as? String == "MyMacNeverSleeps")
print("App identity checks passed")
