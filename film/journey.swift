// Renders "From boards to the OR": the journey film. Chapter cards between three apps on one backdrop: Deck Tutor (the tour's
// own recordings, in its floating window), Residency (sections of the Duo film, rendered by duo.swift) and OMFS (recorded from
// the real app by recorder/omfs/shoot.cjs, in the same window). Same look and camera as tour.swift.
// Usage: swiftc -O -swift-version 5 journey.swift -o journey
//        ./journey <src dir> <fonts dir> [t0-t1] [every] | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <src dir> holds one folder of frames per shot: dt-home, dt-teach, dt-recall (3840x2400, the tour's), duo-map, duo-views
// (1920x1200: DUO_NO_CAPTIONS=1 ./duo ... 3.6-11.8 and 16.8-24.4, so the narrator speaks over clean shots), omfs-home, omfs-teach, omfs-record, omfs-review (3840x2400), orb-end, and the app icons
// icon-dt.png, icon-res.png, icon-omfs.png.
import Foundation
import CoreGraphics
import CoreText
import ImageIO

let args = CommandLine.arguments
let srcDir = args[1], fontsDir = args[2]
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)
let duration = 84.5   // story time; the film runs longer by the holds below

// Holds: each chapter card, once its words have landed, plays its quiet middle slowly so the narrator can introduce the app.
// Story time [at, at + span] fills span + add seconds of film. journey-score.swift shifts its events by the same holds.
let holds: [(at: Double, span: Double, add: Double)] = [(10.1, 0.5, 3.0), (28.1, 0.5, 4.0), (45.9, 0.5, 4.0)]
let filmDuration = duration + holds.reduce(0) { $0 + $1.add }
func storyTime(_ T: Double) -> Double {
    var t = T
    for h in holds {
        if t <= h.at { return t }
        if t < h.at + h.span + h.add { return h.at + (t - h.at) * h.span / (h.span + h.add) }
        t -= h.add
    }
    return t
}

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

enum Fill: Equatable { case white, soft, sheen, tint(UInt32) }
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double; var track: Double = -0.035 }

