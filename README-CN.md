# HopperChinese

[English](README.md)

Hopper Disassembler 简体中文插件。以官方 Hopper Tool Plugin 形式运行，将菜单、面板、检查器、弹窗和状态文本翻译成中文，**不修改应用包本身**。

## 功能

- 翻译菜单、窗口标题、工具栏标签、文本输入框、弹窗、表格表头与状态栏文本。
- 458 条译文存储于外部 JSON 文件（`Plugin/Resources/HopperZhHans.json`），无需重新编译即可更新词条。
- 定时遍历视图树，可覆盖启动后创建的视图（检查器、浮层面板、动态面板等）。

支持 macOS arm64 上的 Hopper 6.x（SDK ABI 6）。其他版本或架构需使用对应的 SDK ABI 与架构重新编译。

## 安装

编译插件后，将 bundle 复制到 Hopper 的 Tool Plugins 目录：

```sh
./Scripts/build_plugin.sh
cp -R Build/HopperChinese.hopperTool \
  "$HOME/Library/Application Support/Hopper/PlugIns/v4/Tools/"
```

重启 Hopper，插件会在启动时自动加载。

## 手动构建

需要 Xcode Command Line Tools（clang++）。

```sh
./Scripts/build_plugin.sh
```

产物：`Build/HopperChinese.hopperTool`（ad-hoc 签名）。

如需支持 macOS 12 或 Intel 架构，编辑 `Scripts/build_plugin.sh`，按需修改 `-arch arm64` / `-mmacosx-version-min=11.0`。

## 自定义译文

编辑 `Plugin/Resources/HopperZhHans.json`（key 为英文原文，value 为中文译文），重新构建，或直接把更新后的 JSON 复制到已安装插件中：

```sh
cp Plugin/Resources/HopperZhHans.json \
  "$HOME/Library/Application Support/Hopper/PlugIns/v4/Tools/HopperChinese.hopperTool/Contents/Resources/"
```

重启 Hopper 生效。

## 验证

重启 Hopper 后，可通过日志确认插件状态：

```sh
log show --last 1m --info --debug \
  --predicate 'process == "Hopper Disassembler"' | grep HopperChinese
```

预期输出：
```
[HopperChinese] loaded 458 translations
[HopperChinese] timers and observers installed
```

## 致谢

- Hopper SDK 头文件（`HopperSDK/`）来自 [LiYanan2004/HopperMCP](https://github.com/LiYanan2004/HopperMCP)。
