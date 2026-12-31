<p align="center">
  <img src="Artwork/AppIcon.svg" width="96" alt="WebM to MP4 app icon">
</p>

<h1 align="center">WebM to MP4</h1>

<p align="center">
  Drag WebM files onto the app or right-click a batch in Finder.<br>
  Keep the original proportions, even when the screen rotates halfway through a recording.
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml"><img src="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml/badge.svg?branch=main" alt="macOS build and tests"></a>
  &nbsp; macOS 13+ · Bundled FFmpeg · <a href="LICENSE">GPL-3.0-or-later</a>
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.2.0"><strong>Download v1.2.0 for Apple silicon</strong></a> · <a href="#installation">Installation</a> · <a href="#finder-integration">Finder integration</a> · <a href="#orientation-changes">Orientation changes</a> · <a href="README.md">简体中文</a>
</p>

<p align="center">
  <img src="docs/images/welcome-en.png" width="48%" alt="Light mode drop area with canvas and destination settings">
  &nbsp;
  <img src="docs/images/queue-en.png" width="48%" alt="Sample queue in dark mode showing completed, active and waiting files">
</p>

## Features

- **Drag and drop** one or more WebM files onto the window or app icon. You can also press ⌘O to select files.
- **Convert in Finder** with a single context menu command, even when the app is closed.
- **Keep the original proportions** when a recording switches orientation. Use a separate automatic canvas for each file or choose a fixed landscape, portrait or square canvas.
- **Manage a batch** while files convert one at a time. Add files, track progress, cancel or retry. If one file fails, the queue continues.
- **Keep originals and existing MP4s.** The default destination is the source folder. If `Demo.mp4` already exists, the new file becomes `Demo (2).mp4`. Play the result or reveal it in Finder from the queue.
- **Convert offline.** The app includes FFmpeg and ffprobe. Conversion runs on your Mac without Homebrew or video uploads.

## Installation

Requires macOS 13 or later. Tested on Apple silicon. Intel builds have not been verified on hardware. The interface is available in English and Simplified Chinese.

### Download the app

[Download the Apple silicon ZIP](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.2.0/WebM2MP4-1.2.0-macOS-arm64.zip) · [Release notes, full source and checksums](https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.2.0)

Unzip the archive and move the app into Applications. The prebuilt app is for Apple silicon only. It uses an ad hoc signature and has not been notarized by Apple. If macOS blocks the download from opening, you can build locally with the steps below.

### Build from source

With Xcode installed, run the following commands in Terminal.

```sh
git clone https://github.com/AndroidLMY/WebM2MP4.git
cd WebM2MP4
make test
make install
open "$HOME/Applications/WebM 转 MP4.app"
```

The first build downloads [pinned dependencies](Config/Dependencies.lock), verifies SHA-256 checksums and compiles them in a temporary directory. After that, use `OFFLINE=1 make test` to build from the cache. Quit any previous version before installing to `~/Applications`.

You can also open [WebM2MP4.xcodeproj](WebM2MP4.xcodeproj), select the WebM2MP4 scheme and press ⌘B. The app is built at `dist/WebM 转 MP4.app`. Local builds use ad hoc signing by default.

### Your first conversion

1. Leave the canvas on **Auto (First Frame)** or choose a fixed size. Set the destination before adding files.
2. Drop WebM files onto the window. Conversion starts immediately. Drop more files to append them to the queue.
3. Click the play button to preview the result or the folder icon to locate it in Finder.

## Finder integration

Search for extensions in System Settings and enable **WebM to MP4** under Finder extensions. Select one or more WebM files, right-click and choose **Convert to MP4**. macOS controls the exact menu position.

If the command is missing, open the app once and make sure the selection contains only WebM files. An [optional Quick Action](QuickAction/README.md) is also available.

## Orientation changes

Imagine a screen recording that starts in landscape, switches to portrait for a chat and returns to landscape. Auto mode keeps one canvas throughout the MP4. The portrait section is centered between black bars so text and icons retain their shape.

![Three landscape output frames. The middle frame fits the complete portrait recording between black bars.](docs/images/orientation.svg)

| Canvas | Size | Useful for |
| --- | --- | --- |
| Auto (default) | First frame’s display dimensions, per file | A mix of landscape and portrait files |
| Landscape | 1920 × 1080 | Desktop demos and meetings |
| Portrait | 1080 × 1920 | Phone tutorials and vertical playback |
| Square | 1920 × 1920 | Recordings with frequent orientation changes |

On a 1920 × 1080 canvas, a 1080 × 1920 portrait segment occupies about 608 × 1080 pixels, with 656 pixels of padding on either side. The app cannot undo distortion already baked into the source pixels.

## Formats and quality

| Item | Details |
| --- | --- |
| Input | WebM with VP8, VP9 or AV1 video and optional Opus or Vorbis audio |
| Output | MP4 with H.264 (x264, CRF 18, 8-bit yuv420p) and Fast Start |
| Audio | AAC at a target of 160 kb/s. Silent videos stay silent |
| Tracks | First video track and available audio tracks. Subtitles and transparency are discarded |

Conversion re-encodes the video, so output size varies with content. The original WebM stays intact.

## Development and feedback

`make test` checks encoded output, frame boundaries during rotation, filename collisions and cancellation cleanup. `make release` creates an app ZIP, the corresponding source archive and checksums. See the [contribution guide](CONTRIBUTING.md) and [release guide](docs/RELEASING.md).

When [reporting an issue](https://github.com/AndroidLMY/WebM2MP4/issues/new/choose), include your macOS version, chip, canvas setting and the timestamp where the problem occurs. Please keep private recordings off GitHub.

Licensed under [GPL-3.0-or-later](LICENSE). See [third-party notices](THIRD_PARTY.md) for FFmpeg, x264 and dav1d.
