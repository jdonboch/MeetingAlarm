# MeetingAlarm ⏰

**Never miss a meeting again.** MeetingAlarm is a small macOS menu-bar app that watches your
calendar. Shortly before each meeting starts it takes over every screen with a full-screen alert
and rings like a phone. A one-click **Join** button takes you straight into the call.

A notification banner is easy to miss when you're deep in focus. A ringing full-screen alert is not.

## What it does

- **Works with your existing calendars.** It reads everything in the macOS Calendar app,
  including Google Workspace, iCloud, and Exchange accounts. You don't sign in to anything inside
  MeetingAlarm.
- **Full-screen alert on every display**, a configurable time before each meeting (1 minute by
  default). It shows the meeting title, time, and a live countdown.
- **Rings** with a phone-style tone until you respond. You can change the volume or turn the sound off.
- **One-click Join.** It finds the video link in the invite, whether it's in the URL field, the
  location, or the description. It recognizes **Google Meet**, **Zoom**, and **Microsoft Teams**.
- **Snooze** with three buttons (1, 5 and 10 minutes by default, each configurable), or
  **Remind at start**.
- **Keyboard shortcuts** on the alert:

  | Key        | Action                     |
  |------------|----------------------------|
  | `Return`   | Join the meeting           |
  | `1` `2` `3`| Snooze (option 1 / 2 / 3)  |
  | `R`        | Remind me when it starts   |
  | `Esc`      | Dismiss                    |

- **Skips the noise.** All-day events, cancelled events, and meetings you've declined don't
  trigger an alert.
- **Menu-bar dropdown** lists your upcoming meetings with join buttons, plus a **Test alert**
  button.

### Settings
Open the alarm icon in the menu bar and choose **Settings…**:
- How long before a meeting to alert (30 seconds to 15 minutes)
- The three snooze durations
- Only alert for meetings that have a video link
- Ring on/off and volume
- Which calendars to watch
- Launch at login

## Requirements
- macOS 14 (Sonoma) or later on an Apple Silicon Mac
- Xcode Command Line Tools to build it (full Xcode is not required)

## Installation

### 1. Install the Command Line Tools (one time)
If you've never installed developer tools, run:
```sh
xcode-select --install
```

### 2. Clone and build
```sh
git clone https://github.com/jdonboch/MeetingAlarm.git
cd MeetingAlarm
./build.sh --install
```
This compiles the app, copies it to `~/Applications/MeetingAlarm.app`, and launches it.
An alarm-clock icon appears in your menu bar. The app has no Dock icon.

### 3. Allow calendar access
On first launch macOS asks for permission to access your calendars. Click **Allow**.
If you dismissed the prompt, open **System Settings → Privacy & Security → Calendars** and turn
on **MeetingAlarm**.

> **Using Google Calendar?** Your Google account must be added to the Calendar app
> (**System Settings → Internet Accounts → Google**, with *Calendars* turned on).
> MeetingAlarm reads whatever the Calendar app shows.

### 4. Try it
Click the menu-bar icon, then **Test alert**.

### Optional: launch at login
Open **Settings…** from the menu-bar icon and turn on **Launch at login**.

## Updating
```sh
cd MeetingAlarm
git pull
./build.sh --install
```
The app is ad-hoc signed when built locally, so macOS may ask for calendar access again after an
update.

## Uninstalling
1. Quit MeetingAlarm from its menu-bar dropdown.
2. Turn off **Launch at login** first if you enabled it.
3. Delete `~/Applications/MeetingAlarm.app`.

## Sharing a prebuilt app
If someone can't build from source, you can send them the built app:
```sh
./build.sh
ditto -c -k --keepParent build/MeetingAlarm.app MeetingAlarm.zip
```
The app isn't notarized by Apple, so the recipient has to clear the quarantine flag after unzipping
before macOS will open it:
```sh
xattr -dr com.apple.quarantine /path/to/MeetingAlarm.app
```
Alternatively, they can right-click the app and choose **Open**.

To avoid that step, sign the app with an Apple Developer ID certificate and notarize it:
```sh
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" ./build.sh
ditto -c -k --keepParent build/MeetingAlarm.app MeetingAlarm.zip
xcrun notarytool submit MeetingAlarm.zip --keychain-profile <profile> --wait
xcrun stapler staple build/MeetingAlarm.app
ditto -c -k --keepParent build/MeetingAlarm.app MeetingAlarm.zip
```

## How it works
| File | Purpose |
|------|---------|
| `CalendarMonitor.swift` | Reads events through EventKit, filters them, and decides when to alert |
| `AlertPresenter.swift`  | Full-screen windows on each display, snooze timers, and the alert queue |
| `AlertView.swift`       | The alert UI: countdown, Join, Snooze, and Dismiss |
| `Ringer.swift`          | Synthesizes and loops the ringing tone with AVAudioEngine |
| `MeetingLink.swift`     | Finds Meet, Zoom, and Teams links in the event details |
| `SettingsView.swift`    | Settings window |
| `build.sh`              | Builds with SwiftPM and packages and signs the `.app` bundle |

Everything runs locally. MeetingAlarm makes no network requests, and your calendar data never
leaves your Mac.

## License
MIT. See [LICENSE](LICENSE).
