# HopperChinese

[中文](README-CN.md)

A Simplified Chinese localization plugin for Hopper Disassembler. It runs as an official Hopper Tool Plugin, translating menus, panels, inspectors, alerts, and status texts into Chinese — without modifying the application bundle.

## Features

- Translates menus, window titles, toolbar labels, text fields, alerts, table headers, and status texts.
- 458 translation entries in an external JSON file (`Plugin/Resources/HopperZhHans.json`), easy to update without recompiling.
- Periodic view-tree walk covers views created after launch (inspectors, sheets, dynamic panels).

Supports Hopper 6.x (SDK ABI 6) on macOS arm64. Other versions/architectures require rebuilding with the matching SDK ABI and architecture.

## Install

1. Download `HopperChinese.hopperTool.zip` from the [latest release](https://github.com/OopsUnix/HopperChinese/releases/latest) and double-click the ZIP to extract `HopperChinese.hopperTool`.
2. Quit Hopper if it is open.
3. In Finder, press **Command–Shift–G**, enter `~/Library/Application Support/Hopper/PlugIns/v4/`, and press **Return**. Open the `Tools` folder, or create it if it is missing. If Finder cannot open the `v4` folder, go to `~/Library/Application Support/Hopper/` and create the missing folders in order (`PlugIns`, `v4`, then `Tools`).
4. Copy the extracted `HopperChinese.hopperTool` into `Tools`, then open Hopper. The plugin loads automatically at launch.

## Build from Source (Developers)

Requires Xcode Command Line Tools (clang++).

```sh
./Scripts/build_plugin.sh
```

Output: `Build/HopperChinese.hopperTool` (ad-hoc signed).

For macOS 12 or Intel, edit `Scripts/build_plugin.sh` and change `-arch arm64` / `-mmacosx-version-min=11.0` as needed.

## Customize translations

Edit `Plugin/Resources/HopperZhHans.json` (key: original English text, value: Chinese translation), then rebuild or copy the updated JSON into the installed bundle:

```sh
cp Plugin/Resources/HopperZhHans.json \
  "$HOME/Library/Application Support/Hopper/PlugIns/v4/Tools/HopperChinese.hopperTool/Contents/Resources/"
```

Restart Hopper to apply.

## Verify

After restarting Hopper, check the log:

```sh
log show --last 1m --info --debug \
  --predicate 'process == "Hopper Disassembler"' | grep HopperChinese
```

Expected lines:
```
[HopperChinese] loaded 458 translations
[HopperChinese] timers and observers installed
```

## Credits

- Hopper SDK headers (`HopperSDK/`) from [LiYanan2004/HopperMCP](https://github.com/LiYanan2004/HopperMCP).
