#!/bin/bash
# Build HopperChinese.hopperTool — a Simplified Chinese localization plugin for Hopper Disassembler
# Requires: Xcode Command Line Tools
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${ROOT}/Build/HopperChinese.hopperTool"
SDK="${ROOT}/HopperSDK"

rm -rf "${ROOT}/Build"
mkdir -p "${OUT}/Contents/MacOS" "${OUT}/Contents/Resources"
cp "${ROOT}/Plugin/Info.plist" "${OUT}/Contents/Info.plist"
cp "${ROOT}/Plugin/Resources/HopperZhHans.json" "${OUT}/Contents/Resources/"

clang++ -shared -fPIC -arch arm64 -fobjc-arc -mmacosx-version-min=11.0 \
    -I"${SDK}" \
    "${ROOT}/Plugin/HopperChinese.mm" -o "${OUT}/Contents/MacOS/HopperChinese" \
    -framework Foundation

codesign --force --sign - "${OUT}"
codesign --verify --strict "${OUT}"
echo "Built: ${OUT}"
