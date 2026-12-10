// Renders the "Ask archeus" film: title cards on black, slow push-ins on the app, orb end card.
// Usage: swiftc -O -swift-version 5 cut.swift -o cut && ./cut <frames dir> <fonts dir> | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <frames dir> holds reader/ and end/ (JPEG frames of continuity/tight-reader.mp4 and tight-end.mp4
// at 30 fps) and orb/ (PNG frames of the real orb shader, 1000 px, transparent).
import Foundation
import CoreGraphics
import CoreText
import ImageIO

let args = CommandLine.arguments
let framesDir = args[1], fontsDir = args[2]
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)

// MARK: easing
func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(b, max(a, x)) }
func smooth(_ x: Double) -> Double { let t = clamp(x); return t * t * (3 - 2 * t) }
func easeOut(_ x: Double) -> Double { let t = clamp(x); return 1 - pow(1 - t, 3) }
func easeInOut(_ x: Double) -> Double { let t = clamp(x); return t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }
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
    let dir: String, count: Int
    var cache: (Int, CGImage)? = nil
    init(_ name: String) {
        dir = framesDir + "/" + name
        count = try! FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix(".jpg") }.count
    }
    func frame(_ t: Double) -> CGImage {
        let i = min(max(Int((t * Double(FPS)).rounded()) + 1, 1), count)
        if let c = cache, c.0 == i { return c.1 }
        let img = loadImage(String(format: "%@/%05d.jpg", dir, i))
        cache = (i, img)
        return img
    }
}
let reader = Clip("reader"), ending = Clip("end")
let orbCount = try! FileManager.default.contentsOfDirectory(atPath: framesDir + "/orb").filter { $0.hasSuffix(".png") }.count
func orbFrame(_ t: Double) -> CGImage {
    // Ping-pong through the rendered loop so the orb never jumps.
    let n = orbCount, k = Int(t * Double(FPS)) % (2 * n - 2)
    let i = k < n ? k : 2 * n - 2 - k
    return loadImage(String(format: "%@/orb/%04d.png", framesDir, i))
}

func rgb(_ hex: UInt32, _ a: Double = 1) -> CGColor {
    CGColor(srgbRed: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: a)
}
let space = CGColorSpace(name: CGColorSpace.sRGB)!
// The site's headline sheen (motion.css), champagne to ice.
let sheenStops: [(Double, UInt32)] = [(0, 0xc1ae80), (0.09, 0xf4ecda), (0.19, 0xffffff), (0.29, 0xd3ded5), (0.43, 0x9ec3e8),
    (0.55, 0xffffff), (0.61, 0xffffff), (0.72, 0xdccfa6), (0.83, 0xa9c5e2), (0.93, 0xf1e7d0), (1, 0xc0b186)]
let sheen = CGGradient(colorsSpace: space, colors: sheenStops.map { rgb($0.1) } as CFArray, locations: sheenStops.map { CGFloat($0.0) })!
let backdrop = CGGradient(colorsSpace: space, colors: [rgb(0x141c2b), rgb(0x0a0e16), rgb(0x030406)] as CFArray, locations: [0, 0.55, 1])!
let orbGlow = CGGradient(colorsSpace: space, colors: [rgb(0x6f73ff, 0.32), rgb(0x3d7bff, 0.10), rgb(0x3d7bff, 0)] as CFArray, locations: [0, 0.45, 1])!

// MARK: drawing
func drawBackdrop(_ ctx: CGContext) {
    ctx.drawRadialGradient(backdrop, startCenter: CGPoint(x: Wd / 2, y: Hd * 0.52), startRadius: 0,
                           endCenter: CGPoint(x: Wd / 2, y: Hd * 0.52), endRadius: Wd * 0.72, options: [.drawsAfterEndLocation])
}

enum Fill { case white, soft, sheen }
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double }

