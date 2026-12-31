import SwiftUI
import AppKit

private let blue = Color(red: 0.16, green: 0.39, blue: 0.92)
private let aqua = Color(red: 0.05, green: 0.71, blue: 0.79)

struct ConverterView: View {
    @ObservedObject var queue: BatchQueue
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 14) {
            if !queue.message.isEmpty {
                HStack {
                    Image(systemName: "info.circle.fill").foregroundStyle(.blue)
                    Text(queue.message).font(.callout)
                    Spacer()
                    Button(action: { queue.message = "" }) { Image(systemName: "xmark") }
                        .buttonStyle(.plain).accessibilityLabel(Text("关闭提示"))
                }
            }
            if queue.entries.isEmpty { welcome } else { batch }
            options
        }
        .padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay {
            if queue.dragging {
                ZStack {
                    RoundedRectangle(cornerRadius: 19).fill(.regularMaterial)
                    RoundedRectangle(cornerRadius: 19).strokeBorder(blue, style: StrokeStyle(lineWidth: 2, dash: [8, 5]))
                    VStack(spacing: 16) {
                        Image(systemName: "tray.and.arrow.down.fill").font(.system(size: 46)).foregroundStyle(blue)
                        Text("松开以开始转换").font(.title2.bold())
                    }
                }.padding(10).allowsHitTesting(false)
            }
        }
    }

    private var welcome: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().interpolation(.high).frame(width: 94, height: 94)
                .shadow(color: blue.opacity(0.12), radius: 12, y: 7)
            Text("将 WebM 文件拖到这里")
                .font(.system(size: 24, weight: .semibold)).padding(.top, 14)
            Text("支持批量拖入，松开后自动开始转换")
                .font(.system(size: 14)).foregroundStyle(.secondary).padding(.top, 8)
            Button(action: queue.chooseFiles) {
                Label("选择文件…", systemImage: "plus").frame(minWidth: 112)
            }
            .buttonStyle(.borderedProminent).controlSize(.large).tint(blue)
            .padding(.top, 24).keyboardShortcut(.defaultAction)
            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 18)
                .fill(LinearGradient(colors: [blue.opacity(0.07), aqua.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .background(.background.opacity(scheme == .dark ? 0.35 : 0.74), in: RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18)
                    .strokeBorder(blue.opacity(0.43), style: StrokeStyle(lineWidth: 1.4, lineCap: .round, dash: [6, 6])))
        }
    }

    private var summary: String {
        var parts = [String(format: tr("已完成 %d 项"), queue.done)]
        if queue.pending > 0 { parts.append(String(format: tr("剩余 %d 项"), queue.pending)) }
        if queue.failed > 0 { parts.append(String(format: tr("失败 %d 项"), queue.failed)) }
        if queue.cancelled > 0 { parts.append(String(format: tr("已取消 %d 项"), queue.cancelled)) }
        return parts.joined(separator: "  ·  ")
    }

    private var batch: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(queue.busy ? tr("正在转换") : tr("转换结束")).font(.title2.bold())
                    Text(summary).font(.callout).foregroundStyle(.secondary).monospacedDigit()
                }
                Spacer()
                if queue.busy {
                    Button("全部取消") { queue.cancelAll() }
                } else {
                    Button("清空列表") { queue.clearFinished() }.help("只移除记录，不删除文件")
                }
                Button(action: queue.chooseFiles) { Label("添加文件", systemImage: "plus") }
                    .buttonStyle(.borderedProminent).tint(blue)
            }.controlSize(.large)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(queue.entries) { entry in
                            QueueRow(item: entry, queue: queue).id(entry.id)
                            if entry.id != queue.entries.last?.id { Divider().padding(.leading, 66) }
                        }
                    }
                }
                .onChange(of: queue.entries.first(where: { $0.phase == .active })?.id) { id in
                    if let id { proxy.scrollTo(id) }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background, in: RoundedRectangle(cornerRadius: 14))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.09)))
            }
        }
    }

    private var options: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "rectangle.portrait.rotate").font(.system(size: 18)).foregroundStyle(.secondary).frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text("输出画布").fontWeight(.medium)
                    Text("横竖屏切换时等比缩放，空白处补黑边").font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Picker("输出画布", selection: $queue.mode) {
                    ForEach(CanvasMode.allCases, id: \.rawValue) { mode in
                        Text(mode.title).tag(mode)
                    }
                }.labelsHidden().frame(width: 180).disabled(queue.busy)
            }
            Divider()
            HStack(spacing: 12) {
                Image(systemName: "folder").font(.system(size: 17)).foregroundStyle(.secondary).frame(width: 24)
                VStack(alignment: .leading, spacing: 3) {
                    Text("保存位置").fontWeight(.medium)
                    Text("保留原文件，同名 MP4 自动编号").font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button("与源文件相同") { queue.folder = nil }
                    Divider()
                    Button("选择文件夹…") { queue.chooseFolder() }
                } label: {
                    Text(queue.folder?.lastPathComponent ?? tr("与源文件相同")).lineLimit(1).truncationMode(.middle)
                }.frame(width: 180).disabled(queue.busy).help(queue.folder?.path ?? tr("与源文件相同"))
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(.background.opacity(0.8), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.08)))
    }
}

