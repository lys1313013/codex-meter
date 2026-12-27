<p align="center"><img src="docs/images/app-icon.png" width="96" alt="Codex Meter icon"></p>

# Codex Meter

A native macOS menu bar app that shows your remaining Codex quota, with an optional floating desktop ring.

Built with Swift, SwiftUI and AppKit. No third-party runtime dependencies, WebView or backend. An independent community project, not affiliated with OpenAI. The application UI is currently in Chinese.

[简体中文](README.md) · [Releases](https://github.com/lys1313013/codex-meter/releases) · [MIT License](LICENSE)

| Desktop ring | Quota details | Menu bar |
| :---: | :---: | :---: |
| <img src="docs/images/desktop-ring.png" width="96" alt="74 percent remaining"> | <img src="docs/images/details.png" width="320" alt="Five-hour and weekly quotas"> | <img src="docs/images/menu-bar.png" width="84" alt="Menu bar ring and 74%"> |

Previews use synthetic data. The ring and detail content are rendered from application views; the detail preview uses an opaque background. The menu bar image uses the same progress ring, number format and font size as the native status button. Live system materials vary by macOS version and appearance.

## Features

- A persistent menu bar indicator and an optional draggable desktop ring that can stay on top.
- Adjustable 40–120pt ring, four palettes, persisted preferences and position.
- Remaining quota, low-quota colors and reset countdowns; the indicator uses the window with the lowest remaining percentage in the selected group.
- Refreshes approximately two minutes after each refresh cycle completes, on wake and on demand. Transient failures retry twice after 3 and 10 seconds.
- Optional launch at login, managed by macOS (requires the packaged app).
- Multiple quota groups and actual window durations, without assuming both weekly and five-hour limits exist.
- Failed requests retain the previous result and report the failure in details. Readings become stale after five minutes; an initial failure also shows a warning. Unknown values never appear as a full quota.

## Requirements and compatibility

- Deployment target: macOS 13+. Older macOS versions still need device validation.
- Initial prebuilt package: Apple Silicon (`arm64`). Intel builds are experimental and have not been tested on an Intel Mac.
- Build tools: Swift 6 and macOS SDK 26+ (Xcode 26+ or matching Command Line Tools).
- Locally checked: macOS 27.2, Apple Silicon, Swift 6.4 and macOS SDK 27.
- CI is configured for `macos-15` with Xcode 26.2 and an `arm64` build. Check the actual Actions results for its status.
- A local Codex installation signed in with a ChatGPT account. API key authentication does not provide this subscription quota.

## Install

### Download and install

The ZIP package is free to install and use; you do not need a paid Apple Developer membership. The current prebuilt package is for Apple Silicon (`arm64`). It is ad-hoc signed and has not been notarized by Apple, so macOS may require manual approval on first launch.

1. Download `Codex-Meter-<version>-macos-arm64-adhoc.zip` and its matching `.sha256` file from this repository's [Releases](https://github.com/lys1313013/codex-meter/releases). The `Source code` archives contain source files, not the installable app.
2. Keep both files in the same directory. In Terminal, change to that directory and verify the checksum. For version `0.1.0`, run the following command and check for `OK`:

   ```bash
   shasum -a 256 -c Codex-Meter-0.1.0-macos-arm64-adhoc.zip.sha256
   ```

3. Double-click the ZIP to extract it, then drag `Codex Meter.app` into Applications.
4. Open the app from Applications. If macOS says Apple cannot verify the app, follow the steps below.

### If macOS blocks the first launch

Use these steps only for a package you have confirmed came from this repository's Releases and whose checksum passed:

1. Click **Done** in the warning that the app was not opened or could not be verified, or dismiss the warning if the button has a different label.
2. Open **System Settings → Privacy & Security**, scroll to **Security**, and find the message about Codex Meter being blocked.
3. Click **Open Anyway**, confirm **Open** when prompted, and authenticate with your password or Touch ID if requested.
4. macOS saves an exception for this app, so subsequent launches can normally open directly.

If **Open Anyway** is not shown, try opening the app from Applications again, then return to Privacy & Security. Button labels may vary slightly by macOS version. See [Apple's instructions](https://support.apple.com/en-us/102445).

### Build from source

```bash
git clone https://github.com/lys1313013/codex-meter.git
cd codex-meter
./scripts/install-app.sh
```

The installer builds and verifies the app, stops any running packaged copy, replaces `/Applications/Codex Meter.app`, and opens the updated app while preserving preferences. Run the same command for subsequent updates. If Applications is not writable, it reports how to install manually. For build-only or release packaging, use `./scripts/build-app.sh` or `./scripts/package-release.sh`; the generated app is stored in `dist/build.noindex/` to keep development bundles out of application searches.

## Use and troubleshoot

Toggle **桌面浮窗** (desktop widget) in the right-click menu or settings to show or hide the desktop ring. Hover over the ring to see the quota window and reset time. Drag the ring to move it, double-click for details and right-click for settings.

The menu bar indicator stays available while the app runs. `74%` means 74% remaining. Left-click to open quota details below the menu bar and right-click for settings and actions. `--` indicates unknown or stale data, with a warning ring for stale readings. The settings menu supports a custom Codex executable; Finder-launched apps may have a different PATH from your terminal.

Opening another copy returns to the running app instead of creating another floating window or quota refresh loop.

Enable **开机自启动** (launch at login) directly in the right-click menu or in **设置… → 启动**. The app automatically registers itself as a login item; once enabled, it opens on subsequent Mac logins without manually adding it in System Settings. Turning it off unregisters it, including a registration awaiting approval. Only if macOS requires approval do you need to use **打开系统登录项设置…** to authorize it. Run the packaged `.app`, preferably from Applications; the switch is unavailable under `swift run`.

If the wrong account or no quota appears, check which Codex installation the app selected and whether it is signed in with ChatGPT. App-bundled executables take priority over PATH. Only windows returned by Codex are displayed. After a reset time passes, the app waits for fresh server data instead of assuming 100%.

For uninstalling, disable launch at login, quit the app and delete it from Applications. Optionally remove the packaged app's preferences:

```bash
defaults delete io.github.lys1313013.codex-meter
```

## Privacy and development

Each refresh starts a short-lived `codex app-server`, initializes the connection and calls `account/rateLimits/read`. It does not create conversations, generate model responses, or read/copy `auth.json`. Codex handles authentication and network access. The app has no analytics, telemetry or quota-history storage; settings are stored in UserDefaults and launch at login is managed by macOS. Local macOS logs record only request stage, fixed outcome categories and elapsed time (subsystem `io.github.lys1313013.codex-meter`, category `refresh`), never accounts, credentials, paths or raw responses.

```bash
./scripts/verify.sh
swift run MeterChecks
swift run CodexMeter --check
swift run CodexMeter --render-previews docs/images
```

Automated checks use synthetic fixtures and do not require an account. `--check` is an optional live integration check; it prints quota information, not credentials or raw server responses. Preview generation uses isolated preferences and never starts Codex.

Quit the running app before debugging the UI with `swift run CodexMeter`; otherwise, single-instance protection returns to the running version. `--check` and preview rendering bypass this protection.

See [Contributing](CONTRIBUTING.md), [Release guide](docs/RELEASING.md) and [Changelog](CHANGELOG.md) (Chinese).

Source code, original icon and example previews are available under the [MIT License](LICENSE), © 2026 lys1313013.
