#!/bin/bash
# 安装到当前用户目录，保留上一版，避免覆盖同名的其他应用。
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
src=${1:?请提供应用包路径}
bash "$(dirname "$0")/verify.sh" "$src"
dir="$HOME/Applications"
dest="$dir/WebM 转 MP4.app"
mkdir -p "$dir"
if pgrep -x WebMConverter >/dev/null; then
    echo "请等待转码完成并退出 WebM 转 MP4 后再安装。" >&2
    exit 1
fi
stage=$(mktemp -d "$dir/.webm-install.XXXXXXXX")
trap 'rmdir "$stage" 2>/dev/null || true' EXIT
ditto "$src" "$stage/new.app"
codesign --verify --strict --deep "$stage/new.app"
if [[ -e "$dest" || -L "$dest" ]]; then
    if [[ -L "$dest" || "$(plutil -extract CFBundleIdentifier raw "$dest/Contents/Info.plist")" != com.lmy.WebMToMP4 ]]; then
        echo "同名应用不属于本项目，已停止。" >&2
        exit 1
    fi
    backups="$HOME/Library/Application Support/WebM2MP4/Backups"
    mkdir -p "$backups"
    backup=$(mktemp -d "$backups/$(date +%Y%m%d-%H%M%S).XXXXXXXX")/WebM.previous
    mv "$dest" "$backup"
    echo "上一个版本已备份到 $backup"
fi
if ! mv "$stage/new.app" "$dest"; then
    if [[ -n "${backup:-}" ]]; then mv "$backup" "$dest"; fi
    exit 1
fi
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$dest" || \
    echo "自动注册失败，请手动打开一次应用。"
pluginkit -a "$dest/Contents/PlugIns/WebMFinder.appex" || echo "请在系统设置中检查访达扩展。"
echo "安装完成  $dest"
