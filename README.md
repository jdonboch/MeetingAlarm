<img src="Resources/AppIcon-preview.png" width="128" alt="MeetingAlarm icon" align="right">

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
- **Or a regular window**, if you prefer. Set **Alert style** to *Window* and the alert opens in
  front of your other apps, but you can move it behind them. Switching to another app stops the
  ringing and leaves the window open. Closing it dismisses the alert.
- **Rings** with a phone-style tone, for 1 minute by default. The alert stays on screen after the ringing stops. You can change how long it rings, change the volume or turn the sound off.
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
- **Dock icon.** Click it to open Settings, or right-click it for **Test alert** and
  **Settings…**. You can hide it in Settings.

### Settings
Open the alarm icon in the menu bar and choose **Settings…**:
- Alert style: full screen or a regular window
- How long before a meeting to alert (30 seconds to 15 minutes)
- The three snooze durations
- Only alert for meetings that have a video link
- Ring on/off, volume, and how many rings before it stops
- Which calendars to watch
- Show in Dock (the menu-bar icon is always shown)
- Launch at login

## Requirements
- macOS 14 (Sonoma) or later on an Apple Silicon Mac
- Xcode Command Line Tools to build it (full Xcode is not required)

## Installation

### Quick install
Paste this into Terminal:
```sh
curl -fsSL https://raw.githubusercontent.com/jdonboch/MeetingAlarm/main/install.sh | bash
```
The [install script](install.sh):
1. checks for macOS 14+ and the Xcode Command Line Tools. If the tools are missing, it opens
   Apple's installer. Run the command again once that finishes.
2. downloads the source into a temporary folder
3. builds the app, copies it to `~/Applications/MeetingAlarm.app`, and launches it
4. deletes the temporary folder, so no source code is left on your Mac

The app appears in your Dock and as an alarm-clock icon in your menu bar.

> Piping a script into `bash` runs it with your permissions. To read it before you run it,
> open [install.sh](install.sh).

### Manual install
```sh
xcode-select --install   # only if you don't have the Command Line Tools yet
git clone https://github.com/jdonboch/MeetingAlarm.git
cd MeetingAlarm
./build.sh --install
```

### After installing
1. **Allow calendar access.** On first launch macOS asks for permission to access your
   calendars. Click **Allow**. If you dismissed the prompt, open
   **System Settings → Privacy & Security → Calendars** and turn on **MeetingAlarm**.
2. **Try it.** Click the menu-bar icon, then **Test alert**.
3. **Optional:** open **Settings…** from the menu-bar icon and turn on **Launch at login**.

> **Using Google Calendar?** Your Google account must be added to the Calendar app
> (**System Settings → Internet Accounts → Google**, with *Calendars* turned on).
> MeetingAlarm reads whatever the Calendar app shows.

## Updating
Run the quick-install command again. It downloads the latest version, rebuilds the app, and
replaces your copy. If you installed manually, run `git pull` and then `./build.sh --install` instead.

The app is ad-hoc signed when built locally, so macOS may ask for calendar access again after an
update.

## Uninstalling
Paste this into Terminal:
```sh
curl -fsSL https://raw.githubusercontent.com/jdonboch/MeetingAlarm/main/uninstall.sh | bash
```
The [uninstall script](uninstall.sh):
1. quits the app
2. removes the **Launch at login** item
3. deletes `MeetingAlarm.app` from `~/Applications` (or `/Applications`)
4. deletes its settings
5. removes its Calendar permission

If you cloned the repo manually, you can run `./uninstall.sh` from it instead, then delete the
`MeetingAlarm` folder.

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
| `install.sh`            | One-line installer: downloads, builds, installs, and cleans up |
| `uninstall.sh`          | One-line uninstaller: removes the app, login item, settings, and Calendar permission |
| `scripts/make-icon.swift` | Draws the app icon (`Resources/AppIcon.icns`). Run `swift scripts/make-icon.swift` to regenerate it |

Everything runs locally. MeetingAlarm makes no network requests, and your calendar data never
leaves your Mac.

## License
MIT. See [LICENSE](LICENSE).
