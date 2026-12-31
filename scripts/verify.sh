#!/bin/bash
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
app=${1:?请提供应用包路径}
main="$app/Contents"
finder="$main/PlugIns/WebMFinder.appex/Contents"
codesign --verify --strict --deep --verbose=1 "$app"
plutil -lint -s "$main/Info.plist" "$finder/Info.plist" "$main"/Resources/*.lproj/*.strings "$finder"/Resources/*.lproj/*.strings
[[ "$(plutil -extract CFBundleIdentifier raw "$main/Info.plist")" == com.lmy.WebMToMP4 ]]
[[ "$(plutil -extract CFBundleIdentifier raw "$finder/Info.plist")" == com.lmy.WebMToMP4.Finder ]]
for key in CFBundleVersion CFBundleShortVersionString LSMinimumSystemVersion; do
    [[ "$(plutil -extract "$key" raw "$main/Info.plist")" == "$(plutil -extract "$key" raw "$finder/Info.plist")" ]]
done
for icon in MenuIcon CopyPath NewText; do
    [[ -s "$finder/Resources/$icon.png" ]]
done
[[ -s "$main/Resources/AppIcon.icns" && -s "$main/Resources/Licenses/THIRD_PARTY.md" ]]
for tool in "$main/Helpers/ffmpeg" "$main/Helpers/ffprobe"; do
    [[ -x "$tool" && ! -L "$tool" ]]
    # Xcode 16 的 lipo 会把 -verify_arch 后的所有参数都解析成架构名。
    lipo "$tool" -verify_arch "$(uname -m)"
    # 内置工具仅可链接 macOS 系统库。
    otool -L "$tool" | awk 'NR>1 && $1 !~ /^\/(usr\/lib|System\/Library)\// { print "外部依赖", $1; failed=1 } END {exit failed}'
    "$tool" -version | grep -F -- '--disable-network' >/dev/null
done
"$main/Helpers/ffmpeg" -hide_banner -encoders | grep -w libx264 >/dev/null
"$main/Helpers/ffmpeg" -hide_banner -decoders | grep -w libdav1d >/dev/null
echo "✓ 已验证签名、资源、版本、架构与转码工具的动态库依赖"
