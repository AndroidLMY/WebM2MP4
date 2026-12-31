<p align="center">
  <img src="Artwork/AppIcon.svg" width="96" alt="WebM to MP4 app icon">
</p>

<h1 align="center">WebM to MP4</h1>

<p align="center">
  Right-click in Finder to <strong>Copy Path</strong>, create a <strong>New TXT File</strong> or <strong>Convert to MP4</strong>.<br>
  WebM recordings keep their original proportions even when the screen rotates.
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml"><img src="https://github.com/AndroidLMY/WebM2MP4/actions/workflows/ci.yml/badge.svg?branch=main" alt="macOS build and tests"></a>
  &nbsp; macOS 13+ · Bundled FFmpeg · <a href="LICENSE">GPL-3.0-or-later</a>
</p>

<p align="center">
  <a href="https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-macOS-arm64.zip"><strong>Download v1.3.0 for Apple silicon</strong></a> · <a href="#installation">Install and open</a> · <a href="#finder-integration">Enable the Finder menu</a> · <a href="#orientation-changes">Orientation changes</a> · <a href="README.md">简体中文</a>
</p>

<p align="center">
  <a href="#convert-one-or-more-webm-files"><img src="Resources/Finder/MenuIcon.png" width="24" align="middle" alt=""> Convert to MP4</a>
  &nbsp;&nbsp; <a href="#copy-paths-and-create-txt-files"><img src="Resources/Finder/CopyPath.png" width="24" align="middle" alt=""> Copy Path</a>
  &nbsp;&nbsp; <a href="#copy-paths-and-create-txt-files"><img src="Resources/Finder/NewText.png" width="24" align="middle" alt=""> New TXT File</a>
</p>

## Features

