import Foundation
import CoreGraphics
import CoreText
import ImageIO

// Store composition: untouched full-screen captures in a drawn iPhone frame,
// plus existing Pochi artwork. Top-left coordinates throughout.
@main struct FramedStoreScreenshots {
    static let root = "Design/AppStore/2026-12-26"
    static let W = 1320, H = 2868
    static func rgb(_ v: Int) -> CGColor { CGColor(red: CGFloat(v >> 16 & 255)/255, green: CGFloat(v >> 8 & 255)/255, blue: CGFloat(v & 255)/255, alpha: 1) }
    static func read(_ p: String) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!, 0, nil)! }
    static func write(_ im: CGImage, _ p: String) { let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: p) as CFURL, "public.png" as CFString, 1, nil)!; CGImageDestinationAddImage(d, im, nil); precondition(CGImageDestinationFinalize(d)) }
    static func canvas(_ w: Int, _ h: Int) -> CGContext { let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w*4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!; c.setFillColor(rgb(0xE8F3F7)); c.fill(CGRect(x: 0, y: 0, width: w, height: h)); return c }
    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: CGFloat(H)-y-h, width: w, height: h) }
    static func fill(_ r: CGRect, _ radius: CGFloat, _ col: CGColor, _ c: CGContext) { c.setFillColor(col); c.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil)); c.fillPath() }
    static func headline(_ s: String, _ y: CGFloat, _ c: CGContext, marker: Bool) {
        let font = CTFontCreateWithName("HiraginoSans-W8" as CFString, 150, nil)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): rgb(0x34454C)]))
        let w = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil)); precondition(w <= 1220, "Overflow: \(s)")
        let x = (CGFloat(W)-w)/2
        if marker { fill(rect(x-10, y+122, w+20, 42), 12, rgb(0xFFC98A), c) }
        c.textPosition = CGPoint(x: x, y: CGFloat(H)-y-140); CTLineDraw(line, c)
    }
    static func main() throws {
        try FileManager.default.createDirectory(atPath: root + "/ja", withIntermediateDirectories: true)
        let raw = root + "/raw/ja-"
        let dog = "promise_timer/Assets.xcassets/pochi-coat-shiba-"
        // (file, line 1, line 2, capture, decorative dog standing outside the frame)
        let slides: [(String, String, String, String, [String])] = [
            ("01-together", "かわいい犬と", "おうちで筋トレ", raw+"workout.png", ["kinako"]),
            ("02-growth", "続けるほど", "ぽちが育つ", raw+"growth.png", []),
            ("03-five", "まずは", "スクワット5回", raw+"five.png", []),
            ("04-calendar", "続けた日が", "ひと目でわかる", raw+"calendar.png", []),
            ("05-widget", "ホーム画面から", "すぐ筋トレ", raw+"widget.png", []),
            ("06-coat", "毛色は", "無料で選べる", raw+"coat.png", []),
        ]
        var made: [CGImage] = []
        let sw: CGFloat = 1030, sh = sw*CGFloat(H)/CGFloat(W), sx = (CGFloat(W)-sw)/2, sy: CGFloat = 620, b: CGFloat = 26
        for s in slides {
            guard FileManager.default.fileExists(atPath: s.3) else { print("Missing capture, skipped: \(s.0)"); continue }
            let c = canvas(W, H)
            headline(s.1, 130, c, marker: false); headline(s.2, 335, c, marker: true)
            for y: CGFloat in [420, 610, 760] { fill(rect(sx-b-14, sy+y, 20, y == 420 ? 80 : 120), 8, rgb(0x6E7478), c) }
            fill(rect(sx+sw+b-6, sy+640, 20, 190), 8, rgb(0x6E7478), c)
            fill(rect(sx-b-6, sy-b-6, sw+2*b+12, sh+2*b+12), 158, rgb(0x8B9196), c)
            fill(rect(sx-b, sy-b, sw+2*b, sh+2*b), 152, rgb(0x111315), c)
            let r = rect(sx, sy, sw, sh)
            c.saveGState(); c.addPath(CGPath(roundedRect: r, cornerWidth: 126, cornerHeight: 126, transform: nil)); c.clip()
            c.interpolationQuality = .high; c.draw(read(s.3), in: r); c.restoreGState()
            fill(rect(sx+sw/2-163, sy+30, 326, 102), 51, rgb(0x000000), c)
            // Breaks across the frame edge so it reads as decoration, not app UI.
            if let coat = s.4.first {
                let im = read(dog+coat+".imageset/dog.png"), w: CGFloat = 720, h = w*CGFloat(im.height)/CGFloat(im.width)
                c.interpolationQuality = .none; c.draw(im, in: rect(-20, CGFloat(H)-h+60, w, h))
            }
            let im = c.makeImage()!; made.append(im); write(im, "\(root)/ja/\(s.0).png")
        }
        for (name, w) in [("contact-ja", 400), ("search-preview", 120)] {
            let h = w*H/W, g = 16, sheet = CGContext(data: nil, width: (w+g)*made.count-g, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            sheet.setFillColor(rgb(0xFFFFFF)); sheet.fill(CGRect(x: 0, y: 0, width: (w+g)*made.count, height: h)); sheet.interpolationQuality = .high
            for (i, im) in made.enumerated() { sheet.draw(im, in: CGRect(x: i*(w+g), y: 0, width: w, height: h)) }
            write(sheet.makeImage()!, "\(root)/\(name).png")
        }
    }
}
