import Foundation
import CoreGraphics

/// Only identifiers and timing live in preferences. Glancing at a word never rates it.
public struct DesktopDeck: Codable, Sendable {
    public static let counts = 2...6
    public static let intervals = [1, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180]

    private struct Exposure: Codable, Sendable {
        let id: String
        let visits: Int
        let revisit: Date
    }
    private var history: [Exposure] = [] // Oldest first, at most 180 distinct IDs.
    public private(set) var current: [String] = []
    public private(set) var recall: Set<String> = []
    public private(set) var requested: [String] = []
    public private(set) var started: Date?

    public init() {}

    public func deadline(minutes: Int, calendar: Calendar = .current) -> Date? {
        guard let started else { return nil }
        let next = started.addingTimeInterval(TimeInterval(minutes * 60))
        // Wake and relaunch should produce just one new batch even after several days.
        return min(next, calendar.dateInterval(of: .day, for: started)?.end ?? next)
    }

    public mutating func toggleRequest(_ id: String) {
        if requested.contains(id) { requested.removeAll { $0 == id } }
        else if current.contains(id) { requested.append(id) }
    }

    var recentIDs: [String] { history.map(\.id) }

    /// Preserve visible cards on resize/reload without counting another exposure.
    mutating func select(count: Int, retaining: Bool, eligible: Set<String>, new: [String],
                         due: [String], now: Date) {
        let keep = retaining ? Array(current.filter(eligible.contains).prefix(count)) : []
        var ids = keep
        func add(_ candidates: [String], limit: Int) {
            for id in candidates where ids.count < limit && !ids.contains(id) { ids.append(id) }
        }
        let past = history.filter { eligible.contains($0.id) }
        requested = requested.filter(eligible.contains)
        if !retaining {
            add(requested, limit: count)
            requested.removeAll { ids.contains($0) }
        }
        // Reserve a recall slot. Other slots prefer unseen terms, even if the whole
        // dictionary shows up as "due" in the regular review queue.
        let spaced = past.filter { $0.revisit <= now && !current.contains($0.id) }
        let review = due + spaced.map(\.id)
        if !retaining || keep.isEmpty { add(review, limit: 1) }
        add(new, limit: count)
        add(due, limit: count)
        add(past.map(\.id), limit: count)
        let repeated = Set(recentIDs + due)
        recall = recall.intersection(keep)
        for id in ids where !keep.contains(id) {
            if repeated.contains(id) { recall.insert(id) }
            let visits = (history.first { $0.id == id }?.visits ?? 0) + 1
            let hours = [1, 24, 72, 168][min(3, visits - 1)]
            history.removeAll { $0.id == id }
            history.append(Exposure(id: id, visits: visits, revisit: now.addingTimeInterval(Double(hours * 3600))))
        }
        // Never evict an ID still on screen when adding slots to a full history.
        while history.count > 180, let index = history.firstIndex(where: { !ids.contains($0.id) }) {
            history.remove(at: index)
        }
        current = ids
        if !retaining || started == nil { started = now }
    }
}

/// Panels use a staggered perimeter layout, with a smaller scale on compact displays.
public enum DesktopLayout {
    public static let cardSize = CGSize(width: 328, height: 224)

    public static func frames(in screen: CGRect, count: Int, cardSize: CGSize = cardSize) -> [CGRect] {
        guard count > 0, screen.width > 0, screen.height > 0 else { return [] }
        let landscape = screen.width / screen.height > 1.32
        let columns = count > 4 && landscape ? 3 : 2
        let rows = count <= 4 || landscape ? 2 : 3
        let gap: CGFloat = 16
        let scale = min(1, (screen.width / CGFloat(columns) - gap * 2) / cardSize.width,
                        (screen.height / CGFloat(rows) - gap * 2) / cardSize.height)
        let size = CGSize(width: floor(cardSize.width * scale), height: floor(cardSize.height * scale))
        let w = screen.width / CGFloat(columns), h = screen.height / CGFloat(rows)
        let slots = [(0,rows-1), (columns-1,0), (columns-1,rows-1), (0,0),
                     landscape ? (1,rows-1) : (0,1), landscape ? (1,0) : (1,1)]
        return slots.prefix(count).enumerated().map { index, slot in
            let x = CGFloat(slot.0) * w, y = CGFloat(slot.1) * h
            let dx = max(0, w - size.width - 2 * gap)
            let dy = max(0, h - size.height - 2 * gap)
            let tx: CGFloat = slot.0 == 0 ? 0.12 : (slot.0 == columns-1 ? 0.78 : 0.5)
            let ty: CGFloat = [0.84, 0.23, 0.39, 0.69, 0.8, 0.16][index]
            return CGRect(x: screen.minX + round(x + gap + dx * tx),
                          y: screen.minY + round(y + gap + dy * ty),
                          width: size.width, height: size.height)
        }
    }
}
