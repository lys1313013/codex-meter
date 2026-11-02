#!/bin/bash
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_DIR"
./scripts/build-app.sh

SOURCE_APP="$PROJECT_DIR/dist/build.noindex/Codex Meter.app"
TARGET_APP="/Applications/Codex Meter.app"
BUNDLE_ID="io.github.lys1313013.codex-meter"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [[ ! -w /Applications ]]; then
    printf 'Applications is not writable. Move %s into Applications manually.\n' "$SOURCE_APP" >&2
    exit 1
fi
if [[ -L "$TARGET_APP" ]]; then
    printf 'Refusing to replace a symbolic link: %s\n' "$TARGET_APP" >&2
    exit 1
fi
if [[ -e "$TARGET_APP" ]]; then
    EXISTING_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$TARGET_APP/Contents/Info.plist")"
    if [[ "$EXISTING_ID" != "$BUNDLE_ID" ]]; then
        printf 'Refusing to replace a different application: %s\n' "$TARGET_APP" >&2
        exit 1
    fi
fi

# Stage and verify the complete bundle before stopping or replacing the current app.
STAGING_DIR="$(mktemp -d /Applications/.codex-meter-update.XXXXXX)"
UPDATE_COMMITTED=false
cleanup() {
    result=$?
    if [[ "$UPDATE_COMMITTED" == false && -d "$STAGING_DIR/previous.app" ]]; then
        rm -rf "$TARGET_APP"
        mv "$STAGING_DIR/previous.app" "$TARGET_APP"
        open "$TARGET_APP" || true
    fi
    rm -rf "$STAGING_DIR"
    return "$result"
}
trap cleanup EXIT
ditto "$SOURCE_APP" "$STAGING_DIR/Codex Meter.app"
codesign --verify --deep --strict "$STAGING_DIR/Codex Meter.app"

APP_PIDS=()
while IFS= read -r pid; do
    executable="$(ps -p "$pid" -o comm= || true)"
    case "$executable" in
        */Codex\ Meter.app/Contents/MacOS/CodexMeter) APP_PIDS+=("$pid") ;;
    esac
done < <(pgrep -x CodexMeter || true)
if (( ${#APP_PIDS[@]} > 0 )); then
    kill -TERM "${APP_PIDS[@]}"
    for attempt in {1..50}; do
        still_running=false
        for pid in "${APP_PIDS[@]}"; do
            if kill -0 "$pid" 2>/dev/null; then still_running=true; fi
        done
        if [[ "$still_running" == false ]]; then break; fi
        sleep 0.1
    done
    if [[ "$still_running" == true ]]; then
        printf 'Codex Meter is still running; the installed app was not replaced.\n' >&2
        exit 1
    fi
fi

if [[ -d "$TARGET_APP" ]]; then mv "$TARGET_APP" "$STAGING_DIR/previous.app"; fi
if ! mv "$STAGING_DIR/Codex Meter.app" "$TARGET_APP"; then
    exit 1
fi
"$LSREGISTER" -f "$TARGET_APP"
open "$TARGET_APP"
UPDATE_COMMITTED=true

# Retire the old generated location. Keep development bundles out of the app list.
LEGACY_APP="$PROJECT_DIR/dist/Codex Meter.app"
if [[ -d "$LEGACY_APP" && ! -L "$LEGACY_APP" ]]; then
    LEGACY_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$LEGACY_APP/Contents/Info.plist")"
    if [[ "$LEGACY_ID" == "$BUNDLE_ID" ]]; then
        "$LSREGISTER" -u "$LEGACY_APP"
        rm -rf "$LEGACY_APP"
    fi
fi
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$TARGET_APP/Contents/Info.plist")"
printf 'Installed and opened Codex Meter %s: %s\n' "$VERSION" "$TARGET_APP"
