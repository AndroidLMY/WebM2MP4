#!/bin/bash
# 仅在更新合成样片时运行，需要带 libvpx、libopus、libsvtav1 和 lavfi 的完整版 FFmpeg。
# 日常测试直接读取仓库中的样片，无需此脚本或外部编码器。
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p Fixtures
work="$(mktemp -d "$PWD/fixtures.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
cd "$work"

# 每段四帧，边缘加白框，用于区分完整缩放和居中裁切。
source_video() {
    printf 'color=c=0x18bcaf:s=%s:r=8:d=0.5,drawbox=x=0:y=0:w=iw:h=ih:color=white:t=10' "$1"
}
encode() {
    local output="$1"
    shift
    "${FFMPEG:-ffmpeg}" -nostdin -hide_banner -v error "$@" -map_metadata -1 -bitexact "$output"
}

for size in 320x180 180x320; do
    encode "$size.webm" -f lavfi -i "$(source_video "$size")" -an -c:v libvpx-vp9 -lossless 1 -threads 1
done
printf "file '320x180.webm'\nfile '180x320.webm'\nfile '320x180.webm'\n" > segments.txt
encode changes.webm -f concat -i segments.txt -c:v copy

encode audio.webm -f lavfi -i "$(source_video 320x180)" \
    -f lavfi -i 'sine=frequency=440:sample_rate=48000:duration=0.5' \
    -c:v libvpx -threads 1 -c:a libopus -b:a 24k
SVT_LOG=0 encode av1.webm -f lavfi -i "$(source_video 160x90)" -an -c:v libsvtav1 -preset 12

cp 180x320.webm ../Fixtures/portrait.webm
cp changes.webm audio.webm av1.webm ../Fixtures/
