// Renders the Deck Tutor tour: title cards and the real app in a floating window on one backdrop, with a
// keyframed camera over full-resolution recordings of each feature. Same look as cut.swift (the Ask film).
// Usage: swiftc -O -swift-version 5 tour.swift -o tour
//        ./tour <src dir> <fonts dir> | ffmpeg -f rawvideo -pix_fmt bgra -s 2880x1800 -r 30 -i - ...
// <src dir> holds one folder of 3840x2400 frames per scene, recorded by recorder/tour/shoot.cjs at 30 fps
// (library, teach, zoom, recall, notes), ask/ (the Ask film's recording, recorder/shoot.cjs),
// and the orb clips orb-idle/ and orb-end/ (recorder/orb.cjs).
// Optional: a third argument "t0-t1" renders only that range (seconds) and a fourth takes every nth frame.
import Foundation
import CoreGraphics
import CoreText
import ImageIO

let args = CommandLine.arguments
let srcDir = args[1], fontsDir = args[2]
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)
let duration = 43.2

// MARK: easing
func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(b, max(a, x)) }
func smooth(_ x: Double) -> Double { let t = clamp(x); return t * t * (3 - 2 * t) }
func smoother(_ x: Double) -> Double { let t = clamp(x); return t * t * t * (t * (6 * t - 15) + 10) }
func easeOutQuint(_ x: Double) -> Double { let t = clamp(x); return 1 - pow(1 - t, 5) }
func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

// MARK: assets
func font(_ file: String, _ size: Double) -> CTFont {
    let url = URL(fileURLWithPath: fontsDir).appendingPathComponent(file) as CFURL
    let descs = CTFontManagerCreateFontDescriptorsFromURL(url) as! [CTFontDescriptor]
    return CTFontCreateWithFontDescriptor(descs[0], size, nil)
}
func loadImage(_ path: String) -> CGImage {
    let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil)!
    return CGImageSourceCreateImageAtIndex(src, 0, nil)!
}
final class Clip {
    let dir: String, count: Int, ext: String, digits: Int, base: Int
    var cache: (Int, CGImage)? = nil
    init(_ name: String, ext: String, digits: Int, base: Int) {
        dir = srcDir + "/" + name; self.ext = ext; self.digits = digits; self.base = base
        count = try! FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix("." + ext) && !$0.contains(" ") }.count
    }
    func frame(_ t: Double) -> CGImage {
        let i = min(max(Int((t * Double(FPS)).rounded()), 0), count - 1) + base
        if let c = cache, c.0 == i { return c.1 }
        let img = loadImage(String(format: "%@/%0\(digits)d.%@", dir, i, ext))
        cache = (i, img)
        return img
    }
}
let orbIdle = Clip("orb-idle", ext: "png", digits: 4, base: 0), orbEnd = Clip("orb-end", ext: "png", digits: 4, base: 0)

func rgb(_ hex: UInt32, _ a: Double = 1) -> CGColor {
    CGColor(srgbRed: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: a)
}
let space = CGColorSpace(name: CGColorSpace.sRGB)!
// The site's headline sheen (motion.css), champagne to ice.
let sheenStops: [(Double, UInt32)] = [(0, 0xc1ae80), (0.09, 0xf4ecda), (0.19, 0xffffff), (0.29, 0xd3ded5), (0.43, 0x9ec3e8),
    (0.55, 0xffffff), (0.61, 0xffffff), (0.72, 0xdccfa6), (0.83, 0xa9c5e2), (0.93, 0xf1e7d0), (1, 0xc0b186)]
