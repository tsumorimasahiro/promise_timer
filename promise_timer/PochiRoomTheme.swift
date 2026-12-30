import CoreGraphics
import Foundation

/// Places Pochi can go. One opens with every week of recorded days, and an
/// opened place never closes again.
enum PochiRoomTheme: String, CaseIterable, Identifiable {
    case home, snow, sakura, beach, summer, autumn, camp, moon
    static let key = "roomTheme"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: return "いつもの部屋"
        case .snow: return "雪"
        case .sakura: return "桜"
        case .beach: return "南国"
        case .summer: return "ひまわり"
        case .autumn: return "紅葉"
        case .camp: return "キャンプ"
        case .moon: return "月"
        }
    }
    var requiredDays: Int { Self.allCases.firstIndex(of: self)! * 7 }
    func isOpen(days: Int, unlocked: Bool = false) -> Bool { unlocked || days >= requiredDays }

    /// The next place to look forward to, or nil when every place is open.
    static func next(days: Int) -> Self? { allCases.first { days < $0.requiredDays } }

    /// The place to show; a saved choice that isn't open falls back to home.
    static func current(saved: String, days: Int, unlocked: Bool = false) -> Self {
        guard let theme = Self(rawValue: saved), theme.isOpen(days: days, unlocked: unlocked) else { return .home }
        return theme
    }

    var scenery: PochiScenery? {
        switch self {
        case .home: return nil
        case .snow: return .snow
        case .sakura: return .sakura
        case .beach: return .beach
        case .summer: return .summer
        case .autumn: return .autumn
        case .camp: return .camp
        case .moon: return .moon
        }
    }
    /// Trees and flowers can stand on both sides of a very wide view.
    var hasTwin: Bool { self != .camp && self != .moon }
    /// Sand and snow are soft enough to dig.
    var canDig: Bool { self == .beach || self == .snow }
    func hasDarkSky(_ light: PochiDaylight) -> Bool {
        self == .camp || self == .moon || (self != .home && light == .night)
    }
}

enum PochiDaylight: Int, CaseIterable {
    case day, twilight, night
    static func at(hour: Int) -> Self {
        if hour >= 20 || hour < 6 { return .night }
        return hour < 8 || hour >= 18 ? .twilight : .day
    }
}

/// One 60x80 picture, enlarged 4x like the dog: the land and sky, one tall
/// thing behind the dog and small things in front.
struct PochiScenery {
    struct Tall {
        let x, y: Int
        /// Rows from `joint` may be taken out, up to `cut`, `step` at a time.
        let joint, cut, step: Int
        let leans: Bool
        let art: [String]
    }
    struct Small {
        let x, y: Int
        let art: [String]
    }
    static let width = 60, height = 80
    let map: [String]
    let tall: Tall
    let small: [Small]
    let falling: [String]
    let colors: [Character: [UInt32]]

    /// `top` and `side` are the rows and columns hidden at each edge when the
    /// room fills a shorter or narrower view; everything moves in to stay whole.
    /// `columns` widens the land for Home, which is wider than the picture.
    func image(_ light: PochiDaylight, second: Bool = false, top: Int = 0, side: Int = 0,
               columns: Int = width, twin: Bool = false) -> CGImage? {
        image(rows(second: second, top: top, side: side, columns: columns, twin: twin), light: light, second: second)
    }
    /// Sand or snow dug out by the paws: the hole, then the heap beside it.
    func hole(_ light: PochiDaylight, large: Bool) -> CGImage? {
        image(large ? ["...DDDDDDDD...", ".DDDDDDDDDDDD.", "DDDDDDDDDDDDDD", ".DDDDDDDDDDDD."]
                    : ["..DDDDDD..", "DDDDDDDDDD", ".DDDDDDDD."], light: light)
    }
    func heap(_ light: PochiDaylight, large: Bool) -> CGImage? {
        image(large ? ["...dd....", "..dddd...", ".dddDdd..", "ddDDdddDd"]
                    : ["..dd...", ".ddDdd."], light: light)
    }
    func grain(_ light: PochiDaylight) -> CGImage? { image(["D"], light: light) }
    func fallingPiece(_ light: PochiDaylight) -> CGImage? { falling.isEmpty ? nil : image(falling, light: light) }

