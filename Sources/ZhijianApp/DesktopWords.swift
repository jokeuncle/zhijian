import AppKit
import SwiftUI
import DictionaryCore

enum WordLayer: String, Codable, CaseIterable {
    case desktop, glimpse, floating
    var label: String {
        switch self {
        case .desktop: "只在桌面"
        case .glimpse: "短暂浮现"
        case .floating: "始终置顶"
        }
    }
}

struct DesktopOptions: Codable {
    var enabled = true
    var minutes = 30
    var count = 4
    var style = WordStyle.mixed
    var layer = WordLayer.glimpse
    var positions: [Int: CGPoint] = [:]
    var deck = DesktopDeck()
    var shuffledStyle: WordStyle?
    var batchStyle: WordStyle { style == .shuffle ? shuffledStyle ?? .sticker : style }

    mutating func shuffle() {
        let previous = shuffledStyle
        shuffledStyle = WordStyle.individual.filter { $0 != previous }.randomElement()
    }

    func frames(in screen: CGRect, total: Int) -> [CGRect] {
        let sizes = (0..<total).map { batchStyle.resolved(at: $0).size }
        let box = CGSize(width: sizes.map(\.width).max() ?? 0, height: sizes.map(\.height).max() ?? 0)
        let cells = DesktopLayout.frames(in: screen, count: total, cardSize: box)
        return zip(cells, sizes).map { cell, size in
            let scale = min(cell.width / box.width, cell.height / box.height)
            let w = floor(scale * size.width), h = floor(scale * size.height)
            return CGRect(x: round(cell.midX - w/2), y: round(cell.midY - h/2), width: w, height: h)
        }
    }
}

/// Lives for the lifetime of the app, independently of the reading window.
@MainActor
final class DesktopWords: NSObject, ObservableObject {
    @Published private(set) var options = DesktopOptions()
    @Published private(set) var message: String?
    @Published private(set) var loading = false
    @Published private(set) var ready = false

    var openReader: ((String) -> Void)?
    var nextChange: Date? { options.deck.deadline(minutes: options.minutes) }
    private var key = ""
    private var store: DictionaryStore?
    @Published private(set) var entries: [Entry] = []
    private var panels: [NSPanel] = []
    private var dismissed: Set<String> = []
    private var settings: NSWindow?
    private var refreshTask: Task<Void, Never>?
    private var lowerTask: Task<Void, Never>?
    private var reloadTask: Task<Void, Never>?
    private var dataVersion: Int?
    private var raised = false
    private var pendingRefresh = false

    func start(store: DictionaryStore, libraryID: String) {
        guard !ready else { return }
        self.store = store
        key = "desktop-words-v1." + libraryID
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode(DesktopOptions.self, from: data),
           DesktopDeck.counts.contains(saved.count), DesktopDeck.intervals.contains(saved.minutes) {
            options = saved
        }
        ready = true
        NotificationCenter.default.addObserver(self, selector: #selector(displayChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(woke),
            name: NSWorkspace.didWakeNotification, object: nil)
        if options.enabled { reload(newBatch: expired, announce: true) }
    }

    private var expired: Bool {
        guard let nextChange, let started = options.deck.started else { return true }
        return nextChange <= Date() || started > Date()
    }

    private func save() {
        if ready, let data = try? JSONEncoder().encode(options) { UserDefaults.standard.set(data, forKey: key) }
    }

    func setEnabled(_ enabled: Bool) {
        options.enabled = enabled
        save()
        if enabled {
            dismissed.removeAll()
            reload(newBatch: expired, announce: true)
        } else {
            refreshTask?.cancel()
            reloadTask?.cancel()
            lowerTask?.cancel()
            loading = false
            message = nil
            entries.removeAll()
            panels.forEach { $0.orderOut(nil) }
            panels.removeAll()
        }
    }

    func setCount(_ count: Int) {
        options.count = count
        save()
        dismissed.removeAll()
        reload(newBatch: false, announce: true)
    }

    func setMinutes(_ minutes: Int) {
        options.minutes = minutes
        save()
        if expired { reload(newBatch: true) } else { schedule() }
    }

    func setStyle(_ style: WordStyle) {
        if style == .shuffle { options.shuffle() }
        options.style = style
        save()
        render()
        presentBatch()
    }

    func setLayer(_ layer: WordLayer) {
        options.layer = layer
        save()
        presentBatch()
    }

    func resetPositions() {
        options.positions.removeAll()
        save()
        render()
        presentBatch()
    }

    func drawNow() { reload(newBatch: true) }

    func libraryChanged() {
        guard ready, options.enabled else { return }
        guard !loading else { pendingRefresh = true; return }
        reload(newBatch: expired)
    }

    @objc private func displayChanged() { render() }
    @objc private func woke() { libraryChanged() }

