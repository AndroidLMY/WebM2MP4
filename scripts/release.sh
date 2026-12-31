#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
app="dist/WebM 转 MP4.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
name="WebM2MP4-$version"
zip="$name-macOS-$(uname -m).zip"
source="$name-source.tar.gz"
tmp=$(mktemp -d "$PWD/.build/release.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
OFFLINE=1 bash scripts/fetch.sh
bash scripts/verify.sh "$app"
ditto -c -k --keepParent --norsrc "$app" "$tmp/$zip"
ditto -x -k "$tmp/$zip" "$tmp/check"
bash scripts/verify.sh "$tmp/check/WebM 转 MP4.app"

# 只打包受版本控制的项目文件和已校验的依赖，排除 Git 历史与本机元数据。
/usr/bin/python3 - "$tmp/$source" "$name" <<'PY'
import subprocess, sys, tarfile
from pathlib import Path

output, name = sys.argv[1:]
if Path(".git").exists():
    raw = subprocess.check_output(["git", "ls-files", "-z"]).decode()
    files = [Path(f) for f in raw.split("\0") if f]
else:
    files = [Path(f) for f in Path("SOURCE_FILES.txt").read_text().splitlines()]
if not {Path("Makefile"), Path("LICENSE"), Path("Sources/App/Converter.swift"),
        Path("scripts/build-engine.sh"), Path("Tests/Fixtures/changes.webm")} <= set(files):
    sys.exit("缺少项目文件，请先将源码和测试样片纳入版本控制。")
manifest = Path(output).parent / "SOURCE_FILES.txt"
manifest.write_text("".join(str(p) + "\n" for p in files))
for line in Path("Config/Dependencies.lock").read_text().splitlines():
    if line.strip() and not line.startswith("#"):
        files.append(Path(".build/downloads") / line.split()[1])
def normalize(info):
    info.uid = info.gid = 0
    info.uname = info.gname = ""
    return info
with tarfile.open(output, "w:gz") as archive:
    archive.add(manifest, arcname=name + "/SOURCE_FILES.txt", filter=normalize)
    for path in files:
        if path.is_absolute() or ".." in path.parts or not path.is_file() or path.is_symlink():
            sys.exit(f"不可打包的文件 {path}")
        archive.add(path, arcname=name + "/" + str(path), recursive=False, filter=normalize)
PY
(
    cd "$tmp"
    shasum -a 256 "$zip" "$source" > SHA256SUMS
    shasum -a 256 --check SHA256SUMS
)
mv "$tmp/$zip" "$tmp/$source" "$tmp/SHA256SUMS" dist/
echo "已在 dist 生成应用压缩包、配套源码包和 SHA256SUMS"
