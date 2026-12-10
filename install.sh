#!/bin/bash
# MeetingAlarm installer / updater.
#
#   curl -fsSL https://raw.githubusercontent.com/jdonboch/MeetingAlarm/main/install.sh | bash
#
# Downloads the source into a temporary folder, builds it, installs
# MeetingAlarm.app into ~/Applications, then deletes the temporary folder.
# Re-run the same command to update.
#
# Environment overrides:
#   MEETINGALARM_REF   branch or tag to install (default: main)

# Everything is inside main() so a partially downloaded script never runs.
main() {
    set -euo pipefail

    local repo="https://github.com/jdonboch/MeetingAlarm.git"
    local ref="${MEETINGALARM_REF:-main}"

    bold() { printf '\033[1m%s\033[0m\n' "$*"; }
    info() { printf '==> %s\n' "$*"; }
    fail() { printf '\033[31mError:\033[0m %s\n' "$*" >&2; exit 1; }

    bold "MeetingAlarm installer"

    # --- Requirements -------------------------------------------------------
    [[ "$(uname -s)" == "Darwin" ]] || fail "MeetingAlarm only runs on macOS."

    local major
    major="$(sw_vers -productVersion | cut -d. -f1)"
    (( major >= 14 )) || fail "macOS 14 (Sonoma) or later is required (you have $(sw_vers -productVersion))."

    if ! xcode-select -p >/dev/null 2>&1 || ! xcrun --find swift >/dev/null 2>&1; then
        info "The Xcode Command Line Tools are required to build MeetingAlarm."
        info "Opening the installer. Finish it, then run this command again."
        xcode-select --install >/dev/null 2>&1 || true
        exit 1
    fi
    command -v git >/dev/null 2>&1 || fail "git was not found (it ships with the Command Line Tools)."

    # --- Fetch source into a temp folder that is always removed ------------
    tmp="$(mktemp -d "${TMPDIR:-/tmp}/meetingalarm.XXXXXX")"
    trap 'rm -rf "$tmp"' EXIT
    local dir="$tmp/MeetingAlarm"

    info "Downloading source"
    git clone --quiet --depth 1 --branch "$ref" "$repo" "$dir"

    # --- Build & install ---------------------------------------------------
    info "Building (this takes about a minute)…"
    "$dir/build.sh" --install

    echo
    bold "✅ MeetingAlarm is installed and running. Look for the ⏰ icon in your menu bar."
    echo "   • Click Allow when macOS asks for Calendar access."
    echo "   • Use “Test alert” in the menu to try it, and Settings… to turn on Launch at login."
    echo "   • To update later, run the same install command again."

    info "Cleaning up downloaded source"
}

main "$@"
