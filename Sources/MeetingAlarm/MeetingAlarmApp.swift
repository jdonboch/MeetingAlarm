import AppKit
import ServiceManagement
import SwiftUI

@main
struct MeetingAlarmApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    init() {
        // Used by uninstall.sh: remove the login item (only the app itself can) and exit
        // without showing any UI.
        if CommandLine.arguments.contains("--uninstall") {
            try? SMAppService.mainApp.unregister()
            print("MeetingAlarm: login item removed")
            exit(0)
        }

        Prefs.registerDefaults()
    }

    var body: some Scene {
        MenuBarExtra("MeetingAlarm", systemImage: "alarm") {
            MenuContent(monitor: appDelegate.monitor)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let monitor = CalendarMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        Prefs.registerDefaults()
        AppDelegate.applyDockPreference()
        monitor.start()
    }

    /// Show or hide the Dock icon according to the "Show in Dock" setting.
    static func applyDockPreference() {
        let show = UserDefaults.standard.bool(forKey: Prefs.showInDock)
        NSApp.setActivationPolicy(show ? .regular : .accessory)
        if show { NSApp.activate(ignoringOtherApps: true) }
    }

    /// Clicking the Dock icon opens Settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        SettingsWindow.show(monitor: monitor)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Right-click menu on the Dock icon.
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let menu = NSMenu()
        let test = NSMenuItem(title: "Test alert", action: #selector(testAlert), keyEquivalent: "")
        test.target = self
        let settings = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(test)
        menu.addItem(settings)
        return menu
    }

    @objc private func testAlert() { monitor.testAlert() }
    @objc private func openSettings() { SettingsWindow.show(monitor: monitor) }
}

/// The Settings window, managed in AppKit so both the menu bar and the Dock can open it.
@MainActor
enum SettingsWindow {
    private static var window: NSWindow?

    static func show(monitor: CalendarMonitor) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(monitor: monitor)))
            w.title = "MeetingAlarm Settings"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct MenuContent: View {
    @ObservedObject var monitor: CalendarMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Upcoming meetings").font(.headline)

            switch monitor.access {
            case .unknown:
                Text("Requesting calendar access…").foregroundStyle(.secondary)
            case .denied:
                Text("Calendar access denied. Enable it in System Settings → Privacy & Security → Calendars.")
                    .foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                Button("Open Privacy Settings") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")!)
                }
            case .granted:
                let items = Array(monitor.upcoming.filter { $0.end > Date() }.prefix(8))
                if items.isEmpty {
                    Text("Nothing in the next 36 hours 🎉").foregroundStyle(.secondary)
                }
                ForEach(items) { m in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Circle().fill(Color(nsColor: m.calendarColor)).frame(width: 8, height: 8)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.title).lineLimit(1)
                            Text(m.start.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if let link = m.link {
                            Button { NSWorkspace.shared.open(link.url) } label: {
                                Image(systemName: "video.fill")
                            }
                            .buttonStyle(.borderless)
                            .help("Join \(link.service)")
                        }
                    }
                }
            }

            Divider()
            HStack {
                Button("Test alert") { monitor.testAlert() }
                Button("Settings…") { SettingsWindow.show(monitor: monitor) }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 320)
    }
}
