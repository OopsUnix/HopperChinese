# HopperChinese

[中文](README-CN.md)

A Simplified Chinese localization plugin for Hopper Disassembler. It runs as an official Hopper Tool Plugin, translating menus, panels, inspectors, alerts, and status texts into Chinese — without modifying the application bundle.

## Features

- Translates menus, window titles, toolbar labels, text fields, alerts, table headers, and status texts.
- 458 translation entries in an external JSON file (`Plugin/Resources/HopperZhHans.json`), easy to update without recompiling.
- Periodic view-tree walk covers views created after launch (inspectors, sheets, dynamic panels).

Supports Hopper 6.x (SDK ABI 6) on macOS arm64. Other versions/architectures require rebuilding with the matching SDK ABI and architecture.

## Install

Build the plugin, then copy the bundle into Hopper's Tool Plugins directory:

```sh
./Scripts/build_plugin.sh
cp -R Build/HopperChinese.hopperTool \
  "$HOME/Library/Application Support/Hopper/PlugIns/v4/Tools/"
```

Restart Hopper. The plugin is loaded automatically at launch.

## Build Manually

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
