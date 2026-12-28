# RightBack

An Android-style **right- and left-edge back gesture** tweak for **Dopamine rootless (iOS 15 / 16)**, with customizable edge ranges, diagonal swipe tolerance, an animated pill indicator, haptic feedback, and optional close-app when there is nothing left to go back to.

> **Sileo Repo:** `https://light-gadu.github.io/` (Package ID: `com.light.rightback`, Author: `Light Gadu`)

## Disclaimer

> **Use at your own risk.** This project was **vibe coded** (built iteratively with AI assistance) as a personal jailbreak tweak. It injects into apps via UIKit hooks, is provided **"as is"** without any warranty, and may behave differently across iOS versions, apps, or other gesture tweaks. Always know how to boot without tweak injection in Dopamine before installing.

## Features

- **Edge-gated back gesture** in UIKit & SwiftUI apps (right edge and optional left edge) for comfortable one-handed use.
- **Smart back priority chain**:
  1. `WKWebView` history back (`goBack`)
  2. Deepest `UINavigationController` pop (also covers SwiftUI `NavigationStack` / `NavigationView`)
  3. Modal / sheet dismiss (also covers SwiftUI `.sheet` / `.fullScreenCover`)
  4. **Close app to Home Screen** when at the root screen (optional)
- **Responsive diagonal swipe detection**: Configurable `Strict` / `Normal` / `Relaxed` diagonal tolerance and edge width (`14–56 pt`).
- **Per-side vertical active ranges**: Set custom `0–100%` height ranges separately for left and right edges (supports full-screen height), with a live **Preview Active Zones** button.
- **Extra options**: Long-swipe-to-close-app, left-edge full back, disable in landscape, pill indicator styles, haptic feedback, trigger distance slider, and **Excluded Apps** list.
- **Zero `Cephei` / `AppList` dependencies** — changes apply live from **Settings → RightBack**.

## Requirements

- Dopamine (or compatible rootless jailbreak) on **iOS 15 or 16** (`arm64` / `arm64e`)
- `mobilesubstrate` / ElleKit
- `preferenceloader`

## Build

Requires [Theos](https://theos.dev/) configured on macOS (or Linux with an iOS SDK).

```bash
export THEOS="$HOME/theos"
export PATH="$THEOS/bin:$PATH"

git clone https://github.com/light-gadu/RightBack.git
cd RightBack
make package
```

## Install

- **Recommended (Sileo):** Add `https://light-gadu.github.io/` to Sileo and install **RightBack**.
- **Manual:** Install the built `.deb` via Filza or `dpkg -i`, then respring. Configure everything under **Settings → RightBack**.

## License

Licensed under the [MIT License](LICENSE). Copyright (c) 2026 Light Gadu.
