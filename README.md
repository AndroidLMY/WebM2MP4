<p align="center">
  <img src="Artwork/AppIcon.svg" width="96" alt="WebM 转 MP4 应用图标">
</p>

<h1 align="center">WebM 转 MP4</h1>

<p align="center">
  在访达里右键批量转换 WebM，录屏中途切换横竖屏也能保持画面比例。<br>
  v1.3.0 新增 <strong>拷贝路径</strong> 和 <strong>新建 TXT</strong>，右键点文件夹空白处就能用。
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml"><img src="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml/badge.svg?branch=main" alt="macOS 构建和测试"></a>
  &nbsp; macOS 13+ · 内置 FFmpeg · <a href="LICENSE">GPL-3.0-or-later</a>
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-macOS-arm64.zip"><strong>下载 v1.3.0 · Apple 芯片版</strong></a> · <a href="#安装">安装与首次打开</a> · <a href="#访达右键菜单">启用右键菜单</a> · <a href="#横竖屏自适应">横竖屏自适应</a> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <a href="#右键转换一个或多个文件"><img src="Resources/Finder/MenuIcon.png" width="24" align="middle" alt=""> 转成 MP4</a>
  &nbsp;&nbsp; <a href="#拷贝路径和新建-txt"><img src="Resources/Finder/CopyPath.png" width="24" align="middle" alt=""> 拷贝路径</a>
  &nbsp;&nbsp; <a href="#拷贝路径和新建-txt"><img src="Resources/Finder/NewText.png" width="24" align="middle" alt=""> 新建 TXT</a>
</p>

## 主要功能

- **右键或拖拽转换**　访达里选好文件就能开始，也可直接拖入窗口，随时查看进度、取消和重试。
- **横竖屏自适应**　同一段录屏切换方向时，画面等比缩放、居中补边。也可以固定输出为横屏、竖屏或方形。
- **离线处理，保留原件**　每个 WebM 单独转为一个 MP4，已有同名文件时自动编号。视频无需上传。
- **拷贝路径**　复制当前文件夹或所选项目的完整路径。多选时每行一个路径，可直接粘贴到文档中。
- **新建 TXT**　直接在访达中新建空白文本文件，自动避开重名，按回车即可改名。

## 安装

### 下载并首次打开

1. **确认机型。** 打开左上角的苹果菜单 →「关于本机」。v1.3.0 安装包适用于搭载 Apple 芯片的 Mac（M 系列），需要 macOS 13 或更高版本。Intel Mac 暂无预编译包。
2. **[下载应用 ZIP](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-macOS-arm64.zip)。** 在 [Releases 页面](https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.3.0)手动下载时，展开 **Assets**，选择 `WebM2MP4-1.3.0-macOS-arm64.zip`（约 7.7 MB）。`Source code` 是源码。
3. **安装。** 在访达的「下载」中双击 ZIP 解压。将解压出的 **WebM 转 MP4.app** 拖到访达侧边栏的「应用程序」。如果浏览器已经自动解压，直接移动应用即可。
4. **打开一次。** 从「应用程序」双击 **WebM 转 MP4**。如果系统询问是否打开从互联网下载的应用，确认来源后点「打开」。看到「将 WebM 文件拖到这里」就安装好了。

