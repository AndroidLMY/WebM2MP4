#!/bin/bash
# 按当前应用位置生成访达快速操作。不会启动应用、重启访达或更改扩展设置。
set -euo pipefail
umask 077

usage() {
    cat <<'HELP'
用法：scripts/install-quick-action.sh [--output-dir 输出目录] [应用绝对路径]
默认应用为 ~/Applications/WebM 转 MP4.app，默认安装到 ~/Library/Services。
指定 --output-dir 后只在该绝对路径生成工作流，方便离线检查。
HELP
}

fail() {
    printf '%s\n' "$1" >&2
    exit 1
}

bundle_id() {
    /usr/bin/plutil -extract CFBundleIdentifier raw -o - "$1/Contents/Info.plist" 2>/dev/null
}

template="$(cd "$(dirname "$0")/../QuickAction" && pwd -P)"
out="$HOME/Library/Services"
if [[ ${1:-} == -h || ${1:-} == --help ]]; then
    usage
    exit 0
fi
if [[ ${1:-} == --output-dir ]]; then
    [[ ${2:-} == /* ]] || fail '请为 --output-dir 指定绝对路径。'
    out=$2
    shift 2
fi
[[ $# -le 1 ]] || { usage >&2; exit 2; }
app=${1-"$HOME/Applications/WebM 转 MP4.app"}
app=${app%/}
[[ $app == /*.app ]] || fail '请指定以 .app 结尾的应用绝对路径。'
[[ -d $app && -x $app/Contents/MacOS/WebMConverter && $(bundle_id "$app") == com.lmy.WebMToMP4 ]] ||
    fail "找不到有效的 WebM 转 MP4 应用：$app"

name='转成 MP4.workflow'
dest="$out/$name"
contents="$dest/Contents"
workflow_id='com.lmy.WebMToMP4.ConvertSelection'
[[ ! -L ${out%/} ]] || fail "输出目录是符号链接，请指定真实目录：$out"
/bin/mkdir -p "$out"
if [[ -e $dest || -L $dest ]]; then
    # 仅允许更新本项目的工作流，拒绝同名文件、其他工作流和符号链接。
    [[ -d $dest && ! -L $dest && -d $contents && ! -L $contents &&
       -f $contents/Info.plist && ! -L $contents/Info.plist &&
       -f $contents/document.wflow && ! -L $contents/document.wflow &&
       $(bundle_id "$dest") == "$workflow_id" ]] ||
        fail "已存在无法确认归属的同名项目，未修改：$dest"
    update=1
else
    update=0
fi

# 使用同一文件系统上的临时目录，先验证完整工作流，再发布到目标位置。
stage=$(/usr/bin/mktemp -d "$out/.webm-action.XXXXXXXX")
trap '/bin/rm -f "$stage/Contents/Info.plist" "$stage/Contents/document.wflow"; /bin/rmdir "$stage/Contents" "$stage" 2>/dev/null || true' EXIT
/bin/mkdir "$stage/Contents"
/bin/cp "$template/Info.plist" "$stage/Contents/Info.plist"
key=actions.0.action.ActionParameters.appPath
doc="$stage/Contents/document.wflow"
/usr/bin/plutil -replace "$key" -string "$app" -o "$doc" "$template/document.wflow.in"
/usr/bin/plutil -lint -s "$stage/Contents/Info.plist" "$doc"
[[ $(bundle_id "$stage") == "$workflow_id" && $(/usr/bin/plutil -extract "$key" raw -o - "$doc") == "$app" ]] ||
    fail '工作流校验失败，请检查模板和应用路径。'

if [[ $update == 1 ]]; then
    # 仅替换两个项目维护的文件，保留包内可能存在的其他资源。
    /bin/mv -f "$doc" "$contents/document.wflow"
    /bin/mv -f "$stage/Contents/Info.plist" "$contents/Info.plist"
else
    # 独占创建目录，避免覆盖检查后才出现的同名文件。
    /bin/mkdir "$dest"
    /bin/mv "$stage/Contents" "$dest/"
fi
printf '工作流已生成：%s\n打开方式：%s\n' "$dest" "$app"