private struct QueueRow: View {
    let item: Entry
    let queue: BatchQueue

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 9).fill(blue.opacity(0.10)).frame(width: 38, height: 42)
                .overlay(Image(systemName: "film").font(.system(size: 19, weight: .medium)).foregroundStyle(.blue))
            VStack(alignment: .leading, spacing: 6) {
                Text(item.source.lastPathComponent).fontWeight(.medium).lineLimit(1).truncationMode(.middle).help(item.source.path)
                if item.phase == .active {
                    HStack(spacing: 12) {
                        if let p = item.progress {
                            ProgressView(value: p).progressViewStyle(.linear).tint(blue)
                            Text("\(Int(p * 100))%").monospacedDigit().font(.callout)
                        } else {
                            ProgressView().progressViewStyle(.linear).frame(maxWidth: 160)
                            Text("处理中…").font(.callout)
                        }
                        Text(item.dimensions).font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    status.font(.callout).lineLimit(1).truncationMode(.middle)
                }
            }
            Spacer(minLength: 0)
            actions
        }.padding(.horizontal, 16).frame(height: 72)
    }

    @ViewBuilder private var status: some View {
        switch item.phase {
        case .done:
            HStack(spacing: 5) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text(item.output?.lastPathComponent ?? "").help(item.output?.path ?? "")
                Text("·  " + item.dimensions)
            }.foregroundStyle(.secondary)
        case .waiting: Text("等待中").foregroundStyle(.secondary)
        case .stopping: Text("正在取消…").foregroundStyle(.secondary)
        case .cancelled: Text("已取消").foregroundStyle(.secondary)
        case .failed:
            Text(item.error.components(separatedBy: "\n").first ?? item.error).foregroundStyle(.red).help(item.error)
        case .active: EmptyView()
        }
    }

    @ViewBuilder private var actions: some View {
        switch item.phase {
        case .done:
            if let url = item.output {
                Button { NSWorkspace.shared.open(url) } label: { Image(systemName: "play.fill") }
                    .buttonStyle(.borderless).help("播放 MP4").accessibilityLabel(Text("播放 MP4"))
                Button { NSWorkspace.shared.activateFileViewerSelecting([url]) } label: { Image(systemName: "folder") }
                    .buttonStyle(.borderless).help("在访达中显示").accessibilityLabel(Text("在访达中显示"))
            }
        case .waiting, .active:
            Button { queue.cancel(item.id) } label: { Image(systemName: "xmark.circle") }
                .buttonStyle(.borderless).help("取消").accessibilityLabel(Text("取消"))
        case .failed, .cancelled:
            if item.phase == .failed {
                Button("详情") { queue.showError(item) }.buttonStyle(.borderless)
            }
            Button("重试") { queue.retry(item) }
        case .stopping: EmptyView()
        }
    }
}
