#!/bin/bash
set -euo pipefail
src=${1:?缺少已解压的源码目录}
out=${2:?缺少许可证输出目录}
bin="$out/../bin"
root=$(cd "$(dirname "$0")/.." && pwd)

# 只从本次实际参与构建的源码和可执行文件收集授权信息。
mkdir -p "$out/FFmpeg" "$out/x264" "$out/dav1d"
cp "$root/LICENSE" "$root/THIRD_PARTY.md" "$root/Config/Dependencies.lock" "$out/"
cp "$src/ffmpeg/LICENSE.md" "$src/ffmpeg"/COPYING.* "$src/ffmpeg/doc/authors.texi" "$out/FFmpeg/"
cp "$src/x264/COPYING" "$src/x264/AUTHORS" "$out/x264/"
cp "$src/dav1d/COPYING" "$out/dav1d/"
for tool in ffmpeg ffprobe; do
    "$bin/$tool" -L > "$out/FFmpeg/$tool-license.txt" 2>&1
    "$bin/$tool" -hide_banner -buildconf > "$out/FFmpeg/$tool-buildconf.txt" 2>&1
    config="$out/FFmpeg/$tool-buildconf.txt"
    for flag in gpl version3 libx264 libdav1d; do
        grep -Fq -- "--enable-$flag" "$config" || {
            echo "$tool 缺少 --enable-$flag，请核对构建配置和授权声明。" >&2
            exit 1
        }
    done
    if grep -Fq -- '--enable-nonfree' "$config"; then
        echo "$tool 启用了不可再发布的组件，停止打包。" >&2
        exit 1
    fi
done

# 部分源文件带有单独的署名和许可。保留原始声明，并合并内容相同的条目。
/usr/bin/python3 - "$src" "$out" <<'PY'
from pathlib import Path
import re
import sys

src, out = map(Path, sys.argv[1:])
comments = re.compile(rb"/\*.*?\*/|(?:^[ \t]*(?://|;)[^\n]*(?:\n|$))+", re.S | re.M)
terms = (b"redistribution and use", b"permission is hereby", b"permission to use",
         b"this notice may not be removed", b"independent jpeg group's software")

def has_license(text):
    lower = text.lower()
    return any(term in lower for term in terms)

for name in ("FFmpeg", "x264", "dav1d"):
    base = src / name.lower()
    notices = {}
    for path in sorted(base.rglob("*")):
        if path.suffix.lower() not in {".c", ".h", ".s", ".asm", ".inc", ".cl", ".cpp", ".m"}:
            continue
        if path.is_symlink() or not path.is_file():
            continue
        relative = path.relative_to(base).as_posix()
        data = path.read_bytes()
        if relative != "x264.h" and not has_license(data):
            continue
        for match in comments.finditer(data):
            block = match.group().rstrip()
            if (relative == "x264.h" and match.start() == 0) or has_license(block):
                notices.setdefault(block, []).append(relative)
    if not notices:
        sys.exit(f"{name} 未找到单独的授权声明，请检查源码目录。")
    with (out / name / "NOTICES.txt").open("wb") as stream:
        for block, paths in notices.items():
            stream.write(("\n".join(paths) + "\n\n").encode("utf-8"))
            stream.write(block + b"\n\n")
PY