let sheen = CGGradient(colorsSpace: space, colors: sheenStops.map { rgb($0.1) } as CFArray, locations: sheenStops.map { CGFloat($0.0) })!
let backdrop = CGGradient(colorsSpace: space, colors: [rgb(0x131b2a), rgb(0x090d15), rgb(0x020304)] as CFArray, locations: [0, 0.55, 1])!
// The app's own glow under the orb (#orb::before): rgba(31,188,245,.2), blurred.
let orbGlow = CGGradient(colorsSpace: space, colors: [rgb(0x1fbcf5, 0.16), rgb(0x1fbcf5, 0.05), rgb(0x1fbcf5, 0)] as CFArray, locations: [0, 0.5, 1])!
let vignette = CGGradient(colorsSpace: space, colors: [rgb(0x000000, 0), rgb(0x000000, 0), rgb(0x000000, 0.34)] as CFArray, locations: [0, 0.6, 1])!
let full = CGRect(x: 0, y: 0, width: Wd, height: Hd)

// MARK: drawing
func drawBackdrop(_ ctx: CGContext) {
    ctx.setFillColor(rgb(0x020304)); ctx.fill(full)
    let c = CGPoint(x: Wd / 2, y: Hd * 0.52)
    ctx.drawRadialGradient(backdrop, startCenter: c, startRadius: 0, endCenter: c, endRadius: Wd * 0.72, options: [.drawsAfterEndLocation])
}
func drawVignette(_ ctx: CGContext) {
    let c = CGPoint(x: Wd / 2, y: Hd / 2)
    ctx.drawRadialGradient(vignette, startCenter: c, startRadius: 0, endCenter: c, endRadius: Wd * 0.66, options: [.drawsAfterEndLocation])
}

// Fine, still grain (a dither), the same as the suite film's (journey.swift), so every film shares its finish.
let grain: CGImage = {
    let n = 256
    var px = [UInt8](repeating: 0, count: n * n * 4)
    var seed: UInt64 = 0x9e3779b97f4a7c15
    for i in 0..<(n * n) {
        seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
        let light = seed & 1 == 0, a = UInt8((seed >> 8) % 6)
        let v = light ? a : 0
        px[i * 4] = v; px[i * 4 + 1] = v; px[i * 4 + 2] = v; px[i * 4 + 3] = a
    }
    let ctx = CGContext(data: &px, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    return ctx.makeImage()!
}()
func drawGrain(_ ctx: CGContext) {
    ctx.saveGState(); ctx.interpolationQuality = .none
    ctx.draw(grain, in: CGRect(x: 0, y: 0, width: 256, height: 256), byTiling: true)
    ctx.restoreGState()
}

enum Fill { case white, soft, sheen }
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double }

// One line of type, centred. White and soft lines arrive a word at a time; sheen lines arrive whole.
func drawLine(_ ctx: CGContext, _ l: Line, age: Double, out: Double) {
    let size = Double(CTFontGetSize(l.font))
    let color: CGColor = l.fill == .soft ? rgb(0x8f9bad) : rgb(0xf5f7fb)
    let attrs: [CFString: Any] = [kCTFontAttributeName: l.font, kCTKernAttributeName: -0.035 * size, kCTForegroundColorAttributeName: color]
    let whole = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, l.text as CFString, attrs as CFDictionary))
    var ascent: CGFloat = 0, descent: CGFloat = 0
    let width = Double(CTLineGetTypographicBounds(whole, &ascent, &descent, nil))
    let t = age - l.delay
    let leave = smooth(out)
    if t <= 0 || leave >= 1 { return }
    let x = (Wd - width) / 2
    let baseline = Hd - l.y - Double(ascent - descent) / 2 + 16 * leave
    ctx.saveGState()
    if l.fill == .sheen {
        ctx.setAlpha(smooth(t / 0.7) * (1 - leave))
        let rise = 30 * (1 - easeOutQuint(t / 1.1))
        ctx.textPosition = CGPoint(x: x, y: baseline - rise)
        ctx.setTextDrawingMode(.clip)
        CTLineDraw(whole, ctx)
        let span = width * 2.35, shift = (span - width) * (0.12 + 0.55 * smooth(t / 3.4))
        ctx.drawLinearGradient(sheen, start: CGPoint(x: x - shift, y: baseline), end: CGPoint(x: x - shift + span, y: baseline + span * 0.1),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    } else {
        let ns = l.text as NSString
        var index = 0, wordNo = 0
        for word in l.text.components(separatedBy: " ") {
            let len = (word as NSString).length
            defer { index += len + 1; wordNo += 1 }
            if len == 0 { continue }
            let tw = t - Double(wordNo) * 0.075
            let a = smooth(tw / 0.5) * (1 - leave)
            if a <= 0 { continue }
            let wx = Double(CTLineGetOffsetForStringIndex(whole, index, nil))
            let piece = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, ns.substring(with: NSRange(location: index, length: len)) as CFString, attrs as CFDictionary))
            ctx.setAlpha(a)
            ctx.textPosition = CGPoint(x: x + wx, y: baseline - 30 * (1 - easeOutQuint(tw / 0.95)))
            CTLineDraw(piece, ctx)
        }
    }
    ctx.restoreGState()
}

