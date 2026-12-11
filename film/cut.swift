// Renders the "Ask archeus" film: title cards and the app in a floating window on one backdrop,
// with a keyframed camera over a full-resolution recording of the real app.
// Usage: swiftc -O -swift-version 5 cut.swift -o cut
//        ./cut <src dir> <fonts dir> | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <src dir> holds:
//   app/       00000.jpg…  the app recorded by recorder/shoot.cjs (its frames/ folder) at 30 fps, 1280x800 CSS px at 3x (3840x2400)
//   app2/      00000.jpg…  the orb's features (recorder/shoot2.cjs: models, Beyond, Vignette me, Add to folder), same format
//   end/       00001.jpg…  the phone shot (2400x1500, 30 fps)
//   orb-idle/  0000.png…   the app's orb, idle, transparent (recorder/orb.cjs; 1248 px square, sphere 400 px)
//   orb-end/   0000.png…   the orb opening into its speaking wave and closing again (3024x1248)
// Optional: a third argument "t0-t1" renders only that range (seconds) and a fourth takes every nth frame.
import Foundation
import CoreGraphics
import CoreText
import ImageIO

let args = CommandLine.arguments
let srcDir = args[1], fontsDir = args[2]
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)
let duration = 70.2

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
        count = try! FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix("." + ext) }.count
    }
    func frame(_ t: Double) -> CGImage {
        let i = min(max(Int((t * Double(FPS)).rounded()), 0), count - 1) + base
        if let c = cache, c.0 == i { return c.1 }
        let img = loadImage(String(format: "%@/%0\(digits)d.%@", dir, i, ext))
        cache = (i, img)
        return img
    }
}
let app = Clip("app", ext: "jpg", digits: 5, base: 0), app2 = Clip("app2", ext: "jpg", digits: 5, base: 0), phone = Clip("end", ext: "jpg", digits: 5, base: 1)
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

// MARK: timeline (beats of 0.6 s, so cuts and clicks land on the music)
// An app shot plays the recording at film time minus `offset`; its keys are in recording time.
struct AppShot { let t0, t1, offset: Double; let keys: [Key]; let fadeIn, fadeOut: Double; var clip: Clip = app }
struct Card { let t0, t1: Double; let lines: [Line]; let orb: (clip: Clip, start: Double, y: Double, sphere: Double)?; let fadeOut: Double }

let big = font("FKGroteskTrial-Medium.otf", 124), mid = font("FKGroteskTrial-Medium.otf", 98)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)