func drawLine(_ ctx: CGContext, _ l: Line, age: Double, out: Double) {
    let size = Double(CTFontGetSize(l.font))
    let color: CGColor = l.fill == .soft ? rgb(0x8d99ab) : rgb(0xf5f7fb)
    let attrs: [CFString: Any] = [kCTFontAttributeName: l.font, kCTKernAttributeName: -0.035 * size, kCTForegroundColorAttributeName: color]
    let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, l.text as CFString, attrs as CFDictionary))
    var ascent: CGFloat = 0, descent: CGFloat = 0
    let width = Double(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
    let t = age - l.delay
    let a = smooth(t / 0.55) * (1 - smooth(out))
    if a <= 0 { return }
    let rise = 34 * (1 - easeOut(t / 0.9))
    let x = (Wd - width) / 2
    let baseline = Hd - l.y - rise - Double(ascent - descent) / 2
    ctx.saveGState()
    ctx.setAlpha(a)
    ctx.textPosition = CGPoint(x: x, y: baseline)
    if l.fill == .sheen {
        ctx.setTextDrawingMode(.clip)
        CTLineDraw(line, ctx)
        let span = width * 2.35, shift = (span - width) * (0.15 + 0.5 * smooth(t / 3.2))
        ctx.drawLinearGradient(sheen, start: CGPoint(x: x - shift, y: baseline), end: CGPoint(x: x - shift + span, y: baseline + span * 0.1),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    } else {
        CTLineDraw(line, ctx)
    }
    ctx.restoreGState()
}

func drawOrb(_ ctx: CGContext, t: Double, centerY: Double, size: Double, alpha: Double) {
    if alpha <= 0 { return }
    let c = CGPoint(x: Wd / 2, y: Hd - centerY)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.drawRadialGradient(orbGlow, startCenter: c, startRadius: 0, endCenter: c, endRadius: size * 0.62, options: [])
    ctx.interpolationQuality = .high
    ctx.draw(orbFrame(t), in: CGRect(x: c.x - size / 2, y: c.y - size / 2, width: size, height: size))
    ctx.restoreGState()
}

func drawShot(_ ctx: CGContext, _ img: CGImage, zoom: Double, fx: Double, fy: Double) {
    let sw = Double(img.width), sh = Double(img.height)
    let cw = sw / zoom, ch = sh / zoom
    let cx = min(max(fx, cw / 2), sw - cw / 2), cy = min(max(fy, ch / 2), sh - ch / 2)
    let s = Wd / cw, left = cx - cw / 2, top = cy - ch / 2
    ctx.interpolationQuality = .high
    ctx.draw(img, in: CGRect(x: -left * s, y: Hd - (sh - top) * s, width: sw * s, height: sh * s))
}

// MARK: timeline (beats of 0.6 s, so cuts land on the music)
struct Shot { let clip: Clip; let t0, t1, s0, s1, z0, z1, fx0, fy0, fx1, fy1, fadeIn, fadeOut: Double }
struct Card { let t0, t1: Double; let lines: [Line]; let orb: (y: Double, size: Double)?; let fadeOut: Double }

let big = font("FKGroteskTrial-Medium.otf", 124), mid = font("FKGroteskTrial-Medium.otf", 100)
let word = font("FKGroteskTrial-Medium.otf", 150), sub = font("FKGroteskTrial-Regular.otf", 40)

let cards = [
    Card(t0: 0, t1: 2.4, lines: [Line(text: "Stuck on a slide?", font: big, fill: .white, y: 600, delay: 0.35)], orb: nil, fadeOut: 0.3),
    Card(t0: 4.8, t1: 6.6, lines: [Line(text: "Ask archeus.", font: big, fill: .sheen, y: 790, delay: 0.3)], orb: (440, 430), fadeOut: 0.3),
    Card(t0: 11.4, t1: 13.2, lines: [Line(text: "Answers from your slides.", font: mid, fill: .white, y: 548, delay: 0.2),
                                     Line(text: "With the source one tap away.", font: mid, fill: .soft, y: 668, delay: 0.45)], orb: nil, fadeOut: 0.25),
    Card(t0: 16.2, t1: 17.4, lines: [Line(text: "Make it stick.", font: big, fill: .white, y: 600, delay: 0.15)], orb: nil, fadeOut: 0.25),
    Card(t0: 20.4, t1: 22.2, lines: [Line(text: "Pick up where you left off.", font: mid, fill: .white, y: 548, delay: 0.2),
                                     Line(text: "On iPhone.", font: mid, fill: .soft, y: 668, delay: 0.5)], orb: nil, fadeOut: 0.25),
    Card(t0: 26.4, t1: 31.2, lines: [Line(text: "archeus", font: word, fill: .sheen, y: 770, delay: 0.7),
                                     Line(text: "Deck Tutor  ·  Mac and iPhone", font: sub, fill: .soft, y: 880, delay: 1.3)],
         orb: (430, 520), fadeOut: 0),
]
let shots = [
    // Typing the question (the source already drifts, so no extra push).
    Shot(clip: reader, t0: 2.4, t1: 4.8, s0: 0.0, s1: 2.4, z0: 1.0, z1: 1.0, fx0: 1200, fy0: 750, fx1: 1200, fy1: 750, fadeIn: 0.2, fadeOut: 0.12),
    // The answer streams in.
    Shot(clip: reader, t0: 6.6, t1: 11.4, s0: 2.6, s1: 7.4, z0: 1.02, z1: 1.16, fx0: 1200, fy0: 760, fx1: 1150, fy1: 720, fadeIn: 0.2, fadeOut: 0.12),
    // Sources and the click.
    Shot(clip: reader, t0: 13.2, t1: 14.4, s0: 10.05, s1: 11.45, z0: 1.22, z1: 1.32, fx0: 1200, fy0: 880, fx1: 1240, fy1: 930, fadeIn: 0.15, fadeOut: 0),
    // The cited slide, open (hard cut on the click; slowed, since the slide is still).
    Shot(clip: reader, t0: 14.4, t1: 16.2, s0: 12.45, s1: 13.3, z0: 1.0, z1: 1.0, fx0: 1200, fy0: 750, fx1: 1200, fy1: 750, fadeIn: 0, fadeOut: 0.12),
    // A sticky note on the slide.
    Shot(clip: reader, t0: 17.4, t1: 20.4, s0: 13.4, s1: 16.8, z0: 1.0, z1: 1.14, fx0: 1300, fy0: 820, fx1: 1450, fy1: 900, fadeIn: 0.15, fadeOut: 0.12),
    // Resume on the phone; the crop keeps the old burned-in caption out of frame.
    Shot(clip: ending, t0: 22.2, t1: 26.4, s0: 0.2, s1: 4.4, z0: 1.26, z1: 1.34, fx0: 1200, fy0: 720, fx1: 1200, fy1: 740, fadeIn: 0.2, fadeOut: 0.3),
]
let duration = 31.2

func render(_ ctx: CGContext, _ t: Double) {
    ctx.setFillColor(rgb(0x000000)); ctx.fill(CGRect(x: 0, y: 0, width: Wd, height: Hd))
    if let s = shots.first(where: { t >= $0.t0 && t < $0.t1 }) {
        let p = (t - s.t0) / (s.t1 - s.t0), cam = easeInOut(p)
        drawShot(ctx, s.clip.frame(mix(s.s0, s.s1, p)), zoom: mix(s.z0, s.z1, cam),
                 fx: mix(s.fx0, s.fx1, cam), fy: mix(s.fy0, s.fy1, cam))
        let fade = min(s.fadeIn > 0 ? smooth((t - s.t0) / s.fadeIn) : 1, s.fadeOut > 0 ? smooth((s.t1 - t) / s.fadeOut) : 1)
        if fade < 1 { ctx.setFillColor(rgb(0x000000, 1 - fade)); ctx.fill(CGRect(x: 0, y: 0, width: Wd, height: Hd)) }
    } else if let c = cards.first(where: { t >= $0.t0 && t < $0.t1 }) {
        drawBackdrop(ctx)
        let age = t - c.t0
        let out = c.fadeOut > 0 ? (t - (c.t1 - c.fadeOut)) / c.fadeOut : 0
        if let o = c.orb {
            let a = smooth(age / 0.7) * (1 - smooth(out))
            drawOrb(ctx, t: age, centerY: o.y, size: o.size * mix(0.82, 1, easeOut(age / 1.1)), alpha: a)
        }
        for l in c.lines { drawLine(ctx, l, age: age, out: out) }
        if c.t1 >= duration { // final fade to black
            let f = smooth((t - (duration - 0.9)) / 0.9)
            if f > 0 { ctx.setFillColor(rgb(0x000000, f)); ctx.fill(CGRect(x: 0, y: 0, width: Wd, height: Hd)) }
        }
    }
}

// MARK: write raw BGRA frames to stdout (pipe into ffmpeg: -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i -)
let total = Int(duration * Double(FPS))
let bytesPerRow = W * 4
let data = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * H, alignment: 64)
let ctx = CGContext(data: data, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
let out = FileHandle.standardOutput
for f in 0..<total {
    render(ctx, Double(f) / Double(FPS))
    out.write(Data(bytesNoCopy: data, count: bytesPerRow * H, deallocator: .none))
    if f % 60 == 0 { FileHandle.standardError.write("frame \(f)/\(total)\n".data(using: .utf8)!) }
}