// The orb: `sphere` is the sphere's diameter on screen; the frames carry it at 400 px.
func drawOrb(_ ctx: CGContext, _ img: CGImage, centerY: Double, sphere: Double, alpha: Double) {
    if alpha <= 0 { return }
    let k = sphere / 400, w = Double(img.width) * k, h = Double(img.height) * k
    let c = CGPoint(x: Wd / 2, y: Hd - centerY)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.drawRadialGradient(orbGlow, startCenter: c, startRadius: 0, endCenter: c, endRadius: sphere * 1.7, options: [])
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h))
    ctx.restoreGState()
}

// MARK: camera over the app window (CSS px of the 1280x800 recording)
let appW = 1280.0, appH = 800.0, fit = 0.9 * Wd / appW   // zoom 1 shows the whole window with a margin
struct Key { let t, x, y, z: Double }
func camera(_ keys: [Key], _ t: Double) -> (x: Double, y: Double, s: Double) {
    var a = keys[0], b = keys[keys.count - 1]
    if t <= a.t { b = a } else if t >= b.t { a = b } else {
        for i in 0..<(keys.count - 1) where t >= keys[i].t && t < keys[i + 1].t { a = keys[i]; b = keys[i + 1] }
    }
    let e = b.t > a.t ? smoother((t - a.t) / (b.t - a.t)) : 0
    return (mix(a.x, b.x, e), mix(a.y, b.y, e), fit * exp(mix(log(a.z), log(b.z), e)))
}
func drawWindow(_ ctx: CGContext, _ img: CGImage, cam: (x: Double, y: Double, s: Double), alpha: Double, settle: Double) {
    if alpha <= 0 { return }
    let s = cam.s * settle
    // window rect in frame px, y down
    let left = Wd / 2 - cam.x * s, top = Hd / 2 - cam.y * s, w = appW * s, h = appH * s
    let rect = CGRect(x: left, y: Hd - top - h, width: w, height: h)
    let radius = 13 * s
    let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    if !rect.insetBy(dx: radius, dy: radius).contains(full) {
        // the window's shadow on the backdrop
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -26 * s), blur: 60 * s, color: rgb(0x000000, 0.62))
        ctx.addPath(path); ctx.setFillColor(rgb(0x05070b)); ctx.fillPath()
        ctx.restoreGState()
    }
    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(img, in: rect)
    ctx.restoreGState()
    ctx.addPath(CGPath(roundedRect: rect.insetBy(dx: 0.75, dy: 0.75), cornerWidth: radius, cornerHeight: radius, transform: nil))
    ctx.setStrokeColor(rgb(0xffffff, 0.11)); ctx.setLineWidth(1.5); ctx.strokePath()
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}
func drawFullBleed(_ ctx: CGContext, _ img: CGImage, zoom: Double, fx: Double, fy: Double) {
    let sw = Double(img.width), sh = Double(img.height)
    let cw = sw / zoom, ch = sh / zoom
    let cx = min(max(fx, cw / 2), sw - cw / 2), cy = min(max(fy, ch / 2), sh - ch / 2)
    let s = Wd / cw, left = cx - cw / 2, top = cy - ch / 2
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: -left * s, y: Hd - (sh - top) * s, width: sw * s, height: sh * s))
}

