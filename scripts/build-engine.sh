#!/bin/bash
# 所有第三方组件均在独立目录构建，不向系统目录安装软件。
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C MACOSX_DEPLOYMENT_TARGET=13.0
unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS PKG_CONFIG PKG_CONFIG_PATH CPATH LIBRARY_PATH DYLD_LIBRARY_PATH PYTHONPATH PYTHONHOME
export CC=clang CXX=clang++
export SDKROOT="$(xcrun --sdk macosx --show-sdk-path)"
arch=$(uname -m)
jobs=${JOBS:-6}
engine="$root/.build/engine"
downloads="$root/.build/downloads"
bash scripts/fetch.sh
# 在任何缓存命中前先校验下载内容及二进制，防止误用损坏的构建产物。
key=$({ shasum -a 256 scripts/build-engine.sh scripts/collect-licenses.sh Config/Dependencies.lock; echo "$arch"; clang --version; echo "$SDKROOT"; } | shasum -a 256 | awk '{print $1}')
if [[ -x "$engine/bin/ffmpeg" && -x "$engine/bin/ffprobe" && -s "$engine/Licenses/FFmpeg/ffmpeg-license.txt" && -s "$engine/checksums" && -f "$engine/cache-key" && "$(cat "$engine/cache-key")" == "$key" && "${REBUILD_ENGINE:-0}" != 1 ]] &&
   (cd "$engine" && shasum -a 256 --check --status checksums); then
    echo "复用已构建的 FFmpeg 与 ffprobe ($arch)"
    exit 0
fi

# 上游构建工具对带空格的路径支持不一致。只在无空格的临时目录内编译。
work=$(mktemp -d /private/tmp/webm-engine.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
prefix="$work/prefix"
mkdir -p "$prefix/bin" "$engine/bin"
# 仅使用锁文件列出的精确文件名，忽略下载目录中其他版本的存档。
archive() {
    awk -v prefix="$1-" 'index($2, prefix) == 1 {print $2; exit}' Config/Dependencies.lock
}
for lib in ffmpeg x264 dav1d pkgconf; do
    mkdir -p "$work/src/$lib"
    tar -xf "$downloads/$(archive "$lib")" -C "$work/src/$lib" --strip-components 1
done

export PATH="$prefix/bin:$work/tools/bin:$PATH"
# pkgconf 编译前缀与静态库前缀相同，必须保留它给出的 -I 和 -L。
export PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1 PKG_CONFIG_ALLOW_SYSTEM_LIBS=1
export PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig"
# 在临时虚拟环境安装已校验的通用工具，禁用包索引和下载。
/usr/bin/python3 -m venv "$work/tools"
"$work/tools/bin/python3" -m pip install --disable-pip-version-check --no-cache-dir --no-index --no-deps \
    "$downloads/$(archive meson)" "$downloads/$(archive ninja)"
(
    cd "$work/src/pkgconf"
    ./configure --prefix="$prefix" --disable-shared --enable-static --disable-dependency-tracking
    make -j"$jobs"
    make install
    ln -sf pkgconf "$prefix/bin/pkg-config"
)

# Intel 上使用 C 实现，避免依赖未锁定版本的外部汇编器。
x264opts=()
dav1dopts=()
ffopts=()
case "$arch" in
    arm64) ;;
    x86_64) x264opts+=(--disable-asm); dav1dopts+=(-Denable_asm=false); ffopts+=(--disable-x86asm) ;;
    *) echo "不支持的架构 $arch" >&2; exit 1 ;;
esac
(
    cd "$work/src/x264"
    ./configure --prefix="$prefix" --enable-static --enable-pic --disable-cli --disable-opencl --bit-depth=8 \
        ${x264opts[@]+"${x264opts[@]}"}
    make -j"$jobs"
    make install-lib-static
)
meson setup "$work/davbuild" "$work/src/dav1d" --prefix="$prefix" --libdir=lib \
    --buildtype=release --default-library=static --wrap-mode=nodownload \
    -Denable_tests=false -Denable_tools=false -Denable_examples=false -Denable_docs=false \
    ${dav1dopts[@]+"${dav1dopts[@]}"}
ninja -C "$work/davbuild" -j"$jobs" install

(
    cd "$work/src/ffmpeg"
    export CPPFLAGS="-I$prefix/include" LDFLAGS="-L$prefix/lib"
    ./configure --prefix=/usr --cc=clang --disable-autodetect --disable-network \
        --disable-doc --disable-debug --disable-shared --enable-static --disable-ffplay \
        --disable-avdevice --disable-everything --enable-pthreads --enable-zlib \
        --enable-gpl --enable-version3 --enable-libx264 --enable-libdav1d \
        --enable-ffmpeg --enable-ffprobe --enable-protocol=file,pipe \
        --enable-demuxer=matroska,mov --enable-muxer=mp4,rawvideo \
        --enable-parser=vp8,vp9,av1,h264,opus,vorbis,aac \
        --enable-decoder=vp8,vp9,libdav1d,h264,opus,vorbis,aac,mp3,flac,pcm_s16le \
        --enable-encoder=libx264,aac,rawvideo \
        --enable-filter=scale,pad,format,aformat,aresample,transpose,hflip,vflip,rotate,setsar \
        --enable-bsf=aac_adtstoasc,extract_extradata,vp9_superframe_split,av1_frame_split \
        --pkg-config-flags=--static ${ffopts[@]+"${ffopts[@]}"} || { tail -80 ffbuild/config.log; exit 1; }
    make -j"$jobs" ffmpeg ffprobe
    install -m 755 ffmpeg ffprobe "$engine/bin/"
)
for tool in ffmpeg ffprobe; do
    codesign --force --sign - --timestamp=none "$engine/bin/$tool"
    "$engine/bin/$tool" -version | head -1
    otool -L "$engine/bin/$tool"
done
mkdir -p "$engine/Licenses"
bash scripts/collect-licenses.sh "$work/src" "$engine/Licenses"
(cd "$engine" && shasum -a 256 bin/ffmpeg bin/ffprobe > checksums)
echo "$key" > "$engine/cache-key"