let cards = [
    Card(t0: 0, t1: 2.4, lines: [Line(text: "Stuck on a slide?", font: big, fill: .white, y: 600, delay: 0.4)], orb: nil, fadeOut: 0.3),
    Card(t0: 6.0, t1: 7.8, lines: [Line(text: "Ask archeus.", font: big, fill: .sheen, y: 742, delay: 0.25)],
         orb: (orbIdle, 0.4, 470, 236), fadeOut: 0.28),
    Card(t0: 15.6, t1: 17.4, lines: [Line(text: "Answers from your slides.", font: mid, fill: .white, y: 548, delay: 0.15),
                                     Line(text: "With the source one tap away.", font: mid, fill: .soft, y: 666, delay: 0.5)], orb: nil, fadeOut: 0.28),
    Card(t0: 20.4, t1: 21.6, lines: [Line(text: "Make it stick.", font: big, fill: .white, y: 600, delay: 0.12)], orb: nil, fadeOut: 0.25),
    Card(t0: 24.6, t1: 26.4, lines: [Line(text: "Choose your model.", font: big, fill: .white, y: 560, delay: 0.15),
                                     Line(text: "Claude, GPT-OSS, Llama, Qwen and Kimi.", font: sub, fill: .soft, y: 680, delay: 0.55)], orb: nil, fadeOut: 0.28),
    Card(t0: 30.0, t1: 31.8, lines: [Line(text: "Go beyond your slides.", font: big, fill: .white, y: 560, delay: 0.15),
                                     Line(text: "Web answers, always labeled as web.", font: sub, fill: .soft, y: 680, delay: 0.55)], orb: nil, fadeOut: 0.28),
    Card(t0: 42.6, t1: 43.8, lines: [Line(text: "Vignette me.", font: big, fill: .white, y: 600, delay: 0.12)], orb: nil, fadeOut: 0.25),
    Card(t0: 51.0, t1: 52.2, lines: [Line(text: "Keep what matters.", font: big, fill: .white, y: 600, delay: 0.12)], orb: nil, fadeOut: 0.25),
    Card(t0: 61.2, t1: 63.0, lines: [Line(text: "Pick up where you left off.", font: mid, fill: .white, y: 548, delay: 0.15),
                                     Line(text: "On iPhone.", font: mid, fill: .soft, y: 666, delay: 0.5)], orb: nil, fadeOut: 0.28),
    // The orb opens into its speaking wave over the wordmark, then settles.
    Card(t0: 66.0, t1: 70.2, lines: [Line(text: "archeus", font: word, fill: .sheen, y: 700, delay: 0.75),
                                     Line(text: "Deck Tutor  ·  Mac and iPhone", font: sub, fill: .soft, y: 812, delay: 1.35)],
         orb: (orbEnd, 0.35, 455, 190), fadeOut: 0),
]
let KM = [Key(t: 0.0, x: 1050, y: 430, z: 1.22), Key(t: 0.9, x: 1062, y: 600, z: 1.6), Key(t: 1.6, x: 1050, y: 455, z: 1.42), Key(t: 3.6, x: 1050, y: 450, z: 1.5)]
let KB = [Key(t: 4.2, x: 1000, y: 650, z: 1.9), Key(t: 4.8, x: 1010, y: 662, z: 2.05), Key(t: 7.0, x: 1040, y: 655, z: 2.02),
          Key(t: 7.7, x: 1050, y: 300, z: 1.75), Key(t: 9.2, x: 1050, y: 390, z: 1.62), Key(t: 10.9, x: 1050, y: 430, z: 1.52),
          Key(t: 12.4, x: 1050, y: 440, z: 1.52), Key(t: 15.0, x: 1050, y: 446, z: 1.58)]
let KV = [Key(t: 15.6, x: 1050, y: 500, z: 1.5), Key(t: 16.5, x: 1050, y: 420, z: 1.45), Key(t: 18.0, x: 1050, y: 400, z: 1.62),
          Key(t: 21.4, x: 1050, y: 480, z: 1.62), Key(t: 22.8, x: 1050, y: 560, z: 1.72)]
let KF = [Key(t: 22.8, x: 1040, y: 640, z: 1.9), Key(t: 25.7, x: 1040, y: 652, z: 2.0), Key(t: 26.4, x: 1050, y: 400, z: 1.75),
          Key(t: 28.0, x: 1060, y: 470, z: 1.85), Key(t: 29.2, x: 1010, y: 640, z: 1.65), Key(t: 30.4, x: 1010, y: 630, z: 1.65), Key(t: 31.8, x: 1050, y: 470, z: 1.8)]
