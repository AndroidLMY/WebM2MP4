#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export COPYFILE_DISABLE=1
export CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache"
arch=$(uname -m)
name="WebM 转 MP4.app"
dest="$PWD/dist/$name"
engine="$PWD/.build/engine"
mkdir -p .build/module-cache dist
tmp=$(mktemp -d "$PWD/.build/package.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
app="$tmp/$name"
main="$app/Contents"
ext="$main/PlugIns/WebMFinder.appex"
finder="$ext/Contents"
mkdir -p "$main"/{MacOS,Resources,Helpers} "$finder"/{MacOS,Resources}
cp Config/App-Info.plist "$main/Info.plist"
cp Config/Finder-Info.plist "$finder/Info.plist"
cp -R Resources/App/{AppIcon.icns,*.lproj} "$main/Resources/"
cp -R Resources/Finder/{MenuIcon.png,CopyPath.png,NewText.png,*.lproj} "$finder/Resources/"
cp -R "$engine/Licenses" "$main/Resources/"
cp LICENSE THIRD_PARTY.md Config/Dependencies.lock "$main/Resources/Licenses/"
install -m 755 "$engine/bin/ffmpeg" "$engine/bin/ffprobe" "$main/Helpers/"

xcrun --sdk macosx swiftc -swift-version 5 -target "$arch-apple-macosx13.0" \
    -module-cache-path "$CLANG_MODULE_CACHE_PATH" -O -module-name WebMConverter \
    Sources/App/*.swift -o "$main/MacOS/WebMConverter"
xcrun --sdk macosx clang -arch "$arch" -mmacosx-version-min=13.0 -O2 -fobjc-arc \
    -fapplication-extension -framework AppKit -framework Foundation -framework FinderSync \
    -Wl,-e,_NSExtensionMain Sources/Finder/WebMFinder.m -o "$finder/MacOS/WebMFinder"

# 按从内到外的顺序分别签名。正式发布可通过环境变量提供开发者证书。
identity=${SIGN_IDENTITY:--}
options=(--force --sign "$identity")
if [[ "$identity" == "-" ]]; then
    options+=(--timestamp=none)
else
    options+=(--options runtime --timestamp)
fi
for tool in ffmpeg ffprobe; do codesign "${options[@]}" "$main/Helpers/$tool"; done
codesign "${options[@]}" --entitlements Config/WebMFinder.entitlements "$ext"
codesign "${options[@]}" "$app"
bash scripts/verify.sh "$app"

# 只替换已有的本项目构建产物，审核通过前不碰旧产物。
if [[ -e "$dest" || -L "$dest" ]]; then
    [[ ! -L "$dest" && "$(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist")" == com.lmy.WebMToMP4 ]] || exit 1
    mv "$dest" "$tmp/previous"
fi
if ! mv "$app" "$dest"; then
    if [[ -d "$tmp/previous" ]]; then mv "$tmp/previous" "$dest"; fi
    exit 1
fi
echo "构建完成  $dest"
