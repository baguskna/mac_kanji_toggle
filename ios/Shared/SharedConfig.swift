import Foundation

enum SharedConfig {
    /// Both the app and the widget extension read and write rotation state here.
    /// Replace this with your own team's App Group if you use a different bundle id.
    static let appGroupID = "group.com.baguskna.kanjibar"

    static let widgetKind = "KanjiBarWidget"

    static var defaults: UserDefaults {
        // App Groups need a paid developer team on device. When the group is not
        // available, each target falls back to its own defaults so the widget
        // still works (with an independent rotation position).
        if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) != nil,
           let shared = UserDefaults(suiteName: appGroupID) {
            return shared
        }
        return .standard
    }
}
