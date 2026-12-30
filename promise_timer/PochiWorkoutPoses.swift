import Foundation

/// Exercise frames made only of things a dog does by itself: dropping the
/// haunches, lowering the chest, stretching tall and lifting a paw. Pochi
/// stays on its paws; there are no upright or human-like poses.
enum PochiWorkoutPoses {
    typealias Pixel = [UInt8]
    static let first = 60, count = 24
    private static let clear: Pixel = [0, 0, 0, 0]

    static func draw(_ stand: [Pixel], breed: PochiBreed, pose: Int) -> [Pixel] {
        switch PochiPose(rawValue: pose) {
        case .squatStand: return lowered(stand, breed, front: 0, rear: 0)
        case .squatHalf: return lowered(stand, breed, front: 0, rear: 2)
        case .squatDeep: return lowered(stand, breed, front: 0, rear: 4)
        case .calfDown: return lowered(stand, breed, front: 1, rear: 1)
        case .calfHalf: return lowered(stand, breed, front: 0, rear: 0)
        case .calfUp: return lowered(stand, breed, front: -2, rear: -2)
        case .pushupTop: return lowered(stand, breed, front: 0, rear: 1)
        case .pushupHalf: return lowered(stand, breed, front: 2, rear: 2)
        case .pushupFloor: return lowered(stand, breed, front: breed == .pomeranian ? 3 : 4, rear: 3)
        case .pawDown: return lowered(stand, breed, front: 1, rear: 1)
        case .pawHalf: return pawLift(stand, breed, height: 0)
        case .pawUp: return pawLift(stand, breed, height: 2)
        // Lying on the belly, then propping the chest up.
        case .chestDown: return lowered(stand, breed, front: lying(breed), rear: 4)
        case .chestHalf: return lowered(stand, breed, front: 2, rear: 4)
        case .chestUp: return lowered(stand, breed, front: -1, rear: 4)
        // Still lying: one forepaw slides forward, then a hind leg flops back.
        case .reachFront: return frontReach(lowered(stand, breed, front: lying(breed), rear: 4), breed)
        case .reachBack: return hindReach(lowered(stand, breed, front: lying(breed), rear: 4), breed, tall: false)
        // The bow a dog makes to invite play.
        case .bowHalf: return lowered(stand, breed, front: 2, rear: 0)
        case .bowDeep: return lowered(stand, breed, front: lying(breed), rear: -2)
        // The stretch after a nap, one hind leg trailing behind.
        case .hindHalf: return lowered(stand, breed, front: 1, rear: 0)
        case .hindBack: return hindReach(lowered(stand, breed, front: 1, rear: 0), breed, tall: true)
        // A step: one forepaw comes up, then the body sinks over planted paws.
        case .stepReady: return lowered(stand, breed, front: 0, rear: 0)
        case .stepOut: return pawLift(stand, breed, height: 0)
        case .stepLow: return lowered(stand, breed, front: 3, rear: 1)
        default: return stand
        }
    }

    /// Chest and hips move between planted paws; only the legs change length.
    private static func lowered(_ stand: [Pixel], _ breed: PochiBreed, front: Int, rear: Int) -> [Pixel] {
        var result = [Pixel](repeating: clear, count: 1024)
        let headLast = breed == .shiba ? 15 : 17, headEnd = breed == .shiba ? 18 : breed == .dalmatian ? 21 : 22
        func bodyShift(_ x: Int) -> Int {
            let along = min(1, max(0, Double(x - headLast) / Double(24 - headLast)))
            return Int((Double(front) * (1 - along) + Double(rear) * along).rounded())
        }
        // A curled tail rides on the hips in one piece instead of shearing.
        let tailEnd = breed == .shiba ? 14 : breed == .pomeranian ? 15 : -1, tailShift = rear
        for x in 0..<32 {
            let shift = bodyShift(x)
            var foot = 27
            for y in 28..<32 where stand[y*32+x][3] > 0 { foot = y }
            for y in 0..<32 {
                let source: Int
                if x <= headLast, y - front <= headEnd { source = y - front }
                else if y <= 21 + shift { source = y - shift }
                else if y > foot { source = y }
                else {
                    let scale = Double(foot - 21) / Double(max(1, foot - 21 - shift))
                    source = 21 + Int((Double(y - 21 - shift) * scale).rounded())
                }
                if x >= 20, source <= tailEnd { continue }
                if (0..<32).contains(source) { result[y*32+x] = stand[source*32+x] }
            }
            if x >= 20, tailEnd >= 0 { for y in 0...tailEnd where stand[y*32+x][3] > 0 && y + tailShift >= 0 {
                result[(y+tailShift)*32+x] = stand[y*32+x]
            } }
        }
        guard front != 0 || rear != 0 else { return result }
        // Squeezed legs can lose their edge; give the lower body its line back.
        let ink: Pixel = breed == .pomeranian ? [151,104,58,255] : [66,48,40,255]
        let shape = result
        for y in 23..<31 { for x in 1..<31 where shape[y*32+x][3] > 0 {
            if [y*32+x-1, y*32+x+1, (y+1)*32+x].contains(where: { shape[$0][3] == 0 }) { result[y*32+x] = ink }
        } }
        return result
    }