// One line of type, centred. White and soft lines arrive a word at a time; sheen lines arrive whole.
func drawLine(_ ctx: CGContext, _ l: Line, age: Double, out: Double) {
    let size = Double(CTFontGetSize(l.font))
    var color = rgb(0xf5f7fb)
    if l.fill == .soft { color = rgb(0x8f9bad) }
    if case .tint(let hex) = l.fill { color = rgb(hex) }
    let attrs: [CFString: Any] = [kCTFontAttributeName: l.font, kCTKernAttributeName: l.track * size, kCTForegroundColorAttributeName: color]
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
            let tw = t - Double(wordNo) * (size < 60 ? 0.045 : 0.075)   // small lines stagger tighter, so a tagline lands in time to be read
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
// A window shot plays its scene at film time minus `offset`; its camera keys are in scene time.
// A film shot plays already-rendered frames (the Duo film) full frame.
enum Look { case window([Key]); case film }
struct Shot { let clip: Clip; let t0, t1, offset: Double; let look: Look; let fadeIn, fadeOut: Double }
struct Chapter { let icon: CGImage; let num: String; let title: String; let app: String }
struct Card { let t0, t1: Double; let lines: [Line]; let orb: (clip: Clip, start: Double, y: Double, sphere: Double)?; let chapter: Chapter?; let fadeOut: Double }

let big = font("FKGroteskTrial-Medium.otf", 124), mid = font("FKGroteskTrial-Medium.otf", 98)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let kick = font("FKGroteskTrial-Medium.otf", 30)
func one(_ text: String, _ f: CTFont, delay: Double) -> [Line] { [Line(text: text, font: f, fill: .white, y: 600, delay: delay)] }
func icon(_ name: String) -> CGImage { loadImage(srcDir + "/" + name) }

// A chapter: the app's icon rises in, then the app's name in its own tint, the stage, and what the app is for.
func chapter(_ t0: Double, _ t1: Double, _ icon: CGImage, _ tint: UInt32, _ app: String, _ title: String, _ line: String) -> Card {
    Card(t0: t0, t1: t1, lines: [Line(text: app.uppercased(), font: kick, fill: .tint(tint), y: 560, delay: 0.3, track: 0.16),
                                 Line(text: title, font: big, fill: .sheen, y: 660, delay: 0.42),
                                 Line(text: line, font: sub, fill: .soft, y: 772, delay: 0.62)],
         orb: nil, chapter: Chapter(icon: icon, num: "", title: title, app: app), fadeOut: 0.32)
}

let cards = [
    Card(t0: 0, t1: 5.6, lines: [Line(text: "Boards.", font: big, fill: .white, y: 460, delay: 0.45),
                                 Line(text: "The Match.", font: big, fill: .white, y: 600, delay: 1.35),
                                 Line(text: "The OR.", font: big, fill: .sheen, y: 740, delay: 2.25)], orb: nil, chapter: nil, fadeOut: 0.4),
    Card(t0: 5.6, t1: 8.6, lines: [Line(text: "One suite for every", font: mid, fill: .white, y: 548, delay: 0.2),
                                   Line(text: "stage of training.", font: mid, fill: .soft, y: 666, delay: 0.6)], orb: nil, chapter: nil, fadeOut: 0.3),
    chapter(8.6, 11.0, icon("icon-dt.png"), 0xb2acfa, "Boards", "Deck Tutor", "The CBSE to get in. Then Step 1, in residency."),
    chapter(26.6, 29.0, icon("icon-res.png"), 0xb6b5fc, "The Match", "Residency", "Programs, interviews and deadlines in one place."),
    chapter(44.4, 46.8, icon("icon-omfs.png"), 0x8edbfb, "The OR", "OMFS", "Surgical anatomy, approaches and recorded lectures."),
    Card(t0: 58.8, t1: 60.8, lines: one("Record the lecture.", big, delay: 0.1), orb: nil, chapter: nil, fadeOut: 0.28),
    Card(t0: 70.2, t1: 72.0, lines: one("Keep what was said.", big, delay: 0.1), orb: nil, chapter: nil, fadeOut: 0.28),
    Card(t0: 75.9, t1: 78.9, lines: [Line(text: "From boards to the OR.", font: big, fill: .sheen, y: 600, delay: 0.25)], orb: nil, chapter: nil, fadeOut: 0.32),
    // The orb opens into its speaking wave over the wordmark, then settles.
    Card(t0: 78.9, t1: 84.5, lines: [Line(text: "archeus", font: word, fill: .sheen, y: 700, delay: 0.75),
                                     Line(text: "Deck Tutor  \u{00B7}  Residency  \u{00B7}  OMFS", font: sub, fill: .soft, y: 812, delay: 1.35)],
         orb: (Clip("orb-end", ext: "png", digits: 4, base: 0), 0.35, 455, 190), chapter: nil, fadeOut: 0),
]
func scene(_ name: String) -> Clip { Clip(name, ext: "jpg", digits: 5, base: 0) }
// The OMFS camera, in scene time over the 1280x800 page (set from the recorded frames).
enum OMFS {
    static let home = [Key(t: 0.9, x: 640, y: 400, z: 1.0), Key(t: 1.6, x: 640, y: 330, z: 1.24), Key(t: 2.6, x: 640, y: 380, z: 1.36),
                       Key(t: 4.6, x: 640, y: 385, z: 1.38), Key(t: 5.4, x: 640, y: 400, z: 1.04), Key(t: 6.3, x: 640, y: 400, z: 1.06)]
    static let teach = [Key(t: 0.2, x: 640, y: 400, z: 1.0), Key(t: 1.1, x: 640, y: 400, z: 1.0), Key(t: 2.5, x: 640, y: 446, z: 1.27),
                        Key(t: 6.8, x: 644, y: 452, z: 1.33)]
    static let record = [Key(t: 0.3, x: 640, y: 400, z: 1.0), Key(t: 1.2, x: 640, y: 400, z: 1.02), Key(t: 2.0, x: 604, y: 300, z: 1.5),
                         Key(t: 3.6, x: 604, y: 302, z: 1.52), Key(t: 4.4, x: 640, y: 400, z: 1.0), Key(t: 5.3, x: 880, y: 280, z: 1.75),
                         Key(t: 8.5, x: 884, y: 288, z: 1.82), Key(t: 9.3, x: 640, y: 400, z: 1.0)]
    static let review = [Key(t: 0.8, x: 640, y: 400, z: 1.0), Key(t: 1.6, x: 640, y: 390, z: 1.04), Key(t: 2.6, x: 600, y: 330, z: 1.32),
                         Key(t: 4.7, x: 560, y: 340, z: 1.38)]
}
let shots = [
    // Deck Tutor (the tour's recordings and camera): home and search, Teach, Recall.
    Shot(clip: scene("dt-home"), t0: 11.0, t1: 16.4, offset: 9.4, look: .window([
        Key(t: 1.6, x: 640, y: 330, z: 1.22), Key(t: 2.2, x: 640, y: 360, z: 1.3), Key(t: 3.3, x: 640, y: 420, z: 1.42),
        Key(t: 4.2, x: 640, y: 420, z: 1.42), Key(t: 5.0, x: 640, y: 400, z: 1.06), Key(t: 7.0, x: 640, y: 400, z: 1.1)]), fadeIn: 0.45, fadeOut: 0.22),
    Shot(clip: scene("dt-teach"), t0: 16.4, t1: 22.4, offset: 16.0333, look: .window([
        Key(t: 0.37, x: 640, y: 420, z: 1.02), Key(t: 1.0, x: 640, y: 420, z: 1.02), Key(t: 2.3, x: 610, y: 425, z: 1.26),
        Key(t: 7.57, x: 600, y: 422, z: 1.34)]), fadeIn: 0.3, fadeOut: 0.22),
    Shot(clip: scene("dt-recall"), t0: 22.4, t1: 26.6, offset: 22.2, look: .window([
        Key(t: 0.2, x: 640, y: 400, z: 1.0), Key(t: 0.9, x: 640, y: 400, z: 1.0), Key(t: 1.7, x: 640, y: 285, z: 1.42),
        Key(t: 4.4, x: 640, y: 280, z: 1.5)]), fadeIn: 0.3, fadeOut: 0.32),
    // Residency: the Duo film's map, then a program in depth and Compare.
    Shot(clip: scene("duo-map"), t0: 29.0, t1: 36.8, offset: 29.0, look: .film, fadeIn: 0.45, fadeOut: 0.4),
    Shot(clip: scene("duo-views"), t0: 36.8, t1: 44.4, offset: 36.2, look: .film, fadeIn: 0.4, fadeOut: 0.45),   // from just after the last caption leaves
    // OMFS: search to a slide, Teach, record a lecture, review the slides it drafted.
    Shot(clip: scene("omfs-home"), t0: 46.8, t1: 52.2, offset: 45.9, look: .window(OMFS.home), fadeIn: 0.45, fadeOut: 0.22),
    Shot(clip: scene("omfs-teach"), t0: 52.2, t1: 58.8, offset: 52.0, look: .window(OMFS.teach), fadeIn: 0.3, fadeOut: 0.28),
    Shot(clip: scene("omfs-record"), t0: 60.8, t1: 70.2, offset: 60.5, look: .window(OMFS.record), fadeIn: 0.3, fadeOut: 0.28),
    Shot(clip: scene("omfs-review"), t0: 72.0, t1: 75.9, offset: 71.2, look: .window(OMFS.review), fadeIn: 0.3, fadeOut: 0.32),
]

func drawChapterIcon(_ ctx: CGContext, _ c: Chapter, age: Double, out: Double) {
    let a = smooth(age / 0.55) * (1 - smooth(out))
    if a <= 0 { return }
    let size = 136.0 * mix(0.9, 1, easeOutQuint(age / 1.0)), cy = 420.0 + 24 * (1 - easeOutQuint(age / 1.0)) - 14 * smooth(out)
    ctx.saveGState(); ctx.setAlpha(a); ctx.interpolationQuality = .high
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: rgb(0x000000, 0.55))
    ctx.draw(c.icon, in: CGRect(x: Wd / 2 - size / 2, y: Hd - cy - size / 2, width: size, height: size))
    ctx.restoreGState()
}