应用内置 FFmpeg 和 ffprobe，无需另装 Homebrew。转换在 Mac 上离线完成。接下来可以[启用右键菜单](#访达右键菜单)，也可以[直接拖入视频](#拖拽与批量队列)。

### 首次打开时提示无法验证开发者怎么办

v1.3.0 使用临时签名，尚未经过 Apple 公证。**仅当你确认下载来源可信且文件未被篡改时**，才考虑按以下步骤打开。若系统提示应用已损坏、会损害电脑或检测到恶意软件，请停止操作。

1. 先从「应用程序」双击一次应用。如果提示无法验证开发者或 Apple 无法检查应用，点「完成」或「好」关闭提示。
2. 打开苹果菜单 →「系统设置」→「隐私与安全性」，向下滚动到「安全性」。找到与 **WebM 转 MP4** 对应的提示，点 **仍要打开**。
3. 按系统提示验证身份，再次确认「打开」。如果找不到按钮，可重新尝试打开应用后立即返回这里，或选择[从源码安装](#从源码安装)。详见 [Apple 的安全打开指南](https://support.apple.com/zh-cn/102445)。

<details>
<summary>可选 · 校验 v1.3.0 安装包</summary>

保留下载的 ZIP，在「终端」执行以下命令。若文件名或位置有变化，请相应修改路径。

```sh
shasum -a 256 "$HOME/Downloads/WebM2MP4-1.3.0-macOS-arm64.zip"
```

将输出的第一列与本版 [SHA256SUMS](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/SHA256SUMS) 中以 `.zip` 结尾的那一行对照。若校验值不同，请勿打开该文件。

</details>

## 访达右键菜单

### 首次启用访达扩展

从「应用程序」启动一次 **WebM 转 MP4** 后，按系统版本找到扩展开关。无需把应用加入「登录时打开」。

| macOS 版本 | 在「系统设置」中的操作 |
| --- | --- |
| [Tahoe 26](https://support.apple.com/zh-cn/guide/mac-help/mtusr003/26/mac/26) / [Sequoia 15](https://support.apple.com/zh-cn/guide/mac-help/mtusr003/15.0/mac/15.0) | 「通用」→「登录项与扩展」→ 向下滚动到「扩展」→ 点「访达」右侧的 ⓘ → 开启 **WebM 转 MP4** →「完成」。如果按应用显示，点 **WebM 转 MP4** 旁的 ⓘ，勾选「访达」。 |
| [Sonoma 14](https://support.apple.com/zh-cn/guide/mac-help/mchl8baf92fe/14.0/mac/14.0) / [Ventura 13](https://support.apple.com/zh-cn/guide/mac-help/mchl8baf92fe/13.0/mac/13.0) | 「隐私与安全性」→「扩展」→ **“访达”扩展**（Finder Extensions）→ 勾选 **WebM 转 MP4**。 |

### 拷贝路径和新建 TXT

启用访达扩展后，无需选中 WebM，也不用先打开应用。右键点文件、文件夹或窗口空白处，都能直接使用这两项命令。两项操作都不会弹出转码窗口。

| 右键位置 | <img src="Resources/Finder/CopyPath.png" width="20" align="middle" alt=""> 拷贝路径 | <img src="Resources/Finder/NewText.png" width="20" align="middle" alt=""> 新建 TXT |
| --- | --- | --- |
| 窗口空白处 | 当前文件夹的路径 | 在当前文件夹内创建 |
| 一个文件 | 文件的完整路径，包含文件名 | 在该文件旁创建 |
| 一个普通文件夹 | 该文件夹的完整路径 | 在该文件夹内创建 |
| 多个项目，可混选文件和文件夹 | 每个项目的完整路径，每行一个 | 在当前文件夹内创建一个 TXT |

**拷贝路径** 会将路径以纯文本写入剪贴板，保留中文和空格。比如要把一批素材的位置贴到项目文档里，选中它们，右键点「拷贝路径」，再在文档里按 ⌘V。

**新建 TXT** 会直接创建空白的 `未命名.txt` 并在访达中选中，按回车即可改名。已有同名文件时，会依次创建 `未命名 (2).txt`、`未命名 (3).txt`，保留原文件。目标文件夹需要有写入权限。

### 右键转换一个或多个文件

<p align="center">
  <img src="docs/images/finder-menu.png" width="840" alt="访达右键菜单示意图。选中两个 WebM 文件，直接点击带应用图标的“转成 MP4”">
  <br>
  <sub>此图只演示“转成 MP4”的位置。v1.3.0 的菜单里还会显示“拷贝路径”和“新建 TXT”。</sub>
</p>

1. 在访达中选中一个 `.webm` 文件，或按住 ⌘ 逐个点选多个 WebM。
2. 在选中的文件上点右键，也可以按住 Control 点按。在**第一级菜单**直接点带应用图标的 **转成 MP4**，无需展开「快速操作」或「服务」。
3. 应用会自动打开并依次转换。每个 WebM 单独生成一个 MP4。默认保存在各自的源文件旁，原文件会保留。若已有 `录屏.mp4`，新文件自动命名为 `录屏 (2).mp4`。

要指定统一的画布或保存位置，请在队列空闲时先打开应用设置好，再回到访达右键转换。系统询问文件夹访问权限时，只需允许本次转换所需的文件夹。

### 右键菜单里缺少命令

- **只缺少「转成 MP4」时**，请右键点一个本地 `.webm` 文件。只有选中的项目全部是 WebM 文件时才显示这项命令。
- **升级后没有新命令时**，请确认「应用程序」里是 v1.3.0，并检查「下载」中是否还有解压出的旧版副本。退出旧版，从「应用程序」重新打开新版，再检查「访达」扩展开关。
- **重新打开访达窗口。** 如果仍未出现，可关闭再开启该扩展后重试。若只需转换视频，也可以改用拖拽，或安装[可选的转码快速操作](QuickAction/README.md)。

## 拖拽与批量队列

<p align="center">
  <img src="docs/images/welcome.png" width="48%" alt="浅色模式下的拖拽窗口，可选择输出画布和保存位置">
  &nbsp;
  <img src="docs/images/queue.png" width="48%" alt="深色模式下的批量转换队列示例，包含已完成、转换中和等待中的文件">
</p>

将一个或多个 WebM 拖到窗口或程序坞中的应用图标，松开即开始转换。也可按 ⌘O 选择文件。队列运行时可以继续添加、取消或重试。单个文件失败后，应用会继续处理下一项。完成后点播放按钮预览，或点文件夹图标在访达中定位 MP4。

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

## 从源码安装

已有 Xcode 开发环境时，可以下载 [v1.3.0 完整源码包](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-source.tar.gz)。它包含构建所需的上游源码与工具，解压后进入 `WebM2MP4-1.3.0` 目录，运行 `OFFLINE=1 make test` 即可离线构建和测试，再运行 `OFFLINE=1 make install` 安装。

也可以在终端克隆仓库，构建并安装当前版本。

```sh
git clone https://github.com/AndroidLMY/WebM2MP4.git
cd WebM2MP4
make test
make install
open "$HOME/Applications/WebM 转 MP4.app"
```

首次构建需要联网下载[版本锁定的依赖](Config/Dependencies.lock)，脚本会校验 SHA-256 并在临时目录编译。之后可用 `OFFLINE=1 make test` 从缓存离线构建。安装时会把应用复制到 `~/Applications`，更新前请先退出旧版。

也可以打开 [WebM2MP4.xcodeproj](WebM2MP4.xcodeproj)，选择 WebM2MP4 方案并按 ⌘B。生成的应用位于 `dist/WebM 转 MP4.app`。本地构建默认使用临时签名。

## 开发与反馈

`make test` 会检查访达菜单、路径处理、TXT 创建位置、转码结果、横竖屏切换时的实际画面范围、同名保护和取消清理。`make release` 会生成应用 ZIP、配套源码包和校验文件。详细步骤见[贡献指南](CONTRIBUTING.md)和[发布指南](docs/RELEASING.md)。

遇到问题可[提交 Issue](https://github.com/AndroidLMY/WebM2MP4/issues/new/choose)，请注明 macOS 版本、芯片类型、所选画布和出错时间点。请勿上传私人录屏。

本项目采用 [GPL-3.0-or-later](LICENSE)。FFmpeg、x264 和 dav1d 的版本、授权与源码说明见[第三方声明](THIRD_PARTY.md)。