    /// A low-frequency check also notices CLI edits when the last reader window is closed.
    private func schedule() {
        refreshTask?.cancel()
        guard options.enabled, let store else { return }
        let delay = message == nil ? min(20, max(0.1, nextChange?.timeIntervalSinceNow ?? 20)) : 20
        refreshTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            guard let self, !Task.isCancelled else { return }
            if expired { drawNow(); return }
            let version = await Task.detached(priority: .utility) { try? store.dataVersion() }.value
            guard !Task.isCancelled else { return }
            if dataVersion != version || message != nil { libraryChanged() }
            else { schedule() }
        }
    }

    private func reload(newBatch: Bool, announce: Bool = false) {
        guard let store, options.enabled else { return }
        reloadTask?.cancel()
        refreshTask?.cancel()
        pendingRefresh = false
        loading = true
        let deck = options.deck, count = options.count
        reloadTask = Task { [weak self] in
            do {
                let (version, batch) = try await Task.detached(priority: .utility) {
                    let version = try store.dataVersion()
                    return (version, try store.desktopBatch(deck: deck, count: count, retaining: !newBatch))
                }.value
                guard let self, !Task.isCancelled else { return }
                dataVersion = version
                let wasEmpty = entries.isEmpty
                if newBatch && options.style == .shuffle { options.shuffle() }
                options.deck = batch.deck
                save()
                loading = false
                message = nil
                if newBatch { dismissed.removeAll() }
                if entries != batch.entries || newBatch || announce {
                    entries = batch.entries
                    render()
                    if newBatch || announce || wasEmpty { presentBatch() }
                }
                if pendingRefresh { libraryChanged() } else { schedule() }
            } catch {
                guard let self, !Task.isCancelled else { return }
                loading = false
                message = "暂时无法读取词库，稍后自动重试。"
                schedule()
            }
        }
    }

    private func toggleRequest(_ id: String) {
        guard !loading else { return }
        options.deck.toggleRequest(id)
        save()
        render()
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.title = "知间 · 桌面拾词"
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.isExcludedFromWindowsMenu = true
        panel.animationBehavior = .none
        return panel
    }

    private func render() {
        guard options.enabled, let screen = NSScreen.screens.first else { return }
        let frames = options.frames(in: screen.visibleFrame, total: entries.count)
        while panels.count > frames.count { panels.removeLast().orderOut(nil) }
        while panels.count < frames.count { panels.append(makePanel()) }
        for (index, frame) in frames.enumerated() {
            let entry = entries[index], panel = panels[index]
            if dismissed.contains(entry.id) { panel.orderOut(nil); continue }
            let style = options.batchStyle.resolved(at: index)
            let card = DesktopWordCard(
                entry: entry, style: style,
                recall: options.deck.recall.contains(entry.id), requested: options.deck.requested.contains(entry.id),
                onRequest: { [weak self] in self?.toggleRequest(entry.id) },
                onOpen: { [weak self] in
                    self?.lower()
                    self?.settings?.orderOut(nil)
                    self?.openReader?(entry.id)
                },
                onSettings: { [weak self] in self?.showSettings() },
                onDismiss: { [weak self, weak panel] in
                    self?.dismissed.insert(entry.id)
                    panel?.orderOut(nil)
                },
                onDrag: { [weak self] window in
                    self?.options.positions[index] = window.frame.origin
                    self?.save()
                })
            let root = AnyView(card.id(entry.id + String(describing: options.deck.started))
                .scaleEffect(frame.width / style.size.width)
                .frame(width: frame.width, height: frame.height))
            if let host = panel.contentView as? NSHostingView<AnyView> {
                host.rootView = root
            } else {
                let host = NSHostingView(rootView: root)
                host.sizingOptions = []
                panel.contentView = host
            }
            var target = frame
            if let origin = options.positions[index] {
                let moved = CGRect(origin: origin, size: frame.size)
                if NSScreen.screens.contains(where: { $0.visibleFrame.contains(moved) }) { target = moved }
            }
            panel.setFrame(target, display: true)
            panel.level = raised ? .floating : Self.behindWindows
            panel.orderFrontRegardless()
        }
    }

    private static let behindWindows = NSWindow.Level(rawValue: NSWindow.Level.normal.rawValue - 1)

    private func presentBatch() {
        if options.layer == .desktop { lower() }
        else { showCards() }
    }

    func showCards() {
        guard options.enabled else { return }
        if !dismissed.isEmpty { dismissed.removeAll(); render() }
        lowerTask?.cancel()
        raised = true
        for panel in panels { panel.level = .floating; panel.orderFrontRegardless() }
        if options.layer != .floating {
            lowerTask = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
                self?.lower()
            }
        }
    }

    func lower() {
        lowerTask?.cancel()
        raised = false
        for panel in panels { panel.level = Self.behindWindows }
    }

    func showSettings() {
        if settings == nil {
            let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable],
                                  backing: .buffered, defer: false)
            window.title = "桌面拾词"
            window.isReleasedWhenClosed = false
            window.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
            let content = NSHostingView(rootView: DesktopWordSettings(words: self))
            window.contentView = content
            window.setContentSize(content.fittingSize)
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }
}
