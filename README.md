<p align="center">
  <img src="Artwork/AppIcon.svg" width="96" alt="WebM 转 MP4 应用图标">
</p>

<h1 align="center">WebM 转 MP4</h1>

<p align="center">
  在 Mac 上拖入一批 WebM，或在访达里右键转换。<br>
  即使同一段录屏中途切换横竖屏，画面也能保持原来的比例。
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml"><img src="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml/badge.svg?branch=main" alt="macOS 构建和测试"></a>
  &nbsp; macOS 13+ · 内置 FFmpeg · <a href="LICENSE">GPL-3.0-or-later</a>
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.2.0"><strong>下载 v1.2.0 · Apple 芯片版</strong></a> · <a href="#安装">安装</a> · <a href="#访达右键转换">访达右键转换</a> · <a href="#横竖屏自适应">横竖屏自适应</a> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <img src="docs/images/welcome.png" width="48%" alt="浅色模式下的拖拽窗口，可选择输出画布和保存位置">
  &nbsp;
  <img src="docs/images/queue.png" width="48%" alt="深色模式下的批量转换队列示例，包含已完成、转换中和等待中的文件">
</p>

## 主要功能

- **拖入即转**　把一个或多个 WebM 拖到窗口、桌面应用图标或程序坞图标上，也可以按 ⌘O 多选文件。
- **访达右键转换**　选中文件后直接点“转成 MP4”，无需先打开应用。支持一次选中多个 WebM。
- **横竖屏自适应**　分别按每个视频的首帧确定画布，方向变化时等比缩放、居中补边。也可以统一输出为横屏、竖屏或方形。
- **批量队列**　按顺序处理文件，随时追加任务、查看进度、取消或重试。单个文件失败后继续处理下一项。
- **保留原文件**　默认把 MP4 保存到原文件旁边。已有 `录屏.mp4` 时，新文件自动命名为 `录屏 (2).mp4`。完成后可直接播放或在访达中定位。
- **本机离线处理**　应用内置 FFmpeg 和 ffprobe，无需额外安装 Homebrew 或转码工具。视频在 Mac 上完成转换，无需上传。

## 安装

支持 macOS 13 及以上版本，已在 Apple 芯片 Mac 上验证。Intel 构建尚未经过实机测试。应用提供简体中文和英文界面。

### 下载应用

[下载 Apple 芯片版 ZIP](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.2.0/WebM2MP4-1.2.0-macOS-arm64.zip) · [版本说明、完整源码和校验文件](https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.2.0)

解压后将“WebM 转 MP4.app”移入“应用程序”文件夹。预编译包仅适用于 Apple 芯片 Mac，使用临时签名，尚未经过 Apple 公证。如果 macOS 阻止打开下载的应用，可以按下方步骤在本机编译。

### 从源码安装

准备好 Xcode 开发环境，打开终端运行以下命令。

```sh
git clone https://github.com/AndroidLMY/WebM2MP4.git
cd WebM2MP4
make test
make install
open "$HOME/Applications/WebM 转 MP4.app"
```

首次构建需要联网下载[版本锁定的依赖](Config/Dependencies.lock)，脚本会校验 SHA-256 并在临时目录编译。之后可用 `OFFLINE=1 make test` 从缓存离线构建。安装时会把应用复制到 `~/Applications`，更新前请先退出旧版。

也可以打开 [WebM2MP4.xcodeproj](WebM2MP4.xcodeproj)，选择 WebM2MP4 方案并按 ⌘B。生成的应用位于 `dist/WebM 转 MP4.app`。本地构建默认使用临时签名。

### 第一次转换

1. 保留“自动（首帧尺寸）”，或在添加文件前选择统一的输出画布和保存位置。
2. 将 WebM 拖进窗口。松开后立即开始转换，队列运行时可以继续添加文件。
3. 完成后点击播放按钮预览，或点击文件夹图标找到生成的 MP4。

## 访达右键转换

在“系统设置”中搜索“扩展”，找到访达扩展并启用 **WebM 转 MP4**。然后在访达中只选中 WebM 文件，右键菜单第一级就会出现带应用图标的 **转成 MP4**。菜单排序由 macOS 决定。

如果没有看到菜单项，请确认已打开过应用，并且选区里没有文件夹或其他类型的文件。也可以安装[可选的访达快速操作](QuickAction/README.md)。

## 横竖屏自适应

举个例子，一段手机录屏先横屏展示网页，中途竖屏打开聊天，最后又回到横屏。选择自动模式后，整段 MP4 的画布尺寸保持不变。中间的竖屏画面会完整居中显示，文字和图标不会被横向拉宽。

![同一块横屏画布中，横屏内容铺满画面，竖屏内容两侧补黑边，再切回横屏时恢复铺满](docs/images/orientation.svg)

| 输出画布 | 尺寸 | 适用场景 |
| --- | --- | --- |
| 自动（默认） | 每个文件按首帧显示尺寸计算 | 同一批里既有横屏录屏，又有竖屏录屏 |
| 横屏 | 1920 × 1080 | 桌面演示、会议录像 |
| 竖屏 | 1080 × 1920 | 手机操作教程、竖屏播放 |
| 方形 | 1920 × 1920 | 横竖屏频繁切换，希望两个方向都能用满长边 |

以 1920 × 1080 的画布为例，1080 × 1920 的竖屏内容会等比缩放至约 608 × 1080，左右各补 656 像素黑边。如果原视频的像素本身已经拉伸变形，自动模式无法推断原始比例。

## 格式和画质

| 项目 | 支持范围 |
| --- | --- |
| 输入 | WebM，支持 VP8、VP9、AV1 视频以及 Opus、Vorbis 音频 |
| 输出 | MP4，H.264（x264，CRF 18，8 位 yuv420p），启用 Fast Start |
| 音频 | AAC，目标码率 160 kb/s。无声视频保持无声 |
| 轨道 | 转换第一条视频轨和可用音轨，不保留字幕或透明通道 |

转换会重新编码，输出大小随内容变化。应用不会删除原始 WebM。

## 开发与反馈

`make test` 会检查转码结果、横竖屏切换时的实际画面范围、同名保护和取消清理。`make release` 会生成应用 ZIP、配套源码包和校验文件。详细步骤见[贡献指南](CONTRIBUTING.md)和[发布指南](docs/RELEASING.md)。

遇到问题可[提交 Issue](https://github.com/AndroidLMY/WebM2MP4/issues/new/choose)，请注明 macOS 版本、芯片类型、所选画布和出错时间点。请勿上传私人录屏。

本项目采用 [GPL-3.0-or-later](LICENSE)。FFmpeg、x264 和 dav1d 的版本、授权与源码说明见[第三方声明](THIRD_PARTY.md)。
