#!/bin/bash
# MeetingAlarm uninstaller.
#
#   curl -fsSL https://raw.githubusercontent.com/jdonboch/MeetingAlarm/main/uninstall.sh | bash
#
# Quits the app, removes its login item, deletes the app, its settings, and its
# Calendar permission.

# Everything is inside main() so a partially downloaded script never runs.
main() {
    set -uo pipefail

    local bundle_id="local.meetingalarm.MeetingAlarm"
    local apps=("$HOME/Applications/MeetingAlarm.app" "/Applications/MeetingAlarm.app")

    bold() { printf '\033[1m%s\033[0m\n' "$*"; }
    info() { printf '==> %s\n' "$*"; }

    bold "MeetingAlarm uninstaller"

    # 1. Quit the running app.
    if pgrep -x MeetingAlarm >/dev/null 2>&1; then
        info "Quitting MeetingAlarm"
        osascript -e 'quit app id "'"$bundle_id"'"' >/dev/null 2>&1 || true
        sleep 1
        pkill -x MeetingAlarm 2>/dev/null || true
    fi

    # 2. Remove the login item, then 3. delete the app.
    local found=0 login_item_removed=0 app bin
    for app in "${apps[@]}"; do
        [[ -d "$app" ]] || continue
        found=1
        bin="$app/Contents/MacOS/MeetingAlarm"
        # Older builds don't understand --uninstall (they would just launch), so check
        # for the message that only builds with --uninstall contain.
        if [[ -x "$bin" ]] && grep -q -a "MeetingAlarm: login item removed" "$bin" 2>/dev/null; then
            info "Removing login item"
            "$bin" --uninstall >/dev/null 2>&1 && login_item_removed=1
        fi
        info "Deleting $app"
        rm -rf "$app" 2>/dev/null || sudo rm -rf "$app"
    done
    (( found )) || info "MeetingAlarm.app not found in ~/Applications or /Applications (already deleted?)"

    # 4. Settings.
    if defaults read "$bundle_id" >/dev/null 2>&1; then
        info "Deleting settings"
        defaults delete "$bundle_id" >/dev/null 2>&1 || true
    fi

    # 5. Calendar permission.
    info "Removing Calendar permission"
    tccutil reset Calendar "$bundle_id" >/dev/null 2>&1 || true

    echo
    bold "✅ MeetingAlarm has been uninstalled."
    if (( ! login_item_removed )); then
        echo "   If you had turned on “Launch at login”, check System Settings → General → Login Items"
        echo "   and remove any leftover MeetingAlarm entry."
    fi
}

main "$@"
