<img src="docs/icon.png" width="64" alt="">

# Vitals

**English** | [简体中文](README.zh-CN.md)

CPU usage and memory pressure in your Mac's menu bar. Click for history, per-core load, memory breakdown and top apps.

<img src="docs/classic.png" width="300" alt="Classic look: chrome dials on dark linen"> <img src="docs/modern.png" width="300" alt="Modern look: clean charts and numbers">

*Classic and Modern looks, shown with sample data.*

## Install

Requires macOS 26 or later and Xcode 26 or later.

```sh
git clone https://github.com/zjwbupt/Vitals.git
cd Vitals
./build.sh --install
```

This builds Vitals, copies it to Applications and opens it.

## Use

- **Click the menu bar item** to open the panel.
- **Click the gear** to change the look, the menu bar style, the refresh rate, or to open Vitals at login.
- **Click the power button** to quit.

App CPU percentages are a share of the whole Mac, so they read lower than in Activity Monitor.
