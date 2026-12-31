# WebM 转 MP4 的许可与第三方声明

本项目的应用、访达扩展和构建脚本采用 GNU 通用公共许可证第 3 版或更新版本（GPL-3.0-or-later）。你可以按[许可证全文](LICENSE)中的条款使用、修改和再分发这些代码。本项目不提供担保。第三方组件的著作权归各自权利人所有，原始声明保留在源码和随应用提供的 `Licenses` 目录中。

## 应用中包含的组件

| 组件 | 用途 | 许可与随附文件 |
| --- | --- | --- |
| [FFmpeg 8.1.4](https://ffmpeg.org/) | 使用 ffprobe 检查媒体，使用 ffmpeg 转码 | 本次构建采用 GPL-3.0-or-later。详见 `FFmpeg/LICENSE.md`、`COPYING.*` 和 `authors.texi`。 |
| [x264 b35605a](https://code.videolan.org/videolan/x264/-/tree/b35605ace3ddf7c1a5d67a2eb553f034aef41d55) | H.264 视频编码 | GPL-2.0-or-later。详见 `x264/COPYING`、`x264/AUTHORS` 和 `x264/NOTICES.txt` 中的头文件声明。 |
| [dav1d 1.5.3](https://code.videolan.org/videolan/dav1d/-/tree/1.5.3) | AV1 视频解码 | BSD-2-Clause。版权、再分发条件和免责声明见 `dav1d/COPYING` 和 `dav1d/NOTICES.txt`。 |

应用通过独立进程调用 FFmpeg 工具。构建时静态链接 x264 和 dav1d，启用 `--enable-gpl`、`--enable-version3`、`--enable-libx264` 和 `--enable-libdav1d`。两个工具的许可输出和构建参数分别保存在 `FFmpeg/*-license.txt` 和 `FFmpeg/*-buildconf.txt`。各组件的 `NOTICES.txt` 还收录了上游源文件中的独立授权声明，其中可能包括本机架构未启用的实现。

FFmpeg 的部分源码源自 Independent JPEG Group。本项目未修改上游的 `libavcodec/jfdctfst.c`、`libavcodec/jfdctint_template.c` 和 `libavcodec/jrevdct.c`。

This software is based in part on the work of the Independent JPEG Group.

## 仅用于构建的依赖

配套源码包的 `.build/downloads` 保留 pkgconf 2.5.1、Meson 1.8.5 和 Ninja 1.13.0 的原始下载包。许可和署名分别保留在 pkgconf 源码包、Meson wheel 的 `dist-info/licenses/COPYING` 和 Ninja wheel 的 `dist-info/licenses/` 内。它们只在构建时使用，不安装到应用内。

## 获取对应源码

可在下载本版本应用的同一发布页免费取得配套的完整源码包。请选择与应用版本一致的附件，其中包含应用与访达扩展的源码、构建和打包脚本，以及本次构建所用的 FFmpeg、x264 和 dav1d 源码。上游下载地址和 SHA-256 校验值见源码中的 `Config/Dependencies.lock`，应用的 `Licenses` 目录也附有一份。重新发布二进制文件时，请同时向接收者提供对应源码的获取方式，并保留各项许可和版权声明。
