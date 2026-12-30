<img src="docs/icon.png" width="64" alt="">

# Vitals

**English** | [简体中文](README.zh-CN.md)

CPU usage, memory pressure and network speed in your Mac's menu bar. Click for history, per-core load, memory breakdown and top apps.

<img src="docs/menubar.png" width="610" alt="Vitals in the menu bar in three styles: Numbers, Gauges and Graph">

*Three menu bar styles.*

<img src="docs/classic.png" width="300" alt="Classic look: chrome dials on dark linen"> <img src="docs/modern.png" width="300" alt="Modern look: clean charts and numbers">

*Two panel looks: Classic and Modern. All images use sample data.*

## Install

Requires macOS 26 or later, on Apple silicon or Intel.

1. **[Download Vitals.dmg](https://github.com/zjwbupt/Vitals/releases/latest/download/Vitals.dmg)**, open it, and drag Vitals to Applications.
2. Open Vitals. macOS blocks it the first time because it isn't notarized by Apple. Click **Done**.
3. Go to **System Settings → Privacy & Security**, scroll down, and click **Open Anyway**. You only do this once.

## Use

- **Click the menu bar item** to open the panel.
- **Click the gear** to change the look, the menu bar style, the refresh rate, or to open Vitals at login.
- **Click the power button** to quit.

App CPU percentages are a share of the whole Mac, so they read lower than in Activity Monitor.

## Build from source

With Xcode 26 or later, this builds Vitals, copies it to Applications and opens it:

```sh
git clone https://github.com/zjwbupt/Vitals.git
cd Vitals
./build.sh --install
```
