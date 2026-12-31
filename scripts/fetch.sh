#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/downloads
download() {
    curl --proto '=https' --proto-redir '=https' --fail --location --silent --show-error \
        --retry 3 --connect-timeout 20 --max-time 300 "$@"
}
while read -r sha name url; do
    [[ -n "$sha" && "$sha" != \#* ]] || continue
    file=".build/downloads/$name"
    if [[ ! -f "$file" ]]; then
        if [[ "${OFFLINE:-0}" == 1 ]]; then
            echo "离线构建缺少 $name" >&2
            exit 1
        fi
        echo "下载 $name"
        # 大文件若传输中断，优先续传。服务器不支持分段时重新下载。
        if [[ -s "$file.part" ]]; then
            download --continue-at - -o "$file.part" "$url" || download -o "$file.part" "$url"
        else
            download -o "$file.part" "$url" || download --continue-at - -o "$file.part" "$url"
        fi
        file="$file.part"
    fi
    actual=$(shasum -a 256 "$file" | cut -d' ' -f1)
    if [[ "$actual" != "$sha" ]]; then
        if [[ "$file" == *.part ]]; then mv "$file" "$file.invalid"; fi
        echo "$name 校验失败。请核对上游源码与锁定版本，移除损坏的下载后重试。" >&2
        exit 1
    fi
    if [[ "$file" == *.part ]]; then mv "$file" "${file%.part}"; fi
done < Config/Dependencies.lock
