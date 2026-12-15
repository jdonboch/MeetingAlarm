import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @ObservedObject var monitor: CalendarMonitor

    @AppStorage(Prefs.leadSeconds) private var leadSeconds = 60
    @AppStorage(Prefs.snoozeKeys[0]) private var snooze1 = Prefs.snoozeDefaults[0]
    @AppStorage(Prefs.snoozeKeys[1]) private var snooze2 = Prefs.snoozeDefaults[1]
    @AppStorage(Prefs.snoozeKeys[2]) private var snooze3 = Prefs.snoozeDefaults[2]
    @AppStorage(Prefs.alertStyle) private var alertStyle = AlertStyle.fullScreen.rawValue
    @AppStorage(Prefs.playSound) private var playSound = true
    @AppStorage(Prefs.volume) private var volume = 0.8
    @AppStorage(Prefs.maxRings) private var maxRings = 20
    @AppStorage(Prefs.onlyWithLink) private var onlyWithLink = false
    @AppStorage(Prefs.showInDock) private var showInDock = true
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var disabled = Prefs.disabled

    private let leadChoices = [30, 60, 120, 180, 300, 600, 900]
    private let ringChoices = [5, 10, 20, 40, 0]

    var body: some View {
        Form {
            Section("Alert") {
                Picker("Alert style", selection: $alertStyle) {
                    ForEach(AlertStyle.allCases) { Text($0.label).tag($0.rawValue) }
                }
                Picker("Alert before meeting", selection: $leadSeconds) {
                    ForEach(leadChoices, id: \.self) { s in
                        Text(s < 60 ? "\(s) seconds" : "\(s / 60) minute\(s == 60 ? "" : "s")").tag(s)
                    }
                }
                Toggle("Only alert for meetings with a video link", isOn: $onlyWithLink)
            }

            Section {
                Stepper("Option 1: \(snooze1) min", value: $snooze1, in: 1...60)
                Stepper("Option 2: \(snooze2) min", value: $snooze2, in: 1...60)
                Stepper("Option 3: \(snooze3) min", value: $snooze3, in: 1...60)
            } header: {
                Text("Snooze options")
            } footer: {
                Text("Shown as three buttons on the alert. Keys 1, 2 and 3 pick them.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Sound") {
                Toggle("Ring", isOn: $playSound)
                Slider(value: $volume, in: 0...1) { Text("Volume") }
                    .disabled(!playSound)
                Picker("Stop ringing after", selection: $maxRings) {
                    ForEach(ringChoices, id: \.self) { n in
                        Text(n == 0 ? "Never (ring until dismissed)" : ringLabel(n)).tag(n)
                    }
                }
                .disabled(!playSound)
            }

            Section("Calendars") {
                if monitor.calendars.isEmpty {
                    Text("No calendars available").foregroundStyle(.secondary)
                }
                ForEach(monitor.calendars, id: \.calendarIdentifier) { cal in
                    Toggle(isOn: Binding(
                        get: { !disabled.contains(cal.calendarIdentifier) },
                        set: { on in
                            if on { disabled.remove(cal.calendarIdentifier) } else { disabled.insert(cal.calendarIdentifier) }
                            UserDefaults.standard.set(Array(disabled), forKey: Prefs.disabledCalendars)
                            monitor.refresh()
                        })) {
                        HStack {
                            Circle().fill(Color(nsColor: cal.color)).frame(width: 10, height: 10)
                            Text(cal.title)
                            Text(cal.source?.title ?? "").foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section("General") {
                Toggle("Show in Dock", isOn: $showInDock)
                    .onChange(of: showInDock) { _, _ in
                        AppDelegate.applyDockPreference()
                        // Changing the Dock policy can hide our windows; bring Settings back.
                        SettingsWindow.show(monitor: monitor)
                    }
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        do {
                            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                        } catch {
                            NSLog("MeetingAlarm: launch-at-login failed: \(error)")
                            launchAtLogin = SMAppService.mainApp.status == .enabled
                        }
                    }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 680)
        .onChange(of: leadSeconds) { _, _ in monitor.refresh() }
        .onChange(of: onlyWithLink) { _, _ in monitor.refresh() }
    }

    private func ringLabel(_ n: Int) -> String {
        let s = n * Ringer.ringSeconds
        return "\(n) rings (\(s < 60 ? "\(s) seconds" : "\(s / 60) minute\(s == 60 ? "" : "s")"))"
    }
}
