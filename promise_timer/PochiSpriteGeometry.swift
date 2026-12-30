import Foundation
import CoreGraphics

/// Every feature is painted into one local head layer and moved once.
/// Blink and gaze must never use independent screen-space coordinates.
struct PochiFaceLayout {
    let origin: CGPoint
    let eyes: [CGPoint]

    func point(x: Int, y: Int) -> CGPoint { CGPoint(x:origin.x+CGFloat(x), y:origin.y+CGFloat(y)) }
    var eyePoints: [CGPoint] { eyes.map { point(x:Int($0.x),y:Int($0.y)) } }
}

enum PochiSpriteGeometry {
    static let resting: Set<Int> = [6,16,19,30]
    static let seated: Set<Int> = [7,17,18,26,27]
    /// Every breed sits to face the user. These heads are drawn, not sheared,
    /// so the eyes are absolute frame positions (top left of each eye).
    private static func frontEyes(_ breed: PochiBreed, frame index: Int) -> [CGPoint]? {
        let eyes: [Int: [(Int,Int)]]
        switch breed {
        case .shiba: eyes = [12:[(11,15),(18,15)], 14:[(10,16),(17,14)], 29:[(12,14),(19,16)]]
        case .dalmatian: eyes = [12:[(12,13),(17,13)], 14:[(11,14),(16,13)], 29:[(13,13),(18,14)]]
        case .pomeranian: eyes = [12:[(11,12),(18,12)], 14:[(10,13),(17,11)], 29:[(12,11),(19,13)]]
        }
        return eyes[index == 13 ? 12 : index]?.map { CGPoint(x:$0.0,y:$0.1) }
    }
    static func headDrop(_ index: Int) -> Int {
        [4:2,5:4,22:3,23:4,15:2,24:2,25:2,27:1,20:2,21:4,31:2][index,default:0]
    }
    static func face(_ breed: PochiBreed, frame index: Int) -> PochiFaceLayout? {
        // Glances and half tilts are drawn whole; the Shiba's resting face is part of the source art.
        if index >= 32 || (breed == .shiba && resting.contains(index)) { return nil }
        if let eyes = frontEyes(breed,frame:index) { return PochiFaceLayout(origin:.zero,eyes:eyes) }
        let bow = [20,21].contains(index)
        if breed == .shiba {
            return PochiFaceLayout(origin:CGPoint(x:bow ? 1 : 2,y:6+headDrop(index)),eyes:[CGPoint(x:4,y:7)])
        }
        let y = resting.contains(index) ? (breed == .pomeranian ? 12 : 14) : 7
        return PochiFaceLayout(origin:CGPoint(x:bow ? 0 : 1,y:y+headDrop(index)),eyes:[breed == .dalmatian ? CGPoint(x:5,y:5) : CGPoint(x:5,y:6)])
    }
    static func bodyY(_ index: Int) -> Int {
        (resting.contains(index) ? 21 : seated.contains(index) ? 17 : 16) - (index == 19 ? 1 : 0)
    }
    static func tailRoot(_ breed: PochiBreed, frame index: Int) -> CGPoint? {
        if [12,13,14,29,36,37].contains(index) {
            switch breed {
            case .shiba: return CGPoint(x:22,y:23)
            case .dalmatian: return CGPoint(x:22,y:21)
            case .pomeranian: return CGPoint(x:24,y:23)
            }
        }
        if breed == .shiba {
            if resting.contains(index) { return nil } // Curled-up source has no separate tail layer.
            let crouched = [15,24,25,31].contains(index)
            return CGPoint(x:24,y:seated.contains(index) ? 21 : crouched ? 19 : 18)
        }
        if seated.contains(index) { return breed == .dalmatian ? CGPoint(x:26,y:24) : CGPoint(x:26,y:23) }
        return CGPoint(x:breed == .dalmatian ? 27 : 25,y:bodyY(index)+3)
    }
}
