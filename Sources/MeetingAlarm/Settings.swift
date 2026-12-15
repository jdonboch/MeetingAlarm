import Foundation

enum AlertStyle: String, CaseIterable, Identifiable {
    case fullScreen, window
    var id: String { rawValue }
    var label: String {
        switch self {
        case .fullScreen: "Full screen (covers every display)"
        case .window: "Window (can be moved to the background)"
        }
    }
}

/// UserDefaults keys shared by the settings UI (@AppStorage) and the monitor.
enum Prefs {
    static let leadSeconds = "leadSeconds"          // how long before start to alert
    static let snoozeKeys = ["snooze1", "snooze2", "snooze3"] // the three snooze choices, in minutes
    static let snoozeDefaults = [1, 5, 10]
    static let alertStyle = "alertStyle"            // AlertStyle raw value
    static let playSound = "playSound"
    static let volume = "volume"
    static let maxRings = "maxRings"                // rings before the sound stops; 0 = until dismissed
    static let onlyWithLink = "onlyWithLink"        // only alert for events with a video link
    static let showInDock = "showInDock"            // show a Dock icon (menu-bar icon is always shown)
    static let disabledCalendars = "disabledCalendars" // [String] calendar identifiers to ignore

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            leadSeconds: 60,
            alertStyle: AlertStyle.fullScreen.rawValue,
            playSound: true,
            volume: 0.8,
            maxRings: 20,
            onlyWithLink: false,
            showInDock: true,
            disabledCalendars: [String](),
            snoozeKeys[0]: snoozeDefaults[0],
            snoozeKeys[1]: snoozeDefaults[1],
            snoozeKeys[2]: snoozeDefaults[2],
        ])
    }

    static var style: AlertStyle {
        AlertStyle(rawValue: UserDefaults.standard.string(forKey: alertStyle) ?? "") ?? .fullScreen
    }
    static var lead: TimeInterval { TimeInterval(UserDefaults.standard.integer(forKey: leadSeconds)) }
    static var disabled: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: disabledCalendars) ?? [])
    }
}