let appShots = [
    // Opens close on the orb in its corner and draws back to the whole window; at the tap (4.2 s) the orb
    // flies to the chat's header as the panel grows in, all in frame, then the camera goes in after it.
    AppShot(t0: 2.4, t1: 6.0, offset: 2.4, keys: [
        Key(t: 0.0, x: 1085, y: 645, z: 2.05), Key(t: 1.72, x: 760, y: 430, z: 1.1), Key(t: 2.22, x: 760, y: 430, z: 1.1),
        Key(t: 3.6, x: 1000, y: 330, z: 1.58)], fadeIn: 0.45, fadeOut: 0.22),
    // The question, sent on the beat (10.2 s); the answer streams and its key terms shimmer.
    AppShot(t0: 7.8, t1: 15.6, offset: 4.2, keys: [
        Key(t: 3.6, x: 1050, y: 648, z: 2.02), Key(t: 5.95, x: 1052, y: 652, z: 2.18), Key(t: 6.08, x: 1052, y: 652, z: 2.18),
        Key(t: 6.64, x: 1048, y: 262, z: 1.9), Key(t: 7.2, x: 1048, y: 266, z: 1.88), Key(t: 9.75, x: 1048, y: 366, z: 1.74),
        Key(t: 11.4, x: 1034, y: 292, z: 2.2)], fadeIn: 0.3, fadeOut: 0.22),
    // The source, tapped on the beat (18.6 s): the cited slide.
    AppShot(t0: 17.4, t1: 20.4, offset: 6.0, keys: [
        Key(t: 11.4, x: 1046, y: 492, z: 1.86), Key(t: 12.5, x: 1042, y: 524, z: 2.0), Key(t: 12.68, x: 1042, y: 524, z: 2.0),
        Key(t: 13.85, x: 440, y: 402, z: 1.56), Key(t: 14.4, x: 436, y: 402, z: 1.6)], fadeIn: 0.3, fadeOut: 0.22),
    // A sticky note on that slide.
    AppShot(t0: 21.6, t1: 24.6, offset: 7.2, keys: [
        Key(t: 14.4, x: 424, y: 404, z: 1.6), Key(t: 14.72, x: 420, y: 408, z: 1.63),
        Key(t: 16.0, x: 304, y: 478, z: 2.2), Key(t: 17.4, x: 298, y: 484, z: 2.3)], fadeIn: 0.3, fadeOut: 0.22),
    // The features recording (app2). The model menu opens; Claude Opus 5.5 is picked (29.4 s).
    AppShot(t0: 26.4, t1: 30.0, offset: 26.4, keys: KM, fadeIn: 0.3, fadeOut: 0.22, clip: app2),
    // Beyond on, a question the slides only half answer: the web source is labeled as web.
    AppShot(t0: 31.8, t1: 42.6, offset: 27.6, keys: KB, fadeIn: 0.3, fadeOut: 0.22, clip: app2),
    // Vignette me: a board-style question from the slide, answered, graded.
    AppShot(t0: 43.8, t1: 51.0, offset: 28.2, keys: KV, fadeIn: 0.3, fadeOut: 0.22, clip: app2),
    // A slide answer, then Add to folder.
    AppShot(t0: 52.2, t1: 61.2, offset: 29.4, keys: KF, fadeIn: 0.3, fadeOut: 0.22, clip: app2),
]
// Resume on the phone; the crop keeps the old burned-in caption out of frame.
let phoneShot = (t0: 63.0, t1: 66.0, s0: 0.3, s1: 4.5)

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    if let s = appShots.first(where: { t >= $0.t0 && t < $0.t1 }) {
        let a = min(smooth((t - s.t0) / s.fadeIn), smooth((s.t1 - t) / s.fadeOut))
        let settle = mix(0.965, 1, easeOutQuint((t - s.t0) / 0.9))
        drawWindow(ctx, s.clip.frame(t - s.offset), cam: camera(s.keys, t - s.offset), alpha: a, settle: settle)
    } else if t >= phoneShot.t0 && t < phoneShot.t1 {
        let p = (t - phoneShot.t0) / (phoneShot.t1 - phoneShot.t0), e = smoother(p)
        ctx.setFillColor(rgb(0x000000)); ctx.fill(full)
        drawFullBleed(ctx, phone.frame(mix(phoneShot.s0, phoneShot.s1, p)), zoom: mix(1.25, 1.33, e), fx: 1200, fy: mix(718, 738, e))
        let a = min(smooth((t - phoneShot.t0) / 0.3), smooth((phoneShot.t1 - t) / 0.3))
        if a < 1 { ctx.saveGState(); ctx.setAlpha(1 - a); drawBackdrop(ctx); ctx.restoreGState() }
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
    let fin = smooth(t / 0.5) * (1 - smooth((t - (duration - 0.9)) / 0.8))   // up from black, down to black
    if fin < 1 { ctx.setFillColor(rgb(0x000000, 1 - fin)); ctx.fill(full) }
}

// MARK: write raw BGRA frames to stdout (pipe into ffmpeg: -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i -)
var first = 0, last = Int(duration * Double(FPS))
if args.count > 3 { let p = args[3].split(separator: "-").map { Double($0)! }; first = Int(p[0] * Double(FPS)); last = Int(p[1] * Double(FPS)) }
let step = args.count > 4 ? Int(args[4])! : 1
let bytesPerRow = W * 4
let data = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * H, alignment: 64)
let ctx = CGContext(data: data, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
let out = FileHandle.standardOutput
for f in stride(from: first, to: last, by: step) {
    autoreleasepool {
        render(ctx, Double(f) / Double(FPS))
        out.write(Data(bytesNoCopy: data, count: bytesPerRow * H, deallocator: .none))
    }
    if f % 60 == 0 { FileHandle.standardError.write("frame \(f)/\(last)\n".data(using: .utf8)!) }
}
