# LangSwitch

2026 Fork by cutient. Original [LangSwitch](https://github.com/Nikeev/LangSwitch) by Anton Nikeev.

LangSwitch is a super-simple macOS app that switches your keyboard languages (input sources) one by one by pressing the Fn/🌐 button. It aims to address the annoyance caused by the default macOS function, which includes a popup and a delay between source changes. The sole purpose of this app is to immediately change the language without any popups or delays.

> **P.S.** macOS Sonoma has improved language switching — the popup is gone and switching is faster. But it can still be glitchy from time to time, so this app can still be relevant. 🙂

![langswitch-example](https://github.com/Nikeev/LangSwitch/assets/1555773/2850313a-f70d-4f76-b629-3d5798754f86)

It lives in the menu bar (a 🌐 icon), has **no Dock icon**, and does **not** require Accessibility permission — it observes modifier changes without recording typed characters.

---

## Requirements

| | |
|---|---|
| **To run** | macOS **14.0 (Sonoma)** or later |
| **To build** | **Xcode 16** or later (the project uses the **Swift 6** language mode). Developed and tested with Xcode 26.6 / Swift 6.3. |

The command-line examples below use the Xcode toolchain (`xcodebuild`), which ships with Xcode. Run `xcode-select --install` if you only have the Command Line Tools and no full Xcode.

---

## Install (prebuilt)

1. Download the latest `LangSwitch.app` (or `.dmg`) from the [Releases](https://github.com/Nikeev/LangSwitch/releases) page.
2. Move it to `/Applications`.
3. Launch it, then complete the [first-run setup](#first-run-setup) below.

Because the app is not distributed through the App Store, the first launch may be blocked by Gatekeeper. If so, right‑click the app → **Open**, or allow it in **System Settings → Privacy & Security**.

---

## Build from source

Run the commands below from the root of this fork.

### Option A — build & run in Xcode (recommended)

1. Open `LangSwitch.xcodeproj`.
2. Select the **LangSwitch** scheme and **My Mac** as the run destination.
3. **Signing:** the project ships with a specific development team baked in. In
   **Signing & Capabilities**, either select **your own team** (automatic signing),
   or leave it and see Option B for an unsigned local build.
4. Press **⌘R** to build and run. The 🌐 icon appears in the menu bar (there is no Dock icon or app window — this is expected).

### Option B — build from the command line

Debug build with your own signing identity:

```bash
xcodebuild -project LangSwitch.xcodeproj -scheme LangSwitch -configuration Debug build
```

Release build **without code signing** (useful if you don't have the project's signing team). The linker still applies an ad‑hoc signature, so the app runs locally:

```bash
xcodebuild -project LangSwitch.xcodeproj -scheme LangSwitch -configuration Release \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO build
```

The built app is then at:

```
build/Build/Products/Release/LangSwitch.app
```

Launch it with:

```bash
open build/Build/Products/Release/LangSwitch.app
```

> **Note:** an ad‑hoc–signed build only runs on the machine that built it. To distribute the app to other Macs you need to sign it with a **Developer ID** certificate and **notarize** it with Apple.

### Running the tests

Press **⌘U** in Xcode with the **LangSwitch** scheme selected, or run:

```bash
xcodebuild -project LangSwitch.xcodeproj -scheme LangSwitch -destination 'platform=macOS' \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO test
```

The tests feed synthetic modifier events to the tap detector without launching the app or changing your input source.

### Verifying the build (optional)

The project builds cleanly under the Swift 6 language mode with strict concurrency. To confirm there are no warnings:

```bash
xcodebuild -project LangSwitch.xcodeproj -scheme LangSwitch -configuration Debug \
  clean build CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "warning:|error:|BUILD"
```

---

## First-run setup

The app switches input sources when you tap **Fn/🌐**. To avoid a conflict with the built-in behavior, disable the default action:

**System Settings → Keyboard → "Press 🌐 key to"** → set it to **Do Nothing**.

Tap **Fn/🌐** for less than 200 ms to cycle through enabled input sources. Holding another modifier or changing a modifier during the tap cancels the switch. Caps Lock can stay on. The app only monitors modifier changes, so a quick Fn shortcut with a non-modifier key may still switch languages.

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

## Project layout

```
LangSwitch/
├── LangSwitchApp.swift       # @main App shell + AppDelegate:
│                             #   hosts the menu, login item and About panel
├── LanguageSwitcher.swift    # Global modifier monitor and input-source cycling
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
- **The build fails on signing.** Select your own team in **Signing & Capabilities**, or build with `CODE_SIGNING_ALLOWED=NO` (Option B).
