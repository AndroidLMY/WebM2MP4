#!/bin/bash
# 从已打包应用提取工具，在临时应用中测试实际转码逻辑。不启动图形界面。
set -euo pipefail
if [[ $# != 1 || ! -d "$1/Contents/Helpers" ]]; then
    echo "用法：bash Tests/run.sh 'dist/WebM 转 MP4.app'" >&2
    exit 2
fi
helpers="$(cd "$1/Contents/Helpers" && pwd -P)"
for tool in ffmpeg ffprobe; do
    [[ -x "$helpers/$tool" ]] || { echo "应用缺少可执行文件 $tool" >&2; exit 1; }
done

cd "$(dirname "$0")/.."
temp="$(mktemp -d "${TMPDIR:-/tmp}/WebMTests.XXXXXXXX")"
trap 'rm -rf "$temp"' EXIT
contents="$temp/转码 测试.app/Contents"
mkdir -p "$contents/MacOS" "$temp/输入 文件"
ln -s "$helpers" "$contents/Helpers"
cp Tests/Fixtures/*.webm "$temp/输入 文件/"
cat > "$contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
    <key>CFBundleExecutable</key><string>Tests</string>
    <key>CFBundleIdentifier</key><string>org.example.WebMConverterTests</string>
    <key>CFBundlePackageType</key><string>APPL</string>
</dict></plist>
PLIST

xcrun --sdk macosx clang -mmacosx-version-min=13.0 -fobjc-arc -fapplication-extension \
    -framework AppKit -framework Foundation -framework FinderSync Tests/Finder.m -o "$temp/FinderTests"
"$temp/FinderTests"

xcrun --sdk macosx swiftc -swift-version 5 -module-cache-path "$PWD/.build/module-cache" -target "$(uname -m)-apple-macosx13.0" \
    Sources/App/Converter.swift Sources/App/FinderJob.swift Tests/main.swift -o "$contents/MacOS/Tests"
PATH=/usr/bin:/bin "$contents/MacOS/Tests" "$temp/输入 文件"
mv "$contents/Helpers" "$temp/隐藏的工具链接"
"$contents/MacOS/Tests" "$temp/输入 文件" --missing-helpers
