# LangSwitch

2026 Fork by cutient. Original [LangSwitch](https://github.com/Nikeev/LangSwitch) by Anton Nikeev.

Tap **Fn/🌐** to cycle through keyboard input sources without the system switcher popup. LangSwitch runs in the menu bar and observes modifier changes without recording typed characters.

**[Download LangSwitch 1.5.2 for Apple Silicon](https://github.com/cutient/LangSwitch/releases/download/v1.5.2/LangSwitch-1.5.2-arm64.zip)** · [First launch](#first-launch-without-apple-notarization) · [Keyboard setup](#first-run-setup)

![langswitch-example](https://github.com/Nikeev/LangSwitch/assets/1555773/2850313a-f70d-4f76-b629-3d5798754f86)

## Download and install

**Apple Silicon (arm64) · macOS 14 Sonoma or later**

[Latest release](https://github.com/cutient/LangSwitch/releases/latest) · [All releases](https://github.com/cutient/LangSwitch/releases)

1. Save the ZIP above and its [SHA-256 checksum](https://github.com/cutient/LangSwitch/releases/download/v1.5.2/LangSwitch-1.5.2-arm64.zip.sha256) in the same folder. To verify the download, open Terminal in that folder and run the following command. If the check fails, discard the ZIP.

   ```bash
   shasum -a 256 -c LangSwitch-1.5.2-arm64.zip.sha256
   ```

2. Double-click the ZIP in Finder and drag **LangSwitch.app** into **Applications**.
3. Open **LangSwitch** from **Applications**. If the 🌐 icon appears in the menu bar, continue to [keyboard setup](#first-run-setup).

### First launch without Apple notarization

This build is ad-hoc signed and has not been notarized by Apple. If macOS says it cannot verify the developer or check the app for malicious software, proceed only if you trust the download and are confident it has not been altered.

1. Dismiss the warning, then open **System Settings → Privacy & Security**.
2. Scroll down to **Security** and click **Open Anyway** next to the message about LangSwitch.
3. Authenticate if prompted and confirm **Open**. macOS remembers this exception for the app.
4. Look for 🌐 in the menu bar and [configure the Fn key](#first-run-setup). LangSwitch has no Dock icon or main window.

If macOS reports that the app is damaged or will harm your Mac, stop and discard the download. See [Apple’s guide to safely opening apps](https://support.apple.com/en-us/102445).

---

## First-run setup

The app switches input sources when you tap **Fn/🌐**. To avoid a conflict with the built-in behavior, disable the default action:

**System Settings → Keyboard → "Press 🌐 key to"** → set it to **Do Nothing**.

Tap **Fn/🌐** for less than 200 ms to cycle through enabled input sources. Holding another modifier or changing a modifier during the tap cancels the switch. You can tap Fn while Caps Lock is on. macOS may reset Caps Lock when the layout changes. The app only monitors modifier changes, so a quick Fn shortcut with a non-modifier key may still switch languages.

> Add the languages you want to cycle through in **System Settings → Keyboard → Text Input → Input Sources**.

---

## Menu

Click the 🌐 icon in the menu bar:

| Item | Action |
|---|---|
| **About LangSwitch** | Shows the standard macOS About panel (name, version, copyright). |
| **Launch at Login** | Toggles registering the app as a login item (via `SMAppService`). A checkmark means enabled. If approval is required, select the item to open System Settings. |
| **Quit LangSwitch** | Quits the app (⌘Q). |

---

## Build from source

Install the full [Xcode](https://developer.apple.com/xcode/) app (16 or later) and open it once to finish setup. The project uses Swift 6. The standalone Command Line Tools installed by `xcode-select --install` are insufficient. If needed, select Xcode in **Xcode → Settings → Locations → Command Line Tools**. Run the following commands from the repository root.

### Build the arm64 release

On Apple Silicon, use a native terminal and run:

```bash
./scripts/release.sh
```

The script runs the tests and builds an arm64-only release. Starting with **1.5.2**, Xcode strips debug symbols before signing so the executable no longer includes local source and temporary build paths. Debug builds retain their symbols.

The script signs the app ad hoc with App Sandbox and Hardened Runtime. It unpacks the ZIP, verifies the signature, entitlements, architecture and MIT license, and checks the extracted files for local user and build paths. If a check fails, the script stops before copying the release files to `build/release/`.

No Apple development team is required. Follow the [installation instructions](#download-and-install) using the ZIP and SHA-256 file in `build/release/`.

### Develop and test

Open `LangSwitch.xcodeproj`, select the **LangSwitch** scheme and **My Mac**, and choose your team under **Signing & Capabilities**. Press **⌘R** to run or **⌘U** to test. To run just the tests from Terminal without a signing team:

```bash
xcodebuild -project LangSwitch.xcodeproj -scheme LangSwitch \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath build/tests \
  ARCHS=arm64 ONLY_ACTIVE_ARCH=YES CODE_SIGNING_ALLOWED=NO test
```

The tests cover Fn timing, modifier combinations, input source cycling, Carbon errors and login item states. They use synthetic events and simulated system calls. They do not change your keyboard layout or login settings.

For a manual check, tap Fn in another app and again with **About LangSwitch** active. Check that long presses and Fn+Shift leave the layout unchanged. With three sources, confirm the last wraps to the first. With one source, tapping Fn should have no effect.

---

## Project layout

```
LangSwitch/
├── LangSwitchApp.swift       # @main App shell + AppDelegate:
│                             #   hosts the menu, login item and About panel
├── LanguageSwitcher.swift    # Local and global modifier monitors, Carbon input sources
├── SwitchActions.swift       # Input source cycling and login item actions
├── FnTapDetector.swift       # Recognizes short, isolated Fn taps
├── LangSwitch.entitlements   # App Sandbox
└── Assets.xcassets           # App icon
```

**Technical notes**

- SwiftUI `App` shell (`Settings` scene) with a slim `AppDelegate` that owns an
  AppKit **`NSStatusItem` + `NSMenu`**. AppKit is used for the menu (rather than
  SwiftUI `MenuBarExtra`) because it handles clicks reliably across macOS versions.
- **App Sandbox** and **Hardened Runtime** are enabled; the app requests no network or file entitlements.
- Language switching uses the Carbon **Text Input Sources** API (`TISSelectInputSource`).
- `INFOPLIST_KEY_LSUIElement = YES` makes it an agent app (menu bar only, no Dock icon).

---

## Troubleshooting

- **The 🌐 icon isn't in the menu bar.** The menu bar may be full — try removing other items, or (on notch Macs) the icon can be hidden behind the notch.
- **Fn doesn't switch languages.** Make sure "Press 🌐 key to" is set to **Do Nothing**, and that you have **two or more** input sources enabled.
- **"Launch at Login" doesn't stick.** Login-item registration requires a properly signed build; an ad‑hoc/unsigned local build may not persist it.
- **The build fails on signing.** Choose your team in **Signing & Capabilities** or run `./scripts/release.sh` for an ad-hoc signed build.

## License

[MIT](LICENSE). The release includes the original license in `LangSwitch.app/Contents/Resources/LICENSE`.