// MARK: timeline (beats of 0.6 s; cards and cuts land on the music)
// A shot plays its scene at film time minus `offset`; its camera keys are in scene time.
struct AppShot { let clip: Clip; let t0, t1, offset: Double; let keys: [Key]; let fadeIn, fadeOut: Double }
struct Card { let t0, t1: Double; let lines: [Line]; let orb: (clip: Clip, start: Double, y: Double, sphere: Double)?; let fadeOut: Double }

let big = font("FKGroteskTrial-Medium.otf", 124), mid = font("FKGroteskTrial-Medium.otf", 98)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
func one(_ text: String, _ f: CTFont, delay: Double) -> [Line] { [Line(text: text, font: f, fill: .white, y: 600, delay: delay)] }

// Two framings, cut between, each held still while the app is used: the whole window, and a close one at 1.48, where the
// screen's own pixels fill the frame one to one (3840 px recordings, 2880 px film). Nothing is ever enlarged past that.
let NEAR = 1.48
func still(_ x: Double, _ y: Double, _ z: Double) -> [Key] { [Key(t: 0, x: x, y: y, z: z), Key(t: 99, x: x, y: y, z: z)] }
let cards = [
    Card(t0: 0, t1: 2.4, lines: [Line(text: "Your slides.", font: mid, fill: .white, y: 548, delay: 0.3),
                                 Line(text: "Now they teach you back.", font: mid, fill: .soft, y: 666, delay: 0.8)], orb: nil, fadeOut: 0.3),
    Card(t0: 30.0, t1: 32.0, lines: [Line(text: "Stuck? Ask archeus.", font: big, fill: .sheen, y: 742, delay: 0.15)],
         orb: (orbIdle, 0.4, 470, 236), fadeOut: 0.28),
    // The orb opens into its speaking wave over the wordmark, then settles.
    Card(t0: 38.6, t1: 43.2, lines: [Line(text: "Deck Tutor", font: word, fill: .sheen, y: 700, delay: 0.75),
                                     Line(text: "by archeus  \u{00B7}  iPhone and Mac", font: sub, fill: .soft, y: 812, delay: 1.35)],
         orb: (orbEnd, 0.35, 455, 190), fadeOut: 0),
]
func scene(_ name: String) -> Clip { Clip(name, ext: "jpg", digits: 5, base: 0) }
let appShots = [
    // Every system with how much of it has been seen; down to the last and back, and into Cardiovascular (7.5 s).
    AppShot(clip: scene("library"), t0: 2.4, t1: 4.2, offset: 2.4, keys: still(640, 400, 1), fadeIn: 0.4, fadeOut: 0),
    AppShot(clip: scene("library"), t0: 4.2, t1: 7.7, offset: 2.4, keys: still(640, 400, 1.42), fadeIn: 0, fadeOut: 0),
    AppShot(clip: scene("library"), t0: 7.7, t1: 9.1, offset: 2.4, keys: still(640, 400, 1), fadeIn: 0, fadeOut: 0.22),
    // Teach: play (10 s), and the slide is read aloud in the Mac's Siri voice, the words lighting as they are said.
    AppShot(clip: scene("teach"), t0: 9.1, t1: 11.4, offset: 9.03, keys: still(640, 400, 1), fadeIn: 0.3, fadeOut: 0),
    AppShot(clip: scene("teach"), t0: 11.4, t1: 16.2, offset: 9.03, keys: still(640, 415, 1.16), fadeIn: 0, fadeOut: 0.22),
    // Zoom: the figure opens full size; the pen, yellow, and a ring around the shifted end-systolic point.
    AppShot(clip: scene("zoom"), t0: 16.2, t1: 18.0, offset: 16.0, keys: still(640, 400, 1), fadeIn: 0.3, fadeOut: 0),
    AppShot(clip: scene("zoom"), t0: 18.0, t1: 21.6, offset: 16.0, keys: still(640, 300, NEAR), fadeIn: 0, fadeOut: 0.22),
    // Recall: a card from the slide's own facts; reveal, then "Got it".
    AppShot(clip: scene("recall"), t0: 21.6, t1: 25.8, offset: 21.2, keys: still(640, 340, NEAR), fadeIn: 0.3, fadeOut: 0.22),
    // Notes: the slide's own notes, typed beside it.
    AppShot(clip: scene("notes"), t0: 25.8, t1: 27.1, offset: 25.5, keys: still(640, 400, 1), fadeIn: 0.3, fadeOut: 0),
    AppShot(clip: scene("notes"), t0: 27.1, t1: 30.0, offset: 25.5, keys: still(1005, 330, NEAR), fadeIn: 0, fadeOut: 0.22),
    // Ask: the Ask film's recording, from the question to the answer and its source.
    AppShot(clip: scene("ask"), t0: 32.0, t1: 33.1, offset: 26.8, keys: still(1005, 482, NEAR), fadeIn: 0.3, fadeOut: 0),
    AppShot(clip: scene("ask"), t0: 33.1, t1: 38.6, offset: 26.8, keys: still(1005, 360, NEAR), fadeIn: 0, fadeOut: 0.3),
]

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    if let s = appShots.first(where: { t >= $0.t0 && t < $0.t1 }) {
        let a = min(s.fadeIn > 0 ? smooth((t - s.t0) / s.fadeIn) : 1, s.fadeOut > 0 ? smooth((s.t1 - t) / s.fadeOut) : 1)
        let settle = s.fadeIn > 0 ? mix(0.975, 1, easeOutQuint((t - s.t0) / 0.9)) : 1
        drawWindow(ctx, s.clip.frame(t - s.offset), cam: camera(s.keys, t - s.offset), alpha: a, settle: settle)
    } else if let c = cards.first(where: { t >= $0.t0 && t < $0.t1 }) {
        let age = t - c.t0
        let out = c.fadeOut > 0 ? (t - (c.t1 - c.fadeOut)) / c.fadeOut : 0
        if let o = c.orb {
            let a = smooth(age / 0.6) * (1 - smooth(out))
            drawOrb(ctx, o.clip.frame(o.start + age), centerY: o.y, sphere: o.sphere * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: a)
        }
        for l in c.lines { drawLine(ctx, l, age: age, out: out) }
    }
    drawVignette(ctx)
    drawGrain(ctx)
    let fin = smooth(t / 0.5) * (1 - smooth((t - (duration - 0.9)) / 0.8))   // up from black, down to black
    if fin < 1 { ctx.setFillColor(rgb(0x000000, 1 - fin)); ctx.fill(full) }
}

// MARK: write raw BGRA frames to stdout (pipe into ffmpeg: -f rawvideo -pix_fmt bgra -s 2880x1800 -r 30 -i -)
var first = 0, last = Int(duration * Double(FPS))
if args.count > 3 { let p = args[3].split(separator: "-").map { Double($0)! }; first = Int(p[0] * Double(FPS)); last = Int(p[1] * Double(FPS)) }
let step = args.count > 4 ? Int(args[4])! : 1
let Wo = W * 3 / 2, Ho = H * 3 / 2                      // drawn in 1920x1200 units, written at 2880x1800
let bytesPerRow = Wo * 4
let data = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * Ho, alignment: 64)
let ctx = CGContext(data: data, width: Wo, height: Ho, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
ctx.scaleBy(x: 1.5, y: 1.5)
let out = FileHandle.standardOutput
for f in stride(from: first, to: last, by: step) {
    autoreleasepool {
        render(ctx, Double(f) / Double(FPS))
        out.write(Data(bytesNoCopy: data, count: bytesPerRow * Ho, deallocator: .none))
    }
    if f % 60 == 0 { FileHandle.standardError.write("frame \(f)/\(last)\n".data(using: .utf8)!) }
}
