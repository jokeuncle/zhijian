import SwiftUI
import DictionaryCore

struct DesktopWordMenu: View {
    @ObservedObject var words: DesktopWords
    var body: some View {
        if words.options.enabled {
            if let next = words.nextChange {
                Text("下次换批  \(next.formatted(date: .omitted, time: .shortened))")
            }
            Button("浮到前面", action: words.showCards)
            Button("退回桌面", action: words.lower)
            Button("换一批", action: words.drawNow).disabled(words.loading)
        }
        Toggle("开启桌面拾词", isOn: Binding(get: { words.options.enabled }, set: words.setEnabled))
            .disabled(!words.ready)
        Divider()
        Button("桌面拾词设置…", action: words.showSettings)
    }
}

struct DesktopWordSettings: View {
    @ObservedObject var words: DesktopWords
    private var options: DesktopOptions { words.options }

    var body: some View {
        HStack(spacing: 0) {
            preview.frame(width: 348)
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text("词笺样式").font(.system(size: 15, weight: .semibold))
                    Spacer()
                    Toggle("开启桌面拾词", isOn: Binding(get: { options.enabled }, set: words.setEnabled))
                        .font(.system(size: 12)).toggleStyle(.switch).controlSize(.small).disabled(!words.ready)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 11), count: 4), spacing: 13) {
                    ForEach(WordStyle.allCases, id: \.self) { style in choice(style) }
                }
                Divider()
                HStack {
                    Text("每批词条")
                    Spacer()
                    HStack(spacing: 6) {
                        ForEach(DesktopDeck.counts, id: \.self) { count in
                            option("\(count) 条", selected: options.count == count, width: 55) { words.setCount(count) }
                        }
                    }
                }
                HStack {
                    Text("换批间隔")
                    Spacer()
                    Menu {
                        ForEach(DesktopDeck.intervals, id: \.self) { minutes in
                            Button {
                                words.setMinutes(minutes)
                            } label: {
                                if options.minutes == minutes { Label("\(minutes) 分钟", systemImage: "checkmark") }
                                else { Text("\(minutes) 分钟") }
                            }
                        }
                    } label: {
                        Label("每 \(options.minutes) 分钟", systemImage: "clock")
                    }.menuStyle(.borderlessButton).menuIndicator(.visible)
                        .padding(.horizontal, 12).frame(width: 299, height: 31)
                        .background(Palette.sidebar, in: RoundedRectangle(cornerRadius: 8))
                        .pointingHandCursor().accessibilityLabel("换批间隔")
                }
                HStack {
                    Text("显示方式")
                    Spacer()
                    HStack(spacing: 7) {
                        ForEach(WordLayer.allCases, id: \.self) { layer in
                            option(layer.label, selected: options.layer == layer, width: 95) { words.setLayer(layer) }
                        }
                    }
                }
                Text(layerDescription).font(.system(size: 12)).foregroundStyle(Palette.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Spacer(minLength: 0)
                Divider()
                HStack {
                    Button("恢复位置", action: words.resetPositions).disabled(options.positions.isEmpty)
                    Spacer()
                    Button("浮到前面", action: words.showCards).disabled(!options.enabled)
                    Button("换一批", action: words.drawNow).buttonStyle(MossButtonStyle())
                        .disabled(words.loading || !options.enabled)
                }
            }.padding(26).font(.system(size: 13, weight: .medium))
        }
        .frame(width: 804, height: 570).background(Palette.paper)
        .foregroundStyle(Palette.ink).tint(Palette.accent)
    }

    private func option(_ text: String, selected: Bool, width: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).font(.system(size: 12, weight: selected ? .semibold : .medium)).frame(width: width, height: 31)
                .foregroundStyle(selected ? Palette.onAccent : Palette.ink)
                .background(selected ? Palette.accent : Palette.sidebar, in: RoundedRectangle(cornerRadius: 8))
        }.buttonStyle(.plain).pointingHandCursor().accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("桌面拾词").font(.custom("Songti SC", size: 32)).padding(.bottom, 8)
            HStack(spacing: 7) {
                Circle().fill(Color(hex: 0xEBCE83)).frame(width: 6, height: 6)
                if !options.enabled { Text("已暂停") }
                else if let message = words.message { Text(message) }
                else if let next = words.nextChange {
                    Text("\(words.entries.count) 条   ·   下次换批 \(next.formatted(date: .omitted, time: .shortened))")
                        .monospacedDigit()
                }
            }.font(.system(size: 12)).foregroundStyle(.white.opacity(0.84))
            GeometryReader { proxy in
                let bounds = proxy.size
                let scene = CGRect(origin: .zero, size: CGSize(width: bounds.width * 2.7, height: bounds.height * 2.7))
                let frames = options.frames(in: scene, total: words.entries.count)
                if words.entries.isEmpty {
                    VStack(spacing: 12) {
                        thumbnail(options.batchStyle, width: 130)
                        Text(options.enabled ? "暂无可展示的词条" : "开启后在桌面显示词笺")
                    }.font(.system(size: 13)).frame(width: bounds.width, height: bounds.height)
                } else {
                    ForEach(Array(words.entries.enumerated()), id: \.element.id) { index, entry in
                        let style = options.batchStyle.resolved(at: index)
                        let frame = frames[index]
                        DesktopWordCard(entry: entry, style: style, recall: false, requested: false,
                                        onRequest: {}, onOpen: {}, onSettings: {}, onDismiss: {}, onDrag: { _ in })
                            .fixedSize().shadow(color: .black.opacity(0.32), radius: 10, y: 7)
                            .scaleEffect(frame.width / style.size.width / 2.7)
                            .position(x: frame.midX / 2.7, y: bounds.height - frame.midY / 2.7)
                    }
                }
            }.padding(.horizontal, -15).padding(.vertical, 10).allowsHitTesting(false).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 9) {
                Label("拖动词名就能摆放，换批后保留位置。", systemImage: "hand.draw")
                Label("点回环箭头，下批再遇见这个词。", systemImage: "arrow.clockwise")
                Label("重逢时先回想，7 秒后自动揭晓。", systemImage: "eye")
            }.font(.system(size: 12)).foregroundStyle(.white.opacity(0.88))
        }
        .padding(25).foregroundStyle(.white)
        .background {
            Canvas { c, size in
                let rect = CGRect(origin: .zero, size: size)
                c.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(hex: 0x203C3C), Color(hex: 0x376859)]),
                                                        startPoint: .zero, endPoint: CGPoint(x: size.width, y: size.height)))
                for i in 0..<22 {
                    var p = Path()
                    p.move(to: CGPoint(x: -10, y: 300 + CGFloat(i * 7)))
                    p.addCurve(to: CGPoint(x: 390, y: 55 + CGFloat(i * 14)),
                               control1: CGPoint(x: 176, y: 485 + CGFloat(i * 9)),
                               control2: CGPoint(x: 166, y: 7 + CGFloat(i * 12)))
                    c.stroke(p, with: .color(.white.opacity(0.09)), lineWidth: 0.8)
                }
            }
        }
    }

    private var layerDescription: String {
        switch options.layer {
        case .desktop: "留在普通窗口后面，随时从菜单栏唤出。"
        case .glimpse: "换批时浮现 15 秒，随后退回桌面。"
        case .floating: "停留在普通窗口上方，可从菜单栏退回桌面。"
        }
    }

    @ViewBuilder private func thumbnail(_ style: WordStyle, width: CGFloat) -> some View {
        switch style {
        case .sticker, .vinyl, .fan:
            let scale = width / max(style.size.width, style.size.height * 1.38)
            ZStack {
                WordSilhouette(style: style, seed: 21)
                Text(style == .vinyl ? "SIDE A" : style == .fan ? "知  間" : "Aa")
                    .font(style == .fan ? .custom("Songti SC", size: 58) : .system(size: style == .sticker ? 98 : 39, weight: .heavy))
                    .foregroundStyle(style.ink).offset(y: style == .fan ? -38 : 0)
            }.frame(width: style.size.width, height: style.size.height)
                .scaleEffect(scale).frame(width: width, height: width * 0.73)
        case .mixed:
            ZStack {
                ForEach(0..<3) { i in
                    thumbnailPart(i, width: width)
                }
            }
        case .shuffle:
            Image(systemName: "shuffle").font(.system(size: 26, weight: .medium)).foregroundStyle(Palette.accent)
        default:
            WordIllustration(style: style, seed: 17)
                .frame(width: width * 0.9, height: width * 0.63).background(style.paper)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }

    private func thumbnailPart(_ i: Int, width: CGFloat) -> some View {
        let style = WordStyle.individual[i]
        return WordSilhouette(style: style, seed: 21)
            .frame(width: width * 0.56, height: width * 0.56 * style.size.height / style.size.width)
            .rotationEffect(.degrees(Double(i-1) * 15))
            .offset(x: CGFloat(i-1) * width * 0.21, y: i == 1 ? -6 : 6)
    }

    private func choice(_ style: WordStyle) -> some View {
        let selected = options.style == style
        return Button { words.setStyle(style) } label: {
            VStack(spacing: 5) {
                thumbnail(style, width: 75)
                    .frame(maxWidth: .infinity).frame(height: 64)
                    .background(selected ? Palette.selection : Palette.note, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(selected ? Palette.accent : .clear, lineWidth: 2))
                Text(style.label).font(.system(size: 11.5, weight: selected ? .bold : .regular))
                    .foregroundStyle(selected ? Palette.accent : Palette.secondary)
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).pointingHandCursor().accessibilityAddTraits(selected ? .isSelected : [])
    }
}
