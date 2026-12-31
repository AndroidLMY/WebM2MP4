# 发布 WebM 转 MP4

## 版本检查

1. 确认 `Config/App-Info.plist` 和 `Config/Finder-Info.plist` 的 `CFBundleShortVersionString` 与 `CFBundleVersion` 一致，并更新变更记录。
2. 检查 `git status` 和 `git ls-files`。请从干净的版本检出构建。源码归档按 Git 文件清单收录工作区内容，并额外加入锁文件列出的六个原始依赖包。请勿将私人视频、证书、缓存或 `dist/` 提交到 Git。
3. 执行 `make release`。默认输出本机临时签名包，适合本机验证。GitHub Actions 工作流只上传测试构建产物，未配置推送标签、创建 Release 或发布权限。

## 公开分发

若计划让其他用户直接下载运行，请使用自己的 Developer ID Application 证书签名，并按 [Apple 公证指南](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)完成公证。证书和公证凭据留在钥匙串中。以下示例需要事先设置 `SIGN_IDENTITY` 和 `NOTARY_PROFILE`。

```bash
set -euo pipefail
: "${SIGN_IDENTITY:?请设置 Developer ID Application 身份}"
: "${NOTARY_PROFILE:?请设置 notarytool 的钥匙串配置名称}"
test "$SIGN_IDENTITY" != "-"
SIGN_IDENTITY="$SIGN_IDENTITY" make release
version=$(plutil -extract CFBundleShortVersionString raw Config/App-Info.plist)
zip="dist/WebM2MP4-$version-macOS-$(uname -m).zip"
app="dist/WebM 转 MP4.app"
xcrun notarytool submit "$zip" --keychain-profile "$NOTARY_PROFILE" --wait
```

公证结果显示 `Accepted` 后，给已经签名的同一份应用附加票据。重新打包时直接执行发布脚本，以保留票据。

```bash
xcrun stapler staple "dist/WebM 转 MP4.app"
xcrun stapler validate "dist/WebM 转 MP4.app"
bash scripts/release.sh
(cd dist && shasum -a 256 --check SHA256SUMS)
```

请在另一台 Mac 上检查解压、首次打开、访达扩展和离线转换。默认构建只包含当前 CPU 架构，附件名应与实际架构一致。

## 同一发布页的配套文件

| 文件 | 内容 |
| --- | --- |
| `WebM2MP4-版本-macOS-架构.zip` | 应用、访达扩展、两个转码工具和许可说明 |
| `WebM2MP4-版本-source.tar.gz` | 项目源码、脚本、测试、FFmpeg、x264、dav1d、pkgconf 源码包及 Meson、Ninja 的原始 wheel |
| `SHA256SUMS` | 以上两个文件的 SHA-256 |

在同一下载页提供完整配套源码包，并在说明中标明获取方式。GitHub 自动生成的 Source code 附件仅包含 Git 文件。确认解压配套源码包后可在已有 Xcode 的 Mac 上执行 `OFFLINE=1 make test`。参见 [FFmpeg 许可说明](https://ffmpeg.org/legal.html)、[本项目的第三方声明](../THIRD_PARTY.md)及 [GPL 第 6 节](https://www.gnu.org/licenses/gpl-3.0.html#section6)。
