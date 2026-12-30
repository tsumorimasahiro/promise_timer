import Foundation
import CoreGraphics

/// Each breed has one modular face, coat and marking map, shared by all 40
/// poses. Coordinates are whole pixels; transparent padding stays in the frame.
enum PochiBreedSprites {
    private struct PixelFrame {
        var bytes = [UInt8](repeating: 0, count: 32 * 32 * 4)
        let dal: Bool
        var fur: Character { dal ? "W" : "O" }
        func color(_ key: Character) -> [UInt8] {
            switch key {
            case "X": return dal ? [66, 48, 40, 255] : [151, 104, 58, 255]
            case "R": return [66, 48, 40, 255]
            case "K": return [81, 72, 65, 255]
            case "W": return [251, 244, 220, 255]
            case "S": return [218, 210, 190, 255]
            case "O": return [230, 165, 87, 255]
            case "L": return [247, 203, 135, 255]
            default: return [221, 145, 131, 255]
            }
        }
        mutating func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ key: Character) {
            let rgba = color(key)
            for yy in max(0,y)..<max(0,min(32,y+h)) {
                for xx in max(0,x)..<max(0,min(32,x+w)) {
                    let i = (yy * 32 + xx) * 4
                    for c in 0..<4 { bytes[i+c] = rgba[c] }
                }
            }
        }
        mutating func stamp(_ lines: [String], x: Int, y: Int) {
            for (dy,line) in lines.enumerated() {
                for (dx,key) in line.enumerated() where key != "." {
                    rect(x+dx, y+dy, 1, 1, key)
                }
            }
        }
        mutating func head(layout: PochiFaceLayout, eyesClosed: Bool, sleepy: Bool = false,
                           ear: Int = 0, mouth: Int = 0, lick: Bool = false) {
            var layer = PixelFrame(dal:dal)
            // Puppy proportions: a rounded forehead and full hanging ears.
            // Neither the spot map nor the face changes between poses.
            // The muzzle projects left, the near ear stays at the rear of the head.
            let dalProfile = [
                ".....XXXXXXX.....",
                "....XWWWWWWWXX...",
                "...XWWWWWWWWWWX..",
                "..XWWWWWWWWWWWWX.",
                "..XWWWWWWWWWWWWX.",
                "..XWWWWWWWWWWWWX.",
                "..XWWWWWWWWWWWWX.",
                ".XWWWWWWWWWWWWWX.",
                "RRWWWWWWWWWWWWWX.",
                "RRWWWWWWWWWWWWWX.",
                "XWWWWWWWWWWWWWWX.",
                ".XWWWWWWWWWWWWX..",
                "..XXXWWWWWWWWX..",
                ".....XXWWWWWXX...",
                ".......XXXXX....."
            ]
            let pomProfile = [
                "......XX....XX....",
                ".....XLLX..XLLX...",
                ".....XLOLXXLOLX...",
                "....XLOOOOOOOOLX..",
                "...XLOOOOOOOOOOLX.",
                "..XLOOOOOOOOOOOLX.",
                "..XOOOOOOOOOOOOOLX",
                "..XOOOOOOOOOOOOLX.",
                ".XWWOOOOOOOOOOOLX.",
                "RRWWWWOOOOOOOOOOLX",
                "RRWWWWWWOOOOOOOLX.",
                "XWWWWWWWWWWWOOOLLX",
                ".XWWWWWWWWWWWWWLX.",
                "..XXWWWWWWWWWWWLLX",
                "...XLWWWWWWWWWWLX.",
                "....XXWWWWWWWWLX..",
                "......XXXXXXXXX..."
            ]
            layer.stamp(dal ? dalProfile : pomProfile,x:0,y:0)
            if dal {
                layer.stamp([".XXX.","XKKKX","XKKKX","XKKKX","XKKKX","XKKKX",".XKKX","..XX."],x:10,y:3+ear)
                layer.stamp(["KK",".K"],x:6,y:2)
            }
            if !dal && ear != 0 {
                let original = layer
                for yy in 0..<2 { for xx in 0..<22 {
                    let offset = (yy*32+xx)*4
                    for c in 0..<4 { layer.bytes[offset+c] = 0 }
                } }
                for yy in 0..<2 { for xx in 0..<22 {
                    let source = (yy*32+xx)*4
                    guard original.bytes[source+3] > 0 else { continue }
                    let targetX = xx + ear
                    guard (0..<32).contains(targetX) else { continue }
                    let dest = (yy*32+targetX)*4
                    for c in 0..<4 { layer.bytes[dest+c] = original.bytes[source+c] }
                } }
            }
            layer.rect(7,dal ? 9 : 10,2,1,"P")
            for eye in layout.eyes {
                let x = Int(eye.x),y = Int(eye.y)
                if eyesClosed || sleepy { layer.rect(x,y+2,2,1,"R") }
                else { layer.stamp(["WR","RR","RR"],x:x,y:y) }
            }
            // The nose is the tip of the muzzle; a closed mouth needs no line.
            if mouth > 0 {
                layer.rect(2,11,3,mouth,"R")
                layer.rect(3,11+mouth-1,1,1,"P")
            }
            if lick { layer.rect(1,11,2,1,"P") }
            // Eyelids, ears, muzzle and outline take exactly the same transform.
            for yy in 0..<20 { for xx in 0..<22 {
                let source = (yy*32+xx)*4
                guard layer.bytes[source+3] > 0 else { continue }
                let point = layout.point(x:xx,y:yy)
                let x = Int(point.x),y = Int(point.y)
                guard (0..<32).contains(x),(0..<32).contains(y) else { continue }
                let dest = (y*32+x)*4
                for c in 0..<4 { bytes[dest+c] = layer.bytes[source+c] }
            } }
        }
        mutating func tail(root: CGPoint, wag: Int) {
            let rows = dal ? ["...XX", "..XWX", ".XWX.", "XWX..", ".X..."] :
                ["...XXXX..", "..XLLLLX.", ".XLLWWLLX", "XLLWWWLLX",
                 ".XLLWWLLX", "XLLWWLLX.", ".XLLLLX..", "..XLLX...", "...XX...."]
            let bottom = rows.count-1
            let ox = Int(root.x)-(dal ? 1 : 4),oy = Int(root.y)-bottom
            for (dy,row) in rows.enumerated() { for (dx,key) in row.enumerated() where key != "." {
                // The base never translates. Only the upper tail bends.
                let bend = wag*(bottom-dy)/3
                rect(ox+dx+bend,oy+dy,1,1,key)
            } }
        }
        /// One continuous leg from the torso to a paw that points forward.
        mutating func leg(_ x: Int, from top: Int, far: Bool = false) {
            rect(x-1,top,5,26-top,"X")
            rect(x,top,3,26-top,far && dal ? "S" : fur)
            stamp(["XWWWWX",".XXXX."],x:x-2,y:26)
        }
        mutating func body(index: Int, seated: Bool, resting: Bool, step: Int, bow: Int, wag: Int) {
            let wag = wag == 0 ? step : wag
            if let root = PochiSpriteGeometry.tailRoot(dal ? .dalmatian : .pomeranian,frame:index) { tail(root:root,wag:wag) }
            if resting {
                let y = PochiSpriteGeometry.bodyY(index)
                stamp(dal ? ["...XXXXXXXXX...", "..XWWWWWWWWWX..", ".XWWWWWWWWWWWX.", "XWWWWWWWWWWWWWX", "XWWWWWWWWWWWWWX", "XWWWWWWWWWWWWWX", ".XXXXXXXXXXXXX."] :
                    ["....XXXXXXX....","..XXLLLLLLLXX..",".XLOOOOOOOOOLX.","XLOOOOOOOOOOOLX",".XOOOWWWWWOOOX.","..XWWWWWWWWWX..","....XXXXXXX...."],x:dal ? 15 : 13,y:y)
                if dal {
                    stamp([".K.","KKK",".K."],x:23,y:y+1)
                    stamp([".K.","KKK",".K."],x:18,y:y+2)
                }
                stamp([".XXXXXX.","XWWWWWWX",".XXXXXX."],x:8,y:26)
                return
            }
            if seated {
                stamp(dal ? [
                    "....XXXXX........", "....XWWWWXX......", "....XWWWWWWXX....",
                    "...XWWWWKWWWWX...", "...XWWWKKKWWWWX..", "...XWWWWKWWWWWWX.",
                    "...XWWWXWWWWKWWX.", "...XWWWXWWWKKWWX.", "...XWWWXWWWWWWWX.",
                    "..XWWWWXWWWWWWWX.", "...XXXXXXXXXXXXX."
                ] : [
                    "....XXXXXXX......", "....XOOOOLLXX....", "...XWWOOOOOOLX...",
                    "..XWWWWOOOOOOLX..", "..XWWWWOOOOOOOLX.", "..XLWWWOOOOOOOOLX",
                    "...XWWWXOOOOOOLX.", "...XOOOXOOOOOOOLX", "...XOOOXOOOOOOLX.",
                    "..XWWWWXWWWWWWWX.", "...XXXXXXXXXXXXX."
                ],x:11,y:17)
                return
            }
            // Far legs, torso, then near legs: the chest and haunch flow into them.
            if bow == 0 { leg(14+step,from:22,far:true) }
            leg(22+step,from:22,far:true)
            stamp(dal ? [
                "...XXXXXXXXXXXXX...", "..XWWWWWWWWWWWWWX..", "..XWWWWWWWKWWWWWWX.",
                ".XWWWWWWWKKKWWKWWX.", ".XWWWWWWWWKWWKKWWX.", ".XWWWWWWWWWWWWWWWX.",
                "..XWWWWWWKWWWWWWWX.", "...XXXXXXXXXWWWWX.."
            ] : [
                "....XXXXXXXXXXX...", "..XXLLLLLLLLLLXX..", ".XLOOOOOOOOOOOOLX.",
                ".XOOOOOOOOOOOOOOLX", "XWWOOOOOOOOOOOOLX.", "XWWWOOOOOOOOOOOOLX",
                "XWWWWWOOOOOOOOOLX.", ".XWWWWWWWWWOOOOOLX", "..XXXXXXXXXXXXXXX."
            ],x:10,y:16)
            if bow > 0 {
                // Forelegs reach forward while the haunches stay up.
                let arm = [".....XFFFFFFX","....XXFFFFFX.","..XXWWFFFFX..",".XWWWWFFXX...",".XWWWWWX.....","..XXXXX......"]
                stamp(arm.map { $0.replacingOccurrences(of:"F",with:String(fur)) },x:4,y:22)
            } else {
                leg(12-step,from:21)
                rect(12-step,21,5,2,fur)
            }
            leg(24-step,from:23)
            rect(23,21,4,3,fur)
        }
    }

    static func atlas(for breed: PochiBreed) -> CGImage? {
        render(breed, frameCount: 8)
    }
    static func motionAtlas(for breed: PochiBreed) -> CGImage? {
        render(breed, frameCount: PochiMotionSprites.frameCount)
    }
    private static func render(_ breed: PochiBreed, frameCount: Int) -> CGImage? {
        guard breed != .shiba else { return nil }
        let width = 128, height = (frameCount + 3) / 4 * 32
        var rgba = [UInt8](repeating: 0, count: width * height * 4)
        for slot in 0..<frameCount {
            var f = PixelFrame(dal: breed == .dalmatian)
            defer {
                for y in 0..<32 { for x in 0..<32 {
                    let source = (y*32+x)*4
                    let target = (((slot/4)*32+y)*width+(slot%4)*32+x)*4
                    for c in 0..<4 { rgba[target+c] = f.bytes[source+c] }
                } }
            }
            if let map = PochiBreedFront.map(dal: f.dal, index: slot) {
                f.tail(root: PochiSpriteGeometry.tailRoot(breed, frame: slot)!, wag: 0)
                f.stamp(map, x: PochiBreedFront.origin.x, y: PochiBreedFront.origin.y)
                if slot == PochiPose.lookBlink.rawValue {
                    for eye in PochiSpriteGeometry.face(breed, frame: slot)!.eyes { f.rect(Int(eye.x), Int(eye.y), 2, 2, f.fur) }
                }
                continue
            }
            // Glancing reuses the four walking bodies, only with another head.
            let glancing = (32...35).contains(slot)
            let index = PochiMotionSprites.bodyFrame(slot)
            let resting = PochiSpriteGeometry.resting.contains(index)
            let seated = PochiSpriteGeometry.seated.contains(index)
            let bow = index == 20 ? 2 : index == 21 ? 4 : 0
            let step = index < 3 ? [0,1,-1][index] : 0
            f.body(index:index,seated:seated,resting:resting,step:step,bow:bow,wag:PochiMotionSprites.wag(slot))
            if glancing {
                f.stamp(f.dal ? PochiBreedFront.dalmatianGlance : PochiBreedFront.pomeranianGlance, x: 0, y: f.dal ? 7 : 8)
                continue
            }
            let closed = [6,8,17,18,19,26,30].contains(index)
            guard let face = PochiSpriteGeometry.face(breed,frame:PochiMotionSprites.headFrame(slot)) else { return nil }
            f.head(layout:face,eyesClosed:closed,sleepy:index == 27,
                   ear:index == 9 ? -1 : index == 28 ? 1 : 0,mouth:index == 17 ? 1 : index == 18 ? 2 : 0,lick:index == 23)
        }
        guard let provider = CGDataProvider(data: Data(rgba) as CFData) else { return nil }
        return CGImage(width:width,height:height,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:width*4,
            space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.last.rawValue),
            provider:provider,decode:nil,shouldInterpolate:false,intent:.defaultIntent)
    }
}