    struct Window: Equatable {
        var top = 0, side = 0, columns = PochiScenery.width
    }
    /// The part of the picture a view shows of a scene that fills it. Both are in points;
    /// one art pixel is four scene points.
    static func window(view: CGSize, scene: CGSize) -> Window {
        guard view.width > 0, view.height > 0, scene.width > 0, scene.height > 0 else { return .init() }
        let zoom = max(view.width / scene.width, view.height / scene.height) * 4
        let across = view.width / zoom, down = view.height / zoom
        func edge(_ total: Int, _ length: CGFloat) -> Int {
            max(0, Int(((CGFloat(total) - length) / 2 - 0.05).rounded(.up)))
        }
        let wide = Int((across / 2 - 0.05).rounded(.up)) * 2
        return .init(top: min(edge(height, down), 22), side: min(edge(width, across), 8), columns: max(width, wide))
    }

    func rows(second: Bool = false, top: Int = 0, side: Int = 0,
              columns: Int = width, twin: Bool = false) -> [String] {
        let horizon = min(top, 14)
        let centre = (columns - Self.width) / 2, spread = min(centre, 12)
        // The sun, moon and hills keep to the left. Past the picture's right edge the
        // land folds back and forth over its plain right end, so the sky has only one of each.
        let left = min(centre, 8)
        func source(_ column: Int) -> Int {
            let x = column - left
            if x < 0 { return -1 - x }
            if x < Self.width { return x }
            let fold = (x - Self.width) % 40
            return fold < 20 ? 59 - fold : 20 + fold
        }
        var rows = (0..<Self.height).map { row -> [Character] in
            let line = Array(map[max(0, row - horizon)])
            return (0..<columns).map { line[source($0)] }
        }
        // The crescent sits too high to move with the hills; keep it whole just under the top edge.
        if horizon > 10, let crescent = colors.first(where: { $0.value[2] == 0xf1ead0 })?.key {
            for y in 0..<Self.height { for x in 0..<columns where rows[y][x] == crescent { rows[y][x] = rows[y][columns - 1] } }
            for (y, line) in map.prefix(20).enumerated() {
                for (x, key) in line.enumerated() where key == crescent { rows[y + top][x + left] = key }
            }
        }
        func place(_ art: [[Character]], x: Int, y: Int) {
            for (r, line) in art.enumerated() where rows.indices.contains(y + r) {
                for (c, key) in line.enumerated() where rows[y + r].indices.contains(x + c) {
                    // A moving piece shows what is behind it in the frame it leaves.
                    guard let shades = colors[key], shades[second && shades.count == 6 ? 3 : 0] != .max else { continue }
                    rows[y + r][x + c] = key
                }
            }
        }
        // Small things come first, so anything beside the tall one passes behind it.
        for item in small {
            if item.y < horizon + 30, horizon > 10 { continue }   // It would float on the hills.
            let wide = item.art[0].count, high = item.art.count
            let gap = min(5, Self.height - item.y - high)
            let y = min(item.y, Self.height - top - high - gap)
            // On very short views it would lie under the dog.
            if y < 58, item.y >= 58, item.x + wide > 20, item.x < 42 { continue }
            let x = item.x + wide / 2 < 20 ? item.x + side - spread : item.x + wide / 2 > 40 ? item.x - side + spread : item.x
            place(item.art.map(Array.init), x: x + centre, y: y)
        }
        // Moved down only as far as needed, and made shorter so its foot stays behind the dog.
        var art = tall.art.map(Array.init)
        let y = max(tall.y, top + min(tall.y, 3))
        let cut = min(y - tall.y, tall.cut) / tall.step * tall.step
        if cut > 0 {
            func edge(_ row: Int) -> Int { art[row].firstIndex { $0 != "." } ?? 0 }
            let lean = tall.leans ? max(0, edge(tall.joint + cut) - edge(tall.joint)) : 0
            let foot = art[(tall.joint + cut)...].map { Array($0.dropFirst(lean)) }
            art = Array(art[..<tall.joint]) + foot
        }
        if twin, centre >= 35 { place(art, x: (centre - art[0].count) / 2, y: y) }
        place(art, x: tall.x + centre + spread - side, y: y)
        return rows.map { String($0) }
    }

    private func image(_ rows: [String], light: PochiDaylight, second: Bool = false) -> CGImage? {
        let width = rows[0].count
        var bytes = [UInt8]()
        bytes.reserveCapacity(width * rows.count * 4)
        for row in rows { for key in row {
            guard let shades = colors[key] else { bytes += [0, 0, 0, 0]; continue }
            let rgb = shades[second && shades.count == 6 ? light.rawValue + 3 : light.rawValue]
            bytes += [UInt8(rgb >> 16 & 255), UInt8(rgb >> 8 & 255), UInt8(rgb & 255), 255]
        } }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: width, height: rows.count, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}
