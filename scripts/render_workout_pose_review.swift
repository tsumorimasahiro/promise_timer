import Foundation
import AppKit
import ImageIO

@main struct WorkoutPoseReview {
    static func main() throws {
        let directory = URL(fileURLWithPath: "Design/WorkoutPoseReview", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: "promise_timer/Assets.xcassets/pochiPixelAtlas.imageset/pochi-pixel-atlas.png") as CFURL, nil)!
        let shiba = CGImageSourceCreateImageAtIndex(source, 0, nil)!
        let actions = NSImage(size: NSSize(width: 1280, height: 660))
        actions.lockFocus()
        NSColor(calibratedRed: 0.97, green: 0.95, blue: 0.88, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: 1280, height: 660).fill()
        NSGraphicsContext.current?.imageInterpolation = .none
        let labels = ["Belly up", "Crunch half", "Crunch up", "Dead bug left", "Dead bug right", "Bridge", "Bird dog left", "Bird dog right"]
        for (row, breed) in PochiBreed.allCases.enumerated() {
            let base = PochiBreedSprites.atlas(for: breed) ?? shiba
            let motion = PochiMotionSprites.atlas(for: breed, base: base)!
            let atlas = PochiTrainingSprites.atlas(base: motion, breed: breed)
            for col in 0..<8 {
                let pose = col+48, x = col*160, y = (2-row)*220
                let crop = atlas.cropping(to: CGRect(x: pose%4*32, y: pose/4*32, width: 32, height: 32))!
                NSImage(cgImage: crop, size: NSSize(width: 32, height: 32)).draw(in: NSRect(x: x+16, y: y+45, width: 128, height: 128))
                (labels[col] as NSString).draw(at: NSPoint(x: x+8, y: y+24), withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.darkGray])
                (breed.rawValue as NSString).draw(at: NSPoint(x: x+8, y: y+8), withAttributes: [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular), .foregroundColor: NSColor.darkGray])
            }
        }
        actions.unlockFocus()
        try NSBitmapImageRep(data: actions.tiffRepresentation!)!.representation(using: .png, properties: [:])!.write(to: directory.appendingPathComponent("canine-exercises.png"))
        let sequence: [(Int, Double)] = [(48,0.5),(56,0.21),(49,0.21),(57,0.21),(50,0.5),(57,0.3),(49,0.3),(56,0.3),(48,0.3)]
        let gif = CGImageDestinationCreateWithURL(directory.appendingPathComponent("crunch-motion.gif") as CFURL, "com.compuserve.gif" as CFString, sequence.count, nil)!
        CGImageDestinationSetProperties(gif, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
        for (pose, delay) in sequence {
            let frame = NSImage(size: NSSize(width: 576, height: 192))
            frame.lockFocus()
            NSColor(calibratedRed: 0.97, green: 0.95, blue: 0.88, alpha: 1).setFill()
            NSRect(x: 0, y: 0, width: 576, height: 192).fill()
            NSGraphicsContext.current?.imageInterpolation = .none
            for (col, breed) in PochiBreed.allCases.enumerated() {
                let base = PochiBreedSprites.atlas(for: breed) ?? shiba
                let motion = PochiMotionSprites.atlas(for: breed, base: base)!
                let atlas = PochiTrainingSprites.atlas(base: motion, breed: breed)
                let crop = atlas.cropping(to: CGRect(x: pose%4*32, y: pose/4*32, width: 32, height: 32))!
                NSImage(cgImage: crop, size: NSSize(width: 32, height: 32)).draw(in: NSRect(x: col*192, y: 0, width: 192, height: 192))
            }
            frame.unlockFocus()
            let bitmap = NSBitmapImageRep(data: frame.tiffRepresentation!)!.cgImage!
            CGImageDestinationAddImage(gif, bitmap, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
        }
        CGImageDestinationFinalize(gif)
    }
}