// Light behind the work, in each app's tint (the site's --tint), crossfading at the chapter cards and drifting slowly.
let auras: [(t: Double, hex: UInt32)] = [(0, 0x1fbcf5), (8.6, 0xb2acfa), (26.6, 0xb6b5fc), (44.4, 0x8edbfb), (78.9, 0x1fbcf5)]
func auraGradient(_ hex: UInt32, _ a: Double) -> CGGradient {
    CGGradient(colorsSpace: space, colors: [rgb(hex, a), rgb(hex, a * 0.35), rgb(hex, 0)] as CFArray, locations: [0, 0.45, 1])!
}
func drawAura(_ ctx: CGContext, _ t: Double) {
    let inCard = cards.contains { t >= $0.t0 && t < $0.t1 } ? 1.0 : 0.0
    for (i, a) in auras.enumerated() {
        let next = i + 1 < auras.count ? auras[i + 1].t : duration + 9
        let w = smooth((t - a.t + 0.6) / 1.2) * (1 - smooth((t - next + 0.6) / 1.2))
        if w <= 0.001 { continue }
        let strength = w * (0.13 + 0.05 * inCard)
        let c1 = CGPoint(x: Wd * (0.5 + 0.05 * sin(t * 0.21)), y: Hd * (0.42 + 0.03 * cos(t * 0.17)))
        ctx.drawRadialGradient(auraGradient(a.hex, strength), startCenter: c1, startRadius: 0, endCenter: c1, endRadius: Wd * 0.55, options: [])
        let c2 = CGPoint(x: Wd * (0.18 + 0.04 * cos(t * 0.13)), y: Hd * (0.86 + 0.03 * sin(t * 0.19)))
        ctx.drawRadialGradient(auraGradient(a.hex, strength * 0.55), startCenter: c2, startRadius: 0, endCenter: c2, endRadius: Wd * 0.42, options: [])
    }
}
// Fine, still grain (a dither), so the dark gradients hold without banding after encoding. It stays put from frame to
// frame: moving grain made the encoder spend some 60 Mbit/s keeping the noise.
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

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    drawAura(ctx, t)
    for s in shots where t >= s.t0 && t < s.t1 {
        let a = min(smooth((t - s.t0) / s.fadeIn), smooth((s.t1 - t) / s.fadeOut))
        switch s.look {
        case .window(let keys):
            let enter = easeOutQuint((t - s.t0) / 1.1)
            var cam = camera(keys, t - s.offset)
            cam.y -= 34 * (1 - enter) / (cam.s / fit)
            drawWindow(ctx, s.clip.frame(t - s.offset), cam: cam, alpha: a, settle: mix(0.955, 1, enter))
        case .film:
            ctx.saveGState(); ctx.setAlpha(a); ctx.interpolationQuality = .high
            ctx.draw(s.clip.frame(t - s.offset), in: full); ctx.restoreGState()
        }
    }
    if let c = cards.first(where: { t >= $0.t0 && t < $0.t1 }) {
        let age = t - c.t0
        let out = c.fadeOut > 0 ? (t - (c.t1 - c.fadeOut)) / c.fadeOut : 0
        if let o = c.orb {
            let a = smooth(age / 0.6) * (1 - smooth(out))
            drawOrb(ctx, o.clip.frame(o.start + age), centerY: o.y, sphere: o.sphere * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: a)
        }
        if let ch = c.chapter { drawChapterIcon(ctx, ch, age: age, out: out) }
        for l in c.lines { drawLine(ctx, l, age: age, out: out) }
    }
    drawVignette(ctx)
    drawGrain(ctx)
    let fin = smooth(t / 0.5) * (1 - smooth((t - (duration - 0.9)) / 0.8))   // up from black, down to black
    if fin < 1 { ctx.setFillColor(rgb(0x000000, 1 - fin)); ctx.fill(full) }
}

// MARK: write raw BGRA frames to stdout (pipe into ffmpeg: -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i -)
var first = 0, last = Int(filmDuration * Double(FPS))   // frames are film time; render() takes story time
if args.count > 3 { let p = args[3].split(separator: "-").map { Double($0)! }; first = Int(p[0] * Double(FPS)); last = Int(p[1] * Double(FPS)) }
let step = args.count > 4 ? Int(args[4])! : 1
let bytesPerRow = W * 4
let data = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * H, alignment: 64)
let ctx = CGContext(data: data, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
let out = FileHandle.standardOutput
for f in stride(from: first, to: last, by: step) {
    autoreleasepool {
        render(ctx, storyTime(Double(f) / Double(FPS)))
        out.write(Data(bytesNoCopy: data, count: bytesPerRow * H, deallocator: .none))
    }
    if f % 60 == 0 { FileHandle.standardError.write("frame \(f)/\(last)\n".data(using: .utf8)!) }
}