    private static func lying(_ breed: PochiBreed) -> Int { breed == .pomeranian ? 4 : 5 }

    private static func frontReach(_ body: [Pixel], _ breed: PochiBreed) -> [Pixel] {
        var result = body
        // Only a paw's length past the chest; any longer looks stretched.
        stamp(["..XXX", "XXOOO", "XWWOO", "XXXXX"], breed == .shiba ? 5 : 8, 24, breed, on: &result)
        return result
    }

    private static func hindReach(_ body: [Pixel], _ breed: PochiBreed, tall: Bool) -> [Pixel] {
        var result = body
        if tall {
            stamp(["OXX...", "OOOX..", "XOOOX.", ".XOOX.", "..XWWX", "...XXX"], 26, breed == .shiba ? 23 : 22, breed, on: &result)
        } else {
            stamp(["XXX...", "OOOXX.", "OOOWWX", "XXXXXX"], 26, breed == .shiba ? 25 : 24, breed, on: &result)
        }
        return result
    }

    private static func stamp(_ lines: [String], _ x: Int, _ y: Int, _ breed: PochiBreed, on result: inout [Pixel]) {
        let ink: Pixel = breed == .pomeranian ? [151,104,58,255] : [66,48,40,255]
        let fur: Pixel = breed == .dalmatian ? [251,244,220,255] : breed == .pomeranian ? [230,165,87,255] : [241,152,68,255]
        for (dy, line) in lines.enumerated() { for (dx, key) in line.enumerated() where key != "." {
            result[(y+dy)*32+x+dx] = key == "X" ? ink : key == "O" ? fur : [251,244,220,255]
        } }
    }

    /// Shaking hands: one forepaw comes up in front, the other three hold.
    private static func pawLift(_ stand: [Pixel], _ breed: PochiBreed, height: Int) -> [Pixel] {
        var result = stand
        func stamp(_ lines: [String], _ x: Int, _ y: Int) { Self.stamp(lines, x, y, breed, on: &result) }
        // Take away both forepaws, then draw the one that stays under the chest.
        let left = breed == .shiba ? 6 : 10, right = breed == .shiba ? 14 : 17
        let top = breed == .shiba ? 24 : 23
        for y in top..<29 { for x in left...right { result[y*32+x] = clear } }
        if breed == .shiba {
            stamp(["XXOOOXX", ".XOOOX.", "XWWWOX.", "XXXXXX."], 8, 24)
            stamp(height == 0 ? ["..XXX", "XXOOO", "XWWOO", "XXXXX"] : ["XXXXX", "XWWOO", "XWWOO", ".XXXX"], 4, 21 - height / 2)
        } else {
            stamp(["XXOOOXX", ".XOOOX.", ".XOOOX.", "XPPPOX.", "XXXXXX."], 11, 23)
            stamp(height == 0 ? ["...XXX", ".XXOOO", "XPPOOX", "XXXXX."] : ["XXXXXX", "XPPOOO", "XXXXXX"], 6, height == 0 ? 23 : 22)
        }
        return result
    }
}