- **Copy Path.** Copy the full path of the current folder or a selection of files and folders, one path per line.
- **New TXT File.** Create a blank text file in Finder and press Return to rename it. [See where the file goes](#copy-paths-and-create-txt-files).
- **Convert from Finder or drag and drop.** Select one file or a batch, track progress and cancel or retry individual conversions.
- **Preserve proportions.** Fit [orientation changes](#orientation-changes) into a fixed canvas, with automatic, landscape, portrait and square options.
- **Work offline and keep your originals.** Each WebM becomes a separate MP4. Existing files stay intact and name conflicts are numbered automatically.

## Installation

### Download and open the app

1. **Check your Mac.** Choose Apple menu → About This Mac. The v1.3.0 ZIP requires Apple silicon (an M-series chip) and macOS 13 or later. No prebuilt Intel version is available.
2. **[Download the app ZIP](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-macOS-arm64.zip).** On the [v1.3.0 release page](https://github.com/AndroidLMY/WebM2MP4/releases/tag/v1.3.0), expand **Assets** and choose `WebM2MP4-1.3.0-macOS-arm64.zip`.
3. **Install.** In Finder, open Downloads and double-click the ZIP unless your browser already extracted it. Drag **WebM to MP4** (`WebM 转 MP4.app`) into **Applications** in the Finder sidebar.
4. **Open it once.** Double-click the app in Applications. If macOS asks about an app downloaded from the internet, verify its origin before clicking **Open**. Look for the **Drop WebM Files Here** window.

The app includes FFmpeg and ffprobe. Conversion runs offline on your Mac without Homebrew. You can now [enable the Finder commands](#finder-integration) or [drop files onto the app](#drag-and-drop).

### If macOS cannot verify the developer

The v1.3.0 app uses an ad hoc signature and has not been notarized by Apple. **Only proceed if you trust the source and have verified that the file is intact.** Stop if macOS reports damage, malware or a threat to your computer.

1. Try opening the app from Applications. If macOS cannot verify the developer or check the app, dismiss the warning with **Done** or **OK**.
2. Open **System Settings → Privacy & Security**. Scroll to **Security** and find the message for **WebM to MP4**. Click **Open Anyway**.
3. Authenticate when prompted and confirm **Open**. If the button is missing, try opening the app again and immediately return to Settings, or [build from source](#build-from-source). See [Apple’s guide to opening apps safely](https://support.apple.com/en-us/102445).

<details>
<summary>Optional · Check the v1.3.0 download</summary>

Keep the original ZIP and run the following in Terminal. Adjust the path if your browser saved it elsewhere.

```sh
shasum -a 256 "$HOME/Downloads/WebM2MP4-1.3.0-macOS-arm64.zip"
```

Compare the first field with the checksum for `WebM2MP4-1.3.0-macOS-arm64.zip` in the release’s [SHA256SUMS](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/SHA256SUMS). If the values differ, do not open the app.

</details>

## Finder integration

<p align="center">
  <img src="docs/images/finder-menu-en.png" width="840" alt="With two WebM files selected, the Finder shortcut menu shows Convert to MP4, Copy Path and New TXT File, each with its own color icon.">
  <br>
  <sub>Right-click empty space in a Finder window to use Copy Path or New TXT File without selecting anything.</sub>
</p>

### Enable the extension once

Open the installed app once, then follow the path for your version of macOS. You can leave **Open at Login** unchanged. The extension may appear under its original name, **WebM 转 MP4**.

| macOS version | Steps in System Settings |
| --- | --- |
| [Tahoe 26](https://support.apple.com/guide/mac-help/change-login-items-extensions-settings-mtusr003/26/mac/26) / [Sequoia 15](https://support.apple.com/guide/mac-help/change-login-items-extensions-settings-mtusr003/15.0/mac/15.0) | Go to **General → Login Items & Extensions**. Scroll to **Extensions**, click ⓘ beside **Finder**, enable **WebM to MP4** and click **Done**. If grouped by app, click ⓘ beside the app and select **Finder**. |
| [Sonoma 14](https://support.apple.com/guide/mac-help/change-extensions-settings-mchl8baf92fe/14.0/mac/14.0) / [Ventura 13](https://support.apple.com/guide/mac-help/change-extensions-settings-mchl8baf92fe/13.0/mac/13.0) | Go to **Privacy & Security → Extensions → Finder Extensions** and select **WebM to MP4**. |

### Copy paths and create TXT files

**No WebM file is needed.** Right-click in Finder to use either command without opening the conversion window. **Copy Path** puts full paths on the clipboard as plain text.

| Right-click in Finder | <img src="Resources/Finder/CopyPath.png" width="20" height="20" alt=""> Copy Path | <img src="Resources/Finder/NewText.png" width="20" height="20" alt=""> New TXT File |
| --- | --- | --- |
| Empty space | Current folder’s path | In the current folder |
| One file | File’s path | Beside the file |
| One regular folder | Folder’s path | Inside that folder |
| Multiple files or folders | One path per item, one per line | One file in the current folder |

**New TXT File** creates an empty `Untitled.txt`. If the name is taken, the app tries `Untitled (2).txt`, `Untitled (3).txt` and so on, preserving existing files. Finder selects the new file. Press **Return** to rename it. You need write access to the destination folder.

### Convert one or more WebM files

1. In Finder, select a `.webm` file or hold ⌘ while clicking several WebM files.
2. Right-click or Control-click a selected file. Choose **Convert to MP4** next to the app icon in the **top-level menu**. You can leave Quick Actions and Services closed.
3. The app opens automatically and processes the queue in order. Each WebM produces a separate MP4 beside its source by default. Originals stay intact. If `Demo.mp4` exists, the app writes `Demo (2).mp4`.

To use a specific canvas or destination, set it while the queue is idle before returning to Finder. If macOS prompts for folder access, grant access only to the folders required for the conversion.

### If a command is missing

- **Check for older copies.** If you see **Convert to MP4** but the two new commands are missing, check Downloads and Applications for older copies. Quit the app and open v1.3.0 from Applications.
- **Refresh the extension.** Turn the [Finder extension](#enable-the-extension-once) off and back on, then reopen the Finder window.
- **For Convert to MP4, try a single local WebM.** The command appears only when every selected item is a WebM file. You can also drag files to the app or install the [optional Quick Action](QuickAction/README.md) for conversion.

## Drag and drop

<p align="center">
  <img src="docs/images/welcome-en.png" width="48%" alt="Light mode drop area with canvas and destination settings">
  &nbsp;
  <img src="docs/images/queue-en.png" width="48%" alt="Sample queue in dark mode showing completed, active and waiting files">
</p>

Drop WebM files onto the window or Dock icon, or press ⌘O to select files. Conversion starts immediately. You can add files, cancel tasks and retry failed conversions. If one file fails, the queue continues. Click the play button to preview the result or the folder icon to reveal it in Finder.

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

## Build from source

For an **offline build of v1.3.0**, download [WebM2MP4-1.3.0-source.tar.gz](https://github.com/AndroidLMY/WebM2MP4/releases/download/v1.3.0/WebM2MP4-1.3.0-source.tar.gz), which includes the pinned dependencies. With Xcode installed, extract the archive, open the extracted folder in Terminal and run `OFFLINE=1 make test`, then `OFFLINE=1 make install`.

To build the latest source from GitHub, run the following commands in Terminal with Xcode installed.

```sh
git clone https://github.com/AndroidLMY/WebM2MP4.git
cd WebM2MP4
make test
make install
open "$HOME/Applications/WebM 转 MP4.app"
```

The first build downloads [pinned dependencies](Config/Dependencies.lock), verifies SHA-256 checksums and compiles them in a temporary directory. After that, use `OFFLINE=1 make test` to build from the cache. Quit any previous version before installing to `~/Applications`.

You can also open [WebM2MP4.xcodeproj](WebM2MP4.xcodeproj), select the WebM2MP4 scheme and press ⌘B. The app is built at `dist/WebM 转 MP4.app`. Local builds use ad hoc signing by default.

## Development and feedback

`make test` checks Finder menu commands, path formatting, TXT file creation, encoded output, frame boundaries during rotation, filename collisions and cancellation cleanup. `make release` creates an app ZIP, the corresponding source archive and checksums. See the [contribution guide](CONTRIBUTING.md) and [release guide](docs/RELEASING.md).

When [reporting an issue](https://github.com/AndroidLMY/WebM2MP4/issues/new/choose), include your macOS version, chip, canvas setting and the timestamp where the problem occurs. Please keep private recordings off GitHub.

Licensed under [GPL-3.0-or-later](LICENSE). See [third-party notices](THIRD_PARTY.md) for FFmpeg, x264 and dav1d.
