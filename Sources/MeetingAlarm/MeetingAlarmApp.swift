import AppKit
import ServiceManagement
import SwiftUI

@main
struct MeetingAlarmApp: App {
    @StateObject private var monitor: CalendarMonitor

    init() {
        // Used by uninstall.sh: remove the login item (only the app itself can) and exit
        // without showing any UI.
        if CommandLine.arguments.contains("--uninstall") {
            try? SMAppService.mainApp.unregister()
            print("MeetingAlarm: login item removed")
            exit(0)
        }

        Prefs.registerDefaults()
        let m = CalendarMonitor()
        _monitor = StateObject(wrappedValue: m)
        m.start()
    }

    var body: some Scene {
        MenuBarExtra("MeetingAlarm", systemImage: "alarm") {
            MenuContent(monitor: monitor)
        }
        .menuBarExtraStyle(.window)

        Window("MeetingAlarm Settings", id: "settings") {
            SettingsView(monitor: monitor)
        }
        .windowResizability(.contentSize)
    }
}

struct MenuContent: View {
    @ObservedObject var monitor: CalendarMonitor
    @Environment(\.openWindow) private var openWindow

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
                Button("Settings…") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "settings")
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 320)
    }
}