/// The seated front view. A face turned to the user on a side-on body reads as
/// a mask, so these are drawn whole, spots and all, rather than mirrored.
private enum PochiBreedFront {
    static let origin = (x: 4, y: 4)
    static func map(dal: Bool, index: Int) -> [String]? {
        let level = index == PochiPose.lookBlink.rawValue ? PochiPose.look.rawValue : index
        return (dal ? dalmatian : pomeranian)[level]
    }
    private static let dalmatian: [Int: [String]] = [
        12: [
            ".......................",
            ".......................",
            ".......................",
            "........XXXXXXX........",
            "......XXWWWWWWWXX......",
            ".....XWWWWWWWWKKWX.....",
            "...XXWWWWWWWWKKKKWXX...",
            "..XKKXWWWWWWWWKKWXKKX..",
            ".XKKKXWWWWWWWWWWWXKKKX.",
            ".XKKKXWWWRWWWWRWWXKKKX.",
            ".XKKKXWWRRWWWRRWWXKKKX.",
            ".XKKKXWWRRWWWRRWWXKKKX.",
            ".XKKKXWWWWRRRWWWWXKKKX.",
            ".XKKXWPPWWWRWWWPPWXKKX.",
            "..XXXWWWWWWWWWWWWWXXX..",
            ".....XWWWWWWWWWWWX.....",
            "......XXWWWWWWWXX......",
            "......XWXXXXXXXWX......",
            "......XKKWWWWWWWX......",
            "......XKWWWWWWWWX......",
            ".....XWWWXWXWXWKWX.....",
            ".....XWWWXWXWXKKWX.....",
            ".....XWWWXWXWXWWWX.....",
            "......XXXXXXXXXXX......"
        ],
        14: [
            ".......................",
            ".......................",
            ".......................",
            "........XXXXXXX........",
            "......XXWWWWKKWX.X.....",
            "....XXWWWWWWKKKWXKX....",
            "...XWWWWWWWKKKWXKKKX...",
            "..XWWWWWWWWWWWWXKKKX...",
            ".XXXWWWWWWWWWWWWXKKKX..",
            "XKKKXWWWWWWWWRWWXKKKX..",
            "XKKKXWWWRWWWRRWWXKKKX..",
            "XKKKXWWRRWWWRRWWXKKKX..",
            "XKKKXWWRRWRRRWPPWXXX...",
            "XKKKXWWWWWWRWWWWWX.....",
            "XKKKXWPPWWWWWWWWWX.....",
            ".XKXXWWWWWWWWWWXX......",
            "..X..XWWWWWWWWXX.......",
            "......XXWXXXXXWWX......",
            "......XKXWWWWWWWX......",
            "......XKWWWWWWWWX......",
            ".....XWWWXWXWXWKWX.....",
            ".....XWWWXWXWXKKWX.....",
            ".....XWWWXWXWXWWWX.....",
            "......XXXXXXXXXXX......"
        ],
        29: [
            ".......................",
            ".......................",
            ".......................",
            "........XXXXXXX........",
            ".....X.XWWWWWWWXX......",
            "....XKXWWWWWWWWWWXX....",
            "...XKKKXWWWWWWWWKKWX...",
            "...XKKKXWWWWWWWKKKKWX..",
            "..XKKKXWWWWWWWWWKKWXXX.",
            "..XKKKXWWWRWWWWWWWXKKKX",
            "..XKKKXWWRRWWWWRWWXKKKX",
            "..XKKKXWWRRWWWRRWWXKKKX",
            "...XXXWPPWRRRWRRWWXKKKX",
            ".....XWWWWWRWWWWWWXKKKX",
            ".....XWWWWWWWWWPPWXKKKX",
            "......XXWWWWWWWWWWXXKX.",
            ".......XXWWWWWWWWX..X..",
            "......XWWXXXXXWXX......",
            "......XKKWWWWWXWX......",
            "......XKWWWWWWWWX......",
            ".....XWWWXWXWXWKWX.....",
            ".....XWWWXWXWXKKWX.....",
            ".....XWWWXWXWXWWWX.....",
            "......XXXXXXXXXXX......"
        ],
        36: [
            ".......................",
            ".......................",
            ".......................",
            ".......XXXXXXX.........",
            "......XWWWWWWWXXX......",
            ".....XWWWWWWWKKKWXX....",
            "....XWWWWWWWKKKKXKKX...",
            "..XXWWWWWWWWWKKWXKKKX..",
            ".XKKXWWWWWWWWWWWXKKKX..",
            "XKKKXWWWRWWWWRWWXKKKX..",
            "XKKKXWWRRWWWRRWWXKKKKX.",
            "XKKKKXWRRWWWRRWWWXKKKX.",
            ".XKKKXWWWWRRRWWWWXKKKX.",
            ".XKKKXPPWWWRWWWPPWXXX..",
            ".XKKXWWWWWWWWWWWWX.....",
            "..XXXWWWWWWWWWWWWX.....",
            ".....XWXWWWWWWWXX......",
            "......XWXXXXXXXWX......",
            "......XKKWWWWWWWX......",
            "......XKWWWWWWWWX......",
            ".....XWWWXWXWXWKWX.....",
            ".....XWWWXWXWXKKWX.....",
            ".....XWWWXWXWXWWWX.....",
            "......XXXXXXXXXXX......"
        ],
        37: [
            ".......................",
            ".......................",
            ".......................",
            ".........XXXXXXX.......",
            "......XXXWWWWWWWX......",
            "....XXWWWWWWWWWKKX.....",
            "...XKKXWWWWWWWKKKWX....",
            "..XKKKXWWWWWWWWKKKWXX..",
            "..XKKKXWWWWWWWWWWWXKKX.",
            "..XKKKXWWWRWWWWRWWXKKKX",
            ".XKKKKXWWRRWWWRRWWXKKKX",
            ".XKKKXWWWRRWWWRRWXKKKKX",
            ".XKKKXWWWWRRRWWWWXKKKX.",
            "..XXXWPPWWWRWWWPPXKKKX.",
            ".....XWWWWWWWWWWWWXKKX.",
            ".....XWWWWWWWWWWWWXXX..",
            "......XXWWWWWWWXWX.....",
            "......XWXXXXXXXWX......",
            "......XKKWWWWWWWX......",
            "......XKWWWWWWWWX......",
            ".....XWWWXWXWXWKWX.....",
            ".....XWWWXWXWXKKWX.....",
            ".....XWWWXWXWXWWWX.....",
            "......XXXXXXXXXXX......"
        ]
    ]
    private static let pomeranian: [Int: [String]] = [
        12: [
            ".......................",
            ".......................",
            ".....XX.........XX.....",
            "....XLLX.XXXXX.XLLX....",
            "....XLOLXLLLLLXLOLX....",
            "....XLOOOOOOOOOOOLX....",
            "...XLOOOOOOOOOOOOOLX...",
            "..XLOOOOOOOOOOOOOOOLX..",
            "...XOOOWROOOOOWROOOX...",
            "..XLOOORROOOOORROOOLX..",
            "...XOOORROWWWORROOOX...",
            "..XLOOOWWWRRRWWWOOOLX..",
            ".XLLWPPWWWWRWWWWPPWLLX.",
            "..XWWWWWWWWWWWWWWWWWX..",
            "..XLLWWWWWWWWWWWWWLLX..",
            "...XXWWWWWWWWWWWWWXX...",
            ".....XXWWWWWWWWWXX.....",
            ".....XLXXXXXXXXXLX.....",
            "....XLOOWWWWWWWOOLX....",
            ".....XOOLWWWWWLOOX.....",
            "....XLOOXWWXWWXOOLX....",
            "....XLOOXWWXWWXOOLX....",
            "....XWWWXWWXWWXWWWX....",
            ".....XXXXXXXXXXXXX....."
        ],
        14: [
            ".......................",
            "..............XX.......",
            ".............XLLX......",
            "...XX...XXXXXLOLX......",
            "..XLLX.XLLLLOOOLXX.....",
            "..XLOLXLOOOOOOOOLLX....",
            "..XLOOOOOOOOOOOOOOX....",
            "..XLOOOOOOOOOWROOOX....",
            ".XLOOOOOOOOOORROOOX....",
            ".XLOOOWROOOOORROOOLX...",
            "..XOOORROWWWOWWOOOLLX..",
            ".XLOOORRORRRWWWPPWWWX..",
            "..XOOOWWWWRWWWWWWWLLX..",
            ".XLLWPPWWWWWWWWWWWLX...",
            ".XLWWWWWWWWWWWWWWWX....",
            "..XWLWWWWWWWWWWWXX.....",
            "..XLLWWWWWWWWWXXX......",
            "...XXXXWWXXXXXWOLX.....",
            "....XLOXXWWWWWWOOLX....",
            ".....XOOLWWWWWLOOX.....",
            "....XLOOXWWXWWXOOLX....",
            "....XLOOXWWXWWXOOLX....",
            "....XWWWXWWXWWXWWWX....",
            ".....XXXXXXXXXXXXX....."
        ],
        29: [
            ".......................",
            ".......XX..............",
            "......XLLX.............",
            "......XLOLXXXXX...XX...",
            ".....XXLOOOLLLLX.XLLX..",
            "....XLLOOOOOOOOLXLOLX..",
            "....XLOOOOOOOOOOOOOLX..",
            "....XOOOWROOOOOOOOOLX..",
            "....XOOORROOOOOOOOOOLX.",
            "...XLOOORROOOOOWROOOLX.",
            "..XLLOOOWWOWWWORROOOX..",
            "..XWWWPPWWWRRRORROOOLX.",
            "..XLLWWWWWWWRWWWWOOOX..",
            "...XLWWWWWWWWWWWPPWLLX.",
            "....XWWWWWWWWWWWWWWWLX.",
            ".....XXWWWWWWWWWWWLWX..",
            "......XXXWWWWWWWWWLLX..",
            ".....XLOWXXXXXWWXXXX...",
            "....XLOOWWWWWWXXOLX....",
            ".....XOOLWWWWWLOOX.....",
            "....XLOOXWWXWWXOOLX....",
            "....XLOOXWWXWWXOOLX....",
            "....XWWWXWWXWWXWWWX....",
            ".....XXXXXXXXXXXXX....."
        ],
        36: [
            ".......................",
            "...............X.......",
            "..............XLX......",
            "....XX..XXXXX.XLLX.....",
            "...XLLXXLLLLLXLOLX.....",
            "...XLOLOOOOOOOOOOLX....",
            "...XLOOOOOOOOOOOOOLX...",
            "..XLOOOOOOOOOOOOOOX....",
            ".XLOOOWROOOOOWROOOLX...",
            "..XOOORROOOOORROOOOX...",
            "..XOOORROOWWWRROOOOLX..",
            "..XOOOOWWWRRRWWWPPWLLX.",
            "..XLOOWWWWWRWWWWWWWWX..",
            ".XLLWPPWWWWWWWWWWWLLX..",
            "..XWWWWWWWWWWWWWWWXX...",
            "..XLLWWWWWWWWWWWWX.....",
            "...XXWWWWWWWWWWWX......",
            ".....XXXXXXXXXXXLX.....",
            "....XLOOWWWWWWWOOLX....",
            ".....XOOLWWWWWLOOX.....",
            "....XLOOXWWXWWXOOLX....",
            "....XLOOXWWXWWXOOLX....",
            "....XWWWXWWXWWXWWWX....",
            ".....XXXXXXXXXXXXX....."
        ],
        37: [
            ".......................",
            ".......X...............",
            "......XLX..............",
            ".....XLLX.XXXXX..XX....",
            ".....XLOLXLLLLLXXLLX...",
            "....XLOOOOOOOOOOLOLX...",
            "...XLOOOOOOOOOOOOOLX...",
            "....XOOOOOOOOOOOOOOLX..",
            "...XLOOOWROOOOOWROOOLX.",
            "...XOOOORROOOOORROOOX..",
            "..XLOOOORRWWWOORROOOX..",
            ".XLLWPPWWWRRRWWWOOOOX..",
            "..XWWWWWWWWRWWWWWOOLX..",
            "..XLLWWWWWWWWWWWPPWLLX.",
            "...XXWWWWWWWWWWWWWWWX..",
            ".....XWWWWWWWWWWWWLLX..",
            "......XWWWWWWWWWWWXX...",
            ".....XLXXXXXXXXXXX.....",
            "....XLOOWWWWWWWOOLX....",
            ".....XOOLWWWWWLOOX.....",
            "....XLOOXWWXWWXOOLX....",
            "....XLOOXWWXWWXOOLX....",
            "....XWWWXWWXWWXWWWX....",
            ".....XXXXXXXXXXXXX....."
        ]
    ]
    /// Head for a glance while walking, on the side-on body.
    static let dalmatianGlance = [
        ".......XXXXXXX.......",
        ".....XXWWWWWWWXX.....",
        "....XWWWWWWWWKKWX....",
        "...XWWWWWWWWKKKXXX...",
        "..XKXWWWWWWWWKXKKX...",
        ".XKKXWWWWWWWWWXKKKX..",
        ".XKKXWWRWWWWRWXKKKX..",
        ".XKKXWRRWWWRRWXKKKX..",
        ".XKKXWRRWWWRRWXKKKX..",
        ".XKKXWWWRRRWWWXKKKX..",
        ".XKKPPWWWRWWWPPXKKX..",
        "..XXWWWWWWWWWWWWXX...",
        "....XWWWWWWWWWWWX....",
        ".....XXWWWWWWWXX.....",
        ".......XXXXXXX.......",
        "....................."
    ]
    /// Head for a glance while walking, on the side-on body.
    static let pomeranianGlance = [
        "....XX.........XX....",
        "...XLLX.XXXXX.XLLX...",
        "...XLOLXLLLLLXLOLX...",
        "...XLOOOOOOOOOOOLX...",
        "..XLOOOOOOOOOOOOOLX..",
        ".XLOOOOOOOOOOOOOOOLX.",
        "..XOWROOOOOWROOOOOX..",
        ".XLORROOOOORROOOOOLX.",
        "..XORROOOWWRROOOOOX..",
        ".XLOOOWRRRWWWWWOOOLX.",
        "XLPPWWWWRWWWWPPWWWLLX",
        ".XWWWWWWWWWWWWWWWWWX.",
        ".XLLWWWWWWWWWWWWWLLX.",
        "..XXWWWWWWWWWWWWWXX..",
        "....XXWWWWWWWWWXX....",
        "......XXXXXXXXX......"
    ]
}
