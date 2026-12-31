import AppKit
import SwiftUI
import DictionaryCore
import ReadingText

struct DesktopWordCard: View {
    let entry: Entry
    let style: WordStyle
    let recall: Bool
    let requested: Bool
    let onRequest: () -> Void
    let onOpen: () -> Void
    let onSettings: () -> Void
    let onDismiss: () -> Void
    let onDrag: (NSWindow) -> Void

    @State private var revealed = false
    @State private var analogy = false
    @State private var hovering = false

    private var hasAnalogy: Bool { !entry.content.analogy.prefix(300).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var seed: Int { entry.id.utf8.reduce(0) { ($0 * 31 + Int($1)) % 65521 } }

    var body: some View {
        Group {
            switch style {
            case .sticker, .vinyl, .fan: shapedCard
            default: rectangularCard
            }
        }
        .foregroundStyle(style.ink)
        .onHover { hovering = $0 }
        .task(id: entry.id) {
            guard recall else { return }
            do { try await Task.sleep(for: .seconds(7)) } catch { return }
            revealed = true
        }
    }

    private var rectangularCard: some View {
        let size = style.size
        return VStack(alignment: .leading, spacing: 0) {
            header.frame(height: 88)
                .overlay { DragHandle(didMove: onDrag).help("拖动词笺，位置会保留") }
                .overlay(alignment: .topTrailing) { close }
            explanation.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.horizontal, 19).padding(.top, 6).clipped()
            footer.padding(.horizontal, 18)
        }
        .frame(width: size.width, height: size.height)
        .background(style.paper)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(style.ink.opacity(0.16)))
    }

    @ViewBuilder private var close: some View {
        if hovering {
            Button(action: onDismiss) {
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
                    .frame(width: 23, height: 23).background(style.paper, in: Circle())
            }.buttonStyle(.plain).pointingHandCursor().help("收起这张，下一批再显示")
                .accessibilityLabel("收起这张").padding(6)
        }
    }

    private var shapedCard: some View {
        let sticker = style == .sticker, vinyl = style == .vinyl
        let width: CGFloat = sticker ? 273 : vinyl ? 197 : 225
        let top: CGFloat = sticker ? 30 : vinyl ? 66 : 33
        return ZStack(alignment: .top) {
            WordSilhouette(style: style, seed: seed)
            VStack(spacing: 3) {
                HStack(spacing: 5) {
                    Text(recall ? "重逢" : "初见").fontWeight(.bold)
                    Text("·")
                    Text(String(entry.content.category.prefix(24))).lineLimit(1)
                }.font(.system(size: 11)).foregroundStyle(style.accent)
                MathText(entry.title, font: titleFont(width: sticker ? 212 : width - 18))
                    .lineLimit(2).minimumScaleFactor(0.67).allowsTightening(true).multilineTextAlignment(.center)
                    .frame(height: 36)
            }
            .frame(width: sticker ? 212 : width - 18).rotationEffect(.degrees(sticker ? -3 : 0))
            .offset(x: sticker ? -30 : 0, y: top)
            DragHandle(didMove: onDrag).frame(width: width, height: top + 56)
                .help("拖动词笺，位置会保留")
            explanation.frame(width: width, height: vinyl ? 84 : 76, alignment: .top)
                .clipped().offset(y: top + 59)
            HStack(spacing: sticker ? 14 : 6) {
                action(requested ? "checkmark.circle.fill" : "arrow.clockwise", requested ? "已约下批" : "下批再见", onRequest)
                if hasAnalogy {
                    action(analogy ? "text.alignleft" : "lightbulb", analogy ? "看解释" : "看比喻") {
                        revealed = true; analogy.toggle()
                    }
                }
                action("book", "详读", onOpen)
                action("slider.horizontal.3", "桌面拾词设置", onSettings)
            }
            .foregroundStyle(style.accent)
            .offset(y: sticker ? 168 : vinyl ? 209 : 166)
            close.offset(x: sticker ? 143 : vinyl ? 93 : 112, y: sticker ? 51 : vinyl ? 58 : 54)
        }.frame(width: style.size.width, height: style.size.height)
    }

    private func titleFont(width: CGFloat) -> NSFont {
        let base = style.titleFont
        let length = (entry.title as NSString).size(withAttributes: [.font: base]).width
        guard length > width * 1.35 else { return base }
        return NSFontManager.shared.convert(base, toSize: 14)
    }

    private func action(_ symbol: String, _ title: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                if style == .sticker && title != "桌面拾词设置" { Text(title).font(.system(size: 12)) }
            }.font(.system(size: 14, weight: .medium))
                .frame(minWidth: 27, minHeight: 28).contentShape(Rectangle())
        }.buttonStyle(.plain).pointingHandCursor().help(title).accessibilityLabel(title)
    }

    private var radius: CGFloat { style == .print ? 6 : 16 }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 7) {
                Text(recall ? "重逢" : "初见")
                    .font(.system(size: 10, weight: .semibold)).tracking(1)
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .foregroundStyle(style.paper)
                    .background(style == .mountain ? Color(red: 0.69, green: 0.27, blue: 0.17) : style.accent,
                                in: RoundedRectangle(cornerRadius: style == .stars ? 10 : 3))
                Text(String(entry.content.category.prefix(32))).font(.system(size: 11, weight: .medium))
                    .foregroundStyle(style.ink.opacity(0.75)).lineLimit(1).truncationMode(.tail)
            }
            MathText(entry.title, font: titleFont(width: 201))
                .lineLimit(2).minimumScaleFactor(0.57).allowsTightening(true)
                .layoutPriority(1)
            if !entry.content.english.isEmpty && entry.content.english != entry.title {
                Text(String(entry.content.english.prefix(64))).font(.system(size: 11.5))
                    .lineLimit(1).foregroundStyle(style.accent)
            }
        }
        .padding(.leading, 19).padding(.trailing, 108).padding(.top, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(alignment: .topTrailing) {
            WordIllustration(style: style, seed: seed).frame(width: 119, height: 89)
        }
    }

    @ViewBuilder private var explanation: some View {
        if recall && !revealed {
            Button { revealed = true } label: {
                VStack(alignment: .leading, spacing: 10) {
                    Text(entry.content.kind == .comparison ? "它们最关键的区别是什么？" : "如果只说一句话，你会怎么解释？")
                        .font(.system(size: 15, weight: .medium))
                    Label("揭晓解释", systemImage: "eye").font(.system(size: 12)).foregroundStyle(style.accent)
                }.padding(.top, 9).frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain).pointingHandCursor()
        } else {
            let text = String((analogy ? entry.content.analogy : entry.summary).prefix(300))
            let compact = style == .vinyl || style == .fan
            MathText(text, font: .systemFont(ofSize: compact ? 13.5 : 14.5))
                .lineLimit(style == .vinyl ? 5 : 4).lineSpacing(compact ? 1 : 3)
                .minimumScaleFactor(0.9)
                .multilineTextAlignment(compact ? .center : .leading)
                .foregroundStyle(style.ink.opacity(0.94))
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            Button(action: onRequest) {
                Label(requested ? "已约下批" : "下批再见", systemImage: requested ? "checkmark" : "arrow.clockwise")
            }.help(requested ? "取消下批重现" : "下一批再出现一次，不改变复习记录")
            if hasAnalogy {
                Button(analogy ? "看解释" : "看比喻") { revealed = true; analogy.toggle() }
            }
            Spacer(minLength: 0)
            Button(action: onOpen) { Label("详读", systemImage: "book") }
                .help("在知间打开这个词条")
            Button(action: onSettings) {
                Image(systemName: "slider.horizontal.3").frame(width: 22, height: 26).contentShape(Rectangle())
            }.help("桌面拾词设置").accessibilityLabel("桌面拾词设置")
        }
        .font(.system(size: 12, weight: .medium)).buttonStyle(.plain).pointingHandCursor()
        .foregroundStyle(style.accent).frame(height: 42)
        .overlay(alignment: .top) { Rectangle().fill(style.ink.opacity(0.14)).frame(height: 1) }
    }
}

/// Keep the header draggable without asking the underlying app to give up keyboard focus.
private struct DragHandle: NSViewRepresentable {
    let didMove: (NSWindow) -> Void
    func makeNSView(context: Context) -> Handle { Handle() }
    func updateNSView(_ nsView: Handle, context: Context) { nsView.didMove = didMove }

    final class Handle: NSView {
        var didMove: ((NSWindow) -> Void)?
        private var offset: NSPoint = .zero
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
        override func mouseDown(with event: NSEvent) {
            offset = event.locationInWindow
        }
        override func mouseDragged(with event: NSEvent) {
            let mouse = NSEvent.mouseLocation
            window?.setFrameOrigin(NSPoint(x: mouse.x - offset.x, y: mouse.y - offset.y))
        }
        override func mouseUp(with event: NSEvent) {
            guard let window, let bounds = window.screen?.visibleFrame else { return }
            let frame = window.frame
            window.setFrameOrigin(NSPoint(x: max(bounds.minX, min(frame.minX, bounds.maxX - frame.width)),
                                         y: max(bounds.minY, min(frame.minY, bounds.maxY - frame.height))))
            didMove?(window)
        }
    }
}
