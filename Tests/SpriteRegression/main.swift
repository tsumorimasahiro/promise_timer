import Foundation
import CoreGraphics
import ImageIO

func check(_ value: Bool,_ message: String) { if !value { fatalError(message) } }
func key(_ p: CGPoint) -> Int { Int(p.y)*32+Int(p.x) }
let url = URL(fileURLWithPath:"promise_timer/Assets.xcassets/pochiPixelAtlas.imageset/pochi-pixel-atlas.png")
let source = CGImageSourceCreateWithURL(url as CFURL,nil)!
let shiba = CGImageSourceCreateImageAtIndex(source,0,nil)!
var reviewed = 0
for breed in PochiBreed.allCases {
    let base = PochiBreedSprites.atlas(for:breed) ?? shiba
    let atlas = PochiMotionSprites.atlas(for:breed,base:base)!
    check(atlas.width == 128 && atlas.height == PochiMotionSprites.rows*32,"Atlas height must match the rows the scene slices")
    let rgba = Array(atlas.dataProvider!.data! as Data)
    for index in [10,11] {
        check(PochiSpriteGeometry.tailRoot(breed,frame:index) == PochiSpriteGeometry.tailRoot(breed,frame:3),"Tail wag must keep the standing attachment fixed")
    }
    for (awake,blink) in [(3,8),(12,13),(7,26)] {
        let a = PochiSpriteGeometry.face(breed,frame:awake)!
        let b = PochiSpriteGeometry.face(breed,frame:blink)!
        check(a.origin == b.origin && a.eyePoints == b.eyePoints,"Blinking must never move the face or eyes")
    }
    for index in 0..<PochiMotionSprites.frameCount {
        let prefix = "\(breed.rawValue) frame \(index)"
        func color(_ p: CGPoint) -> [UInt8] {
            let x = Int(p.x),y = Int(p.y)
            check((0..<32).contains(x) && (0..<32).contains(y),"\(prefix): landmark must be inside its frame")
            let i=(index/4*32+y)*atlas.bytesPerRow+(index%4*32+x)*4
            return Array(rgba[i..<i+4])
        }
        func isInk(_ p: CGPoint) -> Bool { color(p) == [66,48,40,255] }
        var cells = Set<Int>()
        for y in 0..<32 { for x in 0..<32 {
            let pixel = color(CGPoint(x:x,y:y))
            check(pixel[3] == 0 || pixel[3] == 255,"\(prefix): pixel edges must not have partial alpha")
            if pixel[3] > 0 { cells.insert(y*32+x) }
        } }
        check(cells.count > 150,"\(prefix): body must not disappear")
        var components = 0
        while let first = cells.first {
            components += 1
            var stack = [first]; cells.remove(first)
            while let p = stack.popLast() {
                let x=p%32,y=p/32
                for dy in -1...1 { for dx in -1...1 where dx != 0 || dy != 0 {
                    let xx=x+dx,yy=y+dy
                    if (0..<32).contains(xx),(0..<32).contains(yy),cells.remove(yy*32+xx) != nil { stack.append(yy*32+xx) }
                } }
            }
        }
        check(components == 1,"\(prefix): detached tail, paw or stray pixel (\(components) islands)")
        if let root = PochiSpriteGeometry.tailRoot(breed,frame:index) {
            check(color(root)[3] == 255,"\(prefix): tail attachment must be part of the body")
        }
        if [12,13,14,29].contains(index) {
            // Drawn seated faces: landmarks are absolute frame positions.
            let face = PochiSpriteGeometry.face(breed,frame:index)!
            check(face.eyes.count == 2 && face.eyes[1].x-face.eyes[0].x == (breed == .dalmatian ? 5 : 7),"\(prefix): both eyes must face the user")
            // The Shiba keeps its plain 2x2 eye; the others are 2x3 with a catchlight.
            let height = breed == .shiba ? 2 : 3
            for eye in face.eyePoints { for dy in 0..<height { for dx in 0...1 {
                let point = CGPoint(x:eye.x+CGFloat(dx),y:eye.y+CGFloat(dy))
                let catchlight = breed != .shiba && dx == 0 && dy == 0
                check(isInk(point) == (index == 13 ? dy == height-1 : !catchlight),"\(prefix): eye must stay a clean block, or a closed lower lid")
                if index != 13 && catchlight { check(color(point) == [251,244,220,255],"\(prefix): catchlight must stay in the eye") }
            } } }
        } else if let face = PochiSpriteGeometry.face(breed,frame:index) {
            check(face.eyes.count == 1,"\(prefix): ordinary poses must face sideways; only looking/tilting faces the user")
            let closed = [6,8,13,17,18,19,26,27,30].contains(index)
            var expectedInk = Set<Int>()
            let roundProfile = breed != .shiba
            for eye in face.eyes {
                let pixels: [(Int,Int)]
                if roundProfile {
                    pixels = closed ? [(0,2),(1,2)] : [(1,0),(0,1),(1,1),(0,2),(1,2)]
                } else if closed { pixels = [(0,1),(1,1)] }
                else { pixels = [(0,0),(1,0),(0,1),(1,1)] }
                for (dx,dy) in pixels {
                    let point=face.point(x:Int(eye.x)+dx,y:Int(eye.y)+dy)
                    expectedInk.insert(key(point))
                    check(isInk(point),"\(prefix): eye/eyelid left its face anchor")
                }
            }
            var actualInk = Set<Int>()
            let eye = face.eyes[0]
            let xs = breed == .shiba ? 3...10 : Int(eye.x)-1...Int(eye.x)+3
            let ys = breed == .shiba ? 6...9 : Int(eye.y)-1...Int(eye.y)+3
            for y in ys { for x in xs {
                let point = face.point(x:x,y:y)
                if isInk(point) { actualInk.insert(key(point)) }
            } }
            check(actualInk == expectedInk,"\(prefix): extra/widened eye or leftover blink pixels")
            let nose = breed == .shiba ? CGPoint(x:0,y:9) : CGPoint(x:0,y:breed == .dalmatian ? 8 : 9)
            check(isInk(face.point(x:Int(nose.x),y:Int(nose.y))),"\(prefix): nose must follow the head transform")
        }
        reviewed += 1
    }
}
typealias S = PochiMotionSprites
for breed in PochiBreed.allCases {
    let atlas = S.atlas(for:breed,base:PochiBreedSprites.atlas(for:breed) ?? shiba)!
    let bytes = Array(atlas.dataProvider!.data! as Data)
    func pixel(_ index: Int,_ x: Int,_ y: Int) -> [UInt8] {
        let i=(index/4*32+y)*atlas.bytesPerRow+(index%4*32+x)*4
        return Array(bytes[i..<i+4])
    }
    // A blink may change nothing outside the eyes.
    let eyes = PochiSpriteGeometry.face(breed,frame:12)!.eyePoints
    let allowed = Set(eyes.flatMap { eye in (0...1).flatMap { dy in (0...1).map { dx in key(CGPoint(x:eye.x+CGFloat(dx),y:eye.y+CGFloat(dy))) } } })
    let changed = Set((0..<1024).filter { pixel(12,$0%32,$0/32) != pixel(13,$0%32,$0/32) })
    check(!changed.isEmpty && changed.isSubset(of:allowed),"\(breed.rawValue): blink must not move the seated dog")
    // Glancing must not disturb the walking legs.
    for step in 0...3 { for y in 24..<32 { for x in 0..<32 {
        check(pixel(step,x,y) == pixel(step+32,x,y),"\(breed.rawValue): glancing must keep the walk cycle")
    } } }
}
// Digging must really move a forepaw while the head stays put.
for breed in PochiBreed.allCases {
    let atlas = S.atlas(for:breed,base:PochiBreedSprites.atlas(for:breed) ?? shiba)!
    let bytes = Array(atlas.dataProvider!.data! as Data)
    func pixel(_ index: Int,_ x: Int,_ y: Int) -> [UInt8] {
        let i=(index/4*32+y)*atlas.bytesPerRow+(index%4*32+x)*4
        return Array(bytes[i..<i+4])
    }
    check((0..<16).allSatisfy { x in (8..<20).allSatisfy { pixel(38,x,$0) == pixel(39,x,$0) } },"\(breed.rawValue): digging must not shake the face")
    check((22..<30).contains { y in (0..<18).contains { pixel(38,$0,y) != pixel(39,$0,y) } },"\(breed.rawValue): digging must move a paw")
}
check(S.inbetween(from:3,to:12) == 35 && S.inbetween(from:12,to:3) == 35,"Turning passes through a glance")
check(S.inbetween(from:12,to:14) == 36 && S.inbetween(from:29,to:12) == 37,"Tilting passes through a half tilt")
check(S.inbetween(from:12,to:13) == nil && S.inbetween(from:0,to:1) == nil,"Blinks and steps cut directly")
print("PASS: \(reviewed) frames; connected tails/paws, stable eyes/blinks/gaze, shared head transforms, nose anchors, opaque pixel edges, atlas dimensions")
