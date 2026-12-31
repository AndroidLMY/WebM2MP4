# 访达快速操作（可选）

应用自带的 Finder 扩展可以在右键菜单第一级显示“转成 MP4”。这里提供独立的 Automator 快速操作，适合没有启用该扩展的用户。两个入口可同时使用，拖拽转换也不依赖它们。

## 安装

先将应用放到固定位置。在项目根目录运行以下命令，默认使用当前用户的 `~/Applications/WebM 转 MP4.app`。

```bash
./scripts/install-quick-action.sh
```

如果应用位于其他位置，可传入完整路径。移动或重命名应用后，请用新路径重新运行脚本。

```bash
./scripts/install-quick-action.sh "/Applications/WebM 转 MP4.app"
```

在访达选中一个或多个 WebM 文件，右键选择“快速操作”中的“转成 MP4”。部分系统可能将此项列在“服务”中。工作流通过系统自带的“打开访达项目”动作把文件交给应用，转换进度和输出位置均由应用管理。

脚本仅在当前用户的 `~/Library/Services` 下创建或更新 `转成 MP4.workflow`。它会检查应用标识和可执行文件，仅更新标识为 `com.lmy.WebMToMP4.ConvertSelection` 的同名工作流。若自行定制过此工作流，请先备份。脚本不会重启访达或改变任何扩展的启用状态，无需使用 `sudo`。

## 离线检查

以下命令仅在临时目录生成工作流，仍需提供已构建的本地应用。模板里的路径占位符会由 `plutil` 写入实际路径，空格、中文和特殊字符会按原样保留。

```bash
out="$(mktemp -d)"
./scripts/install-quick-action.sh --output-dir "$out" "$HOME/Applications/WebM 转 MP4.app"
plutil -lint "$out/转成 MP4.workflow/Contents/"{Info.plist,document.wflow}
plutil -extract actions.0.action.ActionParameters.appPath raw -o - "$out/转成 MP4.workflow/Contents/document.wflow"
```

## 移除

在访达按 ⌘⇧G，前往 `~/Library/Services`，确认后将本项目的 `转成 MP4.workflow` 移至废纸篓。此操作不会移除应用或其自带的 Finder 扩展。
