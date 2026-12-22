// Renders the Deck Tutor and OMFS films for iPhone and Mac: the real app on a Mac (frames recorded from the app's own
// page by recorder/tour/shoot.cjs and recorder/omfs/shoot.cjs, 3840x2400) and on iPhone Duo (the app's own screens on
// the capture Simulator), on one dark stage, with a camera that flies low over each screen and pulls back to show both.
// The MacBook is drawn here; the Duo is drone.swift's (the site's device art, the Simulator's screen masks).
// Usage: swiftc -O -swift-version 5 stage.swift -o stage
//        ./stage <dt|omfs> <assets> <fonts> <t0-t1> [step] | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <assets> holds bezel/ (as drone.swift), orb/orb-end/, mac/<scene>/<5-digit>.jpg and phone/<name>.png.
// STAGE_NO_CAPTIONS=1 leaves the captions out.
import Foundation
import CoreGraphics
import CoreText
import CoreImage
import ImageIO
import AppKit

let args = CommandLine.arguments
let film = args[1], assets = args[2], fontsDir = args[3]
let W = 1920, H = 1200, FPS = 30       // the film's own units; the picture is written outK times larger
let outK = Double(ProcessInfo.processInfo.environment["FILM_SCALE"] ?? "1.5")!, Wo = Int(1920 * outK), Ho = Int(1200 * outK)
let Wd = Double(W), Hd = Double(H)

// MARK: easing
func clamp(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(b, max(a, x)) }
func smooth(_ x: Double) -> Double { let t = clamp(x); return t * t * (3 - 2 * t) }
func smoother(_ x: Double) -> Double { let t = clamp(x); return t * t * t * (t * (6 * t - 15) + 10) }
func easeOutQuint(_ x: Double) -> Double { let t = clamp(x); return 1 - pow(1 - t, 5) }
func easeInOutCubic(_ x: Double) -> Double { let t = clamp(x); return t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }
func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

// MARK: assets
func font(_ file: String, _ size: Double) -> CTFont {
    let url = URL(fileURLWithPath: fontsDir).appendingPathComponent(file) as CFURL
    let descs = CTFontManagerCreateFontDescriptorsFromURL(url) as! [CTFontDescriptor]
    return CTFontCreateWithFontDescriptor(descs[0], size, nil)
}
func loadImage(_ path: String) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
    else { fatalError("cannot read " + path) }
    return img
}
// A folder of numbered frames at 30 fps; `frame(t)` is the frame at t seconds into it (held at its ends).
final class Clip {
    let dir: String, count: Int, ext: String, digits: Int, names: [String]
    var cache: (Int, CGImage)? = nil
    init(_ dir: String, ext: String, digits: Int) {
        self.dir = dir; self.ext = ext; self.digits = digits
        names = (try? FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix("." + ext) && !$0.contains(" ") }.sorted()) ?? []  // a space: iCloud's "00012 2.jpg" copies
        count = names.count
        if count == 0 { fatalError("no frames in " + dir) }
    }
    func frame(_ t: Double) -> CGImage {
        let i = min(max(Int((t * Double(FPS)).rounded()), 0), count - 1)
        if let c = cache, c.0 == i { return c.1 }
        let img = loadImage(dir + "/" + names[i])
        cache = (i, img)
        return img
    }
}
let orbEnd = Clip(assets + "/orb/orb-end", ext: "png", digits: 4)
var macClips: [String: Clip] = [:]
func macClip(_ name: String) -> Clip {
    if let c = macClips[name] { return c }
    let c = Clip(assets + "/mac/" + name, ext: "jpg", digits: 5); macClips[name] = c; return c
}

func rgb(_ hex: UInt32, _ a: Double = 1) -> CGColor {
    CGColor(srgbRed: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: a)
}
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let sheenStops: [(Double, UInt32)] = [(0, 0xc1ae80), (0.09, 0xf4ecda), (0.19, 0xffffff), (0.29, 0xd3ded5), (0.43, 0x9ec3e8),
    (0.55, 0xffffff), (0.61, 0xffffff), (0.72, 0xdccfa6), (0.83, 0xa9c5e2), (0.93, 0xf1e7d0), (1, 0xc0b186)]
let sheen = CGGradient(colorsSpace: space, colors: sheenStops.map { rgb($0.1) } as CFArray, locations: sheenStops.map { CGFloat($0.0) })!
let backdrop = CGGradient(colorsSpace: space, colors: [rgb(0x131b2a), rgb(0x090d15), rgb(0x020304)] as CFArray, locations: [0, 0.55, 1])!
let orbGlow = CGGradient(colorsSpace: space, colors: [rgb(0x1fbcf5, 0.16), rgb(0x1fbcf5, 0.05), rgb(0x1fbcf5, 0)] as CFArray, locations: [0, 0.5, 1])!
let vignette = CGGradient(colorsSpace: space, colors: [rgb(0x000000, 0), rgb(0x000000, 0), rgb(0x000000, 0.34)] as CFArray, locations: [0, 0.6, 1])!
let full = CGRect(x: 0, y: 0, width: Wd, height: Hd)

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
    if ProcessInfo.processInfo.environment["STAGE_BARE"] != nil { return }     // the suite film (journey.swift) lays its own over these
    ctx.saveGState(); ctx.interpolationQuality = .none
    ctx.draw(grain, in: CGRect(x: 0, y: 0, width: 256, height: 256), byTiling: true)
    ctx.restoreGState()
}

// MARK: type
enum Fill: Equatable { case white, soft, sheen, tint(UInt32) }
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double; var x: Double? = nil; var track: Double? = nil }
// One line of type, centred. White and soft lines arrive a word at a time; sheen lines arrive whole.
func drawLine(_ ctx: CGContext, _ l: Line, age: Double, out: Double) {
    let size = Double(CTFontGetSize(l.font))
    var color: CGColor = l.fill == .soft ? rgb(0x8f9bad) : rgb(0xf5f7fb)
    if case .tint(let hex) = l.fill { color = rgb(hex) }
    let attrs: [CFString: Any] = [kCTFontAttributeName: l.font, kCTKernAttributeName: (l.track ?? -0.035) * size, kCTForegroundColorAttributeName: color]
    let whole = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, l.text as CFString, attrs as CFDictionary))
    var ascent: CGFloat = 0, descent: CGFloat = 0
    let width = Double(CTLineGetTypographicBounds(whole, &ascent, &descent, nil))
    let t = age - l.delay
    let leave = smooth(out)
    if t <= 0 || leave >= 1 { return }
    let x = l.x ?? (Wd - width) / 2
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

// MARK: space and camera
// World px: x right, y down, z toward the camera. The camera looks at `at` from D = F / k away, turned by yaw (about the
// vertical) and pitch (about the horizontal); ox, oy shift the picture. It renders at twice the film's size (SS).
let SS = 2.0
let Ws = Wd * SS, Hs = Hd * SS
let ci = CIContext(options: [.workingColorSpace: space, .outputColorSpace: space, .cacheIntermediates: false])
func ciImage(_ path: String) -> CIImage { CIImage(cgImage: loadImage(path)) }
func bake(_ img: CIImage) -> CIImage { CIImage(cgImage: ci.createCGImage(img, from: img.extent)!) }

struct V3 { var x, y, z: Double }
func + (a: V3, b: V3) -> V3 { V3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
func - (a: V3, b: V3) -> V3 { V3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
func * (a: V3, s: Double) -> V3 { V3(x: a.x * s, y: a.y * s, z: a.z * s) }
func vmix(_ a: V3, _ b: V3, _ t: Double) -> V3 { a + (b - a) * t }
func rotY(_ v: V3, _ deg: Double) -> V3 { let a = deg * .pi / 180; return V3(x: v.x * cos(a) + v.z * sin(a), y: v.y, z: -v.x * sin(a) + v.z * cos(a)) }
func rotX(_ v: V3, _ deg: Double) -> V3 { let a = deg * .pi / 180; return V3(x: v.x, y: v.y * cos(a) - v.z * sin(a), z: v.y * sin(a) + v.z * cos(a)) }
func rotZ(_ v: V3, _ deg: Double) -> V3 { let a = deg * .pi / 180; return V3(x: v.x * cos(a) - v.y * sin(a), y: v.x * sin(a) + v.y * cos(a), z: v.z) }

struct Cam { var at: V3; var k, yaw, pitch, roll, ox, oy: Double }
let F = 2300.0
func view(_ p: V3, _ c: Cam) -> V3 { rotZ(rotX(rotY(p - c.at, c.yaw), c.pitch), c.roll) }
func project(_ p: V3, _ c: Cam) -> CGPoint {
    let r = view(p, c), D = F / c.k
    let s = F / max(D - r.z, 40)
    return CGPoint(x: SS * (Wd / 2 + c.ox + r.x * s), y: SS * (Hd / 2 + c.oy + r.y * s))
}
func depth(_ p: V3, _ c: Cam) -> Double { F / c.k - view(p, c).z }      // distance from the lens along its axis

func area(_ q: [CGPoint]) -> Double {
    var s = 0.0
    for i in 0..<4 { let a = q[i], b = q[(i + 1) % 4]; s += Double(a.x * b.y - b.x * a.y) }
    return s / 2
}
func prescale(_ img: CIImage, _ q: [CGPoint]) -> CIImage {
    func d(_ a: CGPoint, _ b: CGPoint) -> Double { hypot(Double(a.x - b.x), Double(a.y - b.y)) }
    let s = max(max(d(q[0], q[1]), d(q[3], q[2])) / Double(img.extent.width), max(d(q[0], q[3]), d(q[1], q[2])) / Double(img.extent.height))
    if s >= 0.75 { return img }
    let base = img.transformed(by: CGAffineTransform(translationX: -img.extent.minX, y: -img.extent.minY))
    return base.applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: min(1, s * 1.3), kCIInputAspectRatioKey: 1])
}
func place(_ img: CIImage, _ q: [CGPoint]) -> CIImage {
    let v = q.map { CIVector(x: $0.x, y: CGFloat(Hs) - $0.y) }
    return prescale(img, q).applyingFilter("CIPerspectiveTransform", parameters: ["inputTopLeft": v[0], "inputTopRight": v[1], "inputBottomRight": v[2], "inputBottomLeft": v[3]])
}
func shade(_ img: CIImage, _ f: Double, alpha: Double = 1) -> CIImage {
    let g = CGFloat(f)
    return img.applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: g, y: 0, z: 0, w: 0),
        "inputGVector": CIVector(x: 0, y: g, z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: g, w: 0),
        "inputAVector": CIVector(x: 0, y: 0, z: 0, w: CGFloat(alpha))])
}
// A rectangle of an image (its own px, top-left origin) carried by `map` into the frame. Cut down first when only part
// of it can be in frame, so a 4K screen costs no more than it shows.
func quad(_ r: CGRect, _ map: (Double, Double) -> V3, _ c: Cam) -> [CGPoint] {
    [map(r.minX, r.minY), map(r.maxX, r.minY), map(r.maxX, r.maxY), map(r.minX, r.maxY)].map { project($0, c) }
}
let frameRect = CGRect(x: 0, y: 0, width: Ws, height: Hs)
func layer(_ img: CIImage, _ map: @escaping (Double, Double) -> V3, _ c: Cam, light: Double = 1) -> CIImage {
    let w = Double(img.extent.width), h = Double(img.extent.height)
    // keep the part of the image whose corners land near the frame: a coarse grid, then its bounding box
    var lo = (x: w, y: h), hi = (x: 0.0, y: 0.0), any = false
    let n = 12
    for i in 0...n { for j in 0...n {
        let u = w * Double(i) / Double(n), v = h * Double(j) / Double(n)
        let p = project(map(u, v), c)
        if p.x > -0.25 * Ws && p.x < 1.25 * Ws && p.y > -0.25 * Hs && p.y < 1.25 * Hs {
            lo = (min(lo.x, u), min(lo.y, v)); hi = (max(hi.x, u), max(hi.y, v)); any = true
        }
    } }
    if !any { return CIImage.empty() }
    let pad = w / Double(n)
    let r = CGRect(x: max(0, lo.x - pad), y: max(0, lo.y - pad), width: 0, height: 0)
    let rr = CGRect(x: r.minX, y: r.minY, width: min(w, hi.x + pad) - r.minX, height: min(h, hi.y + pad) - r.minY)
    let cut = img.cropped(to: CGRect(x: rr.minX, y: h - rr.maxY, width: rr.width, height: rr.height))
        .transformed(by: CGAffineTransform(translationX: -rr.minX, y: -(h - rr.maxY)))
    let lit = light == 1 ? cut : shade(cut, light)
    return place(lit, quad(rr, map, c)).cropped(to: frameRect)
}

// The same for a surface the camera flies low over, part of it behind the lens: it goes in tiles, and a tile not wholly
// in front of the lens is left out (it is out of the picture, under or behind the camera).
func safeLayer(_ img: CIImage, _ map: @escaping (Double, Double) -> V3, _ c: Cam, light: Double = 1) -> CIImage {
    let w = Double(img.extent.width), h = Double(img.extent.height)
    if [map(0, 0), map(w, 0), map(w, h), map(0, h)].allSatisfy({ depth($0, c) > 60 }) { return layer(img, map, c, light: light) }
    let lit = light == 1 ? img : shade(img, light)
    var out = CIImage.empty()
    let nx = 14, ny = 20
    for i in 0..<nx { for j in 0..<ny {
        let x0 = w * Double(i) / Double(nx), x1 = w * Double(i + 1) / Double(nx), y0 = h * Double(j) / Double(ny), y1 = h * Double(j + 1) / Double(ny)
        let r = CGRect(x: x0 - 1.5, y: y0 - 1.5, width: x1 - x0 + 3, height: y1 - y0 + 3).intersection(CGRect(x: 0, y: 0, width: w, height: h))
        let cs = [map(r.minX, r.minY), map(r.maxX, r.minY), map(r.maxX, r.maxY), map(r.minX, r.maxY)]
        guard cs.allSatisfy({ depth($0, c) > 60 }) else { continue }
        let q = cs.map { project($0, c) }
        if q.allSatisfy({ $0.x < 0 }) || q.allSatisfy({ $0.x > Ws }) || q.allSatisfy({ $0.y < 0 }) || q.allSatisfy({ $0.y > Hs }) { continue }
        let tile = lit.cropped(to: CGRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height))
            .transformed(by: CGAffineTransform(translationX: -r.minX, y: -(h - r.maxY)))
        out = place(tile, q).cropped(to: frameRect).composited(over: out)
    } }
    return out
}

// MARK: the Duo
// The real iPhone Duo (iPhone19,4), at the Simulator's 460 px an inch (18.11 px a mm). Apple's tech specs: open it is
// 164.6 x 117.8 x 5.2 mm (2981 x 2133 px, 94 px deep), folded 84.1 x 117.8 x 11.3 mm. The inner screen (2853 x 2007 px)
// sits 64 px in from every edge, its corners and the cover screen's (1398 x 2034 px, 50 px from the hinge, 49 from the
// top, on the back of the half that folds) are Apple's own masks from the device type. Each half is a solid: its glass
// face, a titanium band round its three outer sides lit as the light and the lens find it, and the hinge's spine, which
// shows as the phone folds. Device space: the open phone's face, the hinge x = 1490.5; the half left of it folds over.
// Residency's film keeps drone.swift's earlier art (3093x2247, hinge 1546, inner screen at (120, 120), cover art 1574x2194
// with its hinge edge at x = 36, 26 px lower, its screen at (88, 80)): its ending joins drone.swift's picture.
func screenInto(_ art: CIImage, _ shot: CIImage, _ mask: CIImage, left: Double, top: Double) -> CIImage {
    let y = art.extent.height - top - shot.extent.height
    let m = mask.transformed(by: CGAffineTransform(scaleX: shot.extent.width / mask.extent.width, y: shot.extent.height / mask.extent.height))
        .applyingFilter("CIMorphologyMinimum", parameters: ["inputRadius": 1.5])
        .applyingFilter("CIMaskToAlpha")          // the masks are grey (white is screen), with no alpha of their own
        .transformed(by: CGAffineTransform(translationX: left, y: y))
    return shot.transformed(by: CGAffineTransform(translationX: left, y: y))
        .applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: art, kCIInputMaskImageKey: m]).cropped(to: art.extent)
}
let realDuo = true
let duoT = 94.0, duoGap = 16.0, duoR = 236.0, duoRim = 9.0      // a half's depth, the space folded, the corner, the rim
// A half's outline as a path (top-left origin): the hinge side square, the free side (right) rounded.
func halfPath(_ w: Double, _ h: Double, _ r: Double, roundLeft: Bool) -> CGPath {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: roundLeft ? r : 0, y: 0))
    p.addLine(to: CGPoint(x: w - r, y: 0))
    p.addArc(tangent1End: CGPoint(x: w, y: 0), tangent2End: CGPoint(x: w, y: r), radius: r)
    p.addLine(to: CGPoint(x: w, y: h - r))
    p.addArc(tangent1End: CGPoint(x: w, y: h), tangent2End: CGPoint(x: w - r, y: h), radius: r)
    if roundLeft {
        p.addLine(to: CGPoint(x: r, y: h))
        p.addArc(tangent1End: CGPoint(x: 0, y: h), tangent2End: CGPoint(x: 0, y: h - r), radius: r)
        p.addLine(to: CGPoint(x: 0, y: r))
        p.addArc(tangent1End: CGPoint(x: 0, y: 0), tangent2End: CGPoint(x: r, y: 0), radius: r)
    } else { p.addLine(to: CGPoint(x: 0, y: h)) }
    p.closeSubpath()
    return p
}
// A face of the phone: its titanium rim (lit from above), then black glass to the edge of the screen.
func duoFaceArt(_ w: Double, _ h: Double, roundLeft: Bool, crease: Double?) -> CIImage {
    cgImage(Int(w), Int(h)) { c in
        let outer = halfPath(w, h, duoR, roundLeft: roundLeft)
        c.saveGState(); c.addPath(outer); c.clip()
        c.drawLinearGradient(grad([(0, 0x5a7192, 1), (0.45, 0x2a3a52, 1), (1, 0x182234, 1)]), start: .zero, end: CGPoint(x: 0, y: h), options: [])
        c.restoreGState()
        let inner = halfPath(w - duoRim * (roundLeft ? 2 : 1), h - duoRim * 2, duoR - duoRim, roundLeft: roundLeft)
        c.saveGState(); c.translateBy(x: roundLeft ? duoRim : 0, y: duoRim)
        c.addPath(inner); c.setFillColor(rgb(0x050507)); c.fillPath()
        c.restoreGState()
        if let x = crease {                                   // the hinge's seam in the rim, top and bottom
            c.setFillColor(rgb(0x0e131c)); c.fill(CGRect(x: x - 2, y: 0, width: 4, height: duoRim)); c.fill(CGRect(x: x - 2, y: h - duoRim, width: 4, height: duoRim))
        }
    }
}
let mockInner = realDuo ? duoFaceArt(2981, 2133, roundLeft: true, crease: 1490.5) : ciImage(assets + "/bezel/mock-inner.png")
// the cover is the back of the half that folds: drawn as seen from behind, its hinge edge on the left
let mockOuter = realDuo ? duoFaceArt(1490, 2133, roundLeft: false, crease: nil) : ciImage(assets + "/bezel/mock-outer.png")
let coverMask = ciImage(assets + "/bezel/mask0.png")
let innerMaskR = ciImage(assets + "/bezel/mask1.png").oriented(.right)
let innerMask = innerMaskR.transformed(by: CGAffineTransform(translationX: -innerMaskR.extent.minX, y: -innerMaskR.extent.minY))
let hinge = realDuo ? 1490.5 : 1546.0, innerH = mockInner.extent.height, innerW = mockInner.extent.width
let coverH = mockOuter.extent.height, coverW = mockOuter.extent.width
let coverHingeX = realDuo ? 0.0 : 36.0, coverDrop = realDuo ? 0.0 : 26.0, freeEdge = 1488.0
let duoCY = realDuo ? 1066.5 : 1123.0
let innerLeft = realDuo ? 64.0 : 120.0, innerTop = realDuo ? 63.0 : 120.0
let coverLeft = realDuo ? 50.0 : 88.0, coverTop = realDuo ? 49.0 : 80.0
var innerFaces: [String: CIImage] = [:], coverFaces: [String: CIImage] = [:]
// A screen of the phone: a PNG, or a JPEG (the frames of a recorded take, `name-000.jpg` on, at 30 fps).
func phoneFile(_ name: String) -> String {
    let png = assets + "/phone/" + name + ".png"
    return FileManager.default.fileExists(atPath: png) ? png : assets + "/phone/" + name + ".jpg"
}
// The frame of a take at t s into it, held at its ends: `take("tf-scroll", t - 51.0, 137)`.
func take(_ name: String, _ t: Double, _ last: Int) -> String {
    name + "-" + String(format: "%03d", min(last, max(0, Int((t * 30).rounded()))))
}
// The days scrolling, `tf-scroll` 0 to 19 with nine in-between pictures to each step (film/recorder/omfs/timefold.md), so
// every film frame moves. `x` 0 to 1; the scroll starts and lands softly (the take itself starts slowly: its way goes
// as about the cube of its time).
func scrolled(_ d: inout Duo, _ x: Double) {
    let at = 190 * pow(smoother(x), 0.31), n = min(189, Int(at))
    d.inner = String(format: "tf-fine-%03d", n); d.innerB = String(format: "tf-fine-%03d", n + 1); d.innerMix = at - Double(n)
}
// A screen between two of the app's own: "push:A>B@s" slides B in from the right over A, as a navigation push does
// (the rail stays); "scroll:A>B@s" scrolls the lecture's transcript from where A has it to where B has it, under B's
// player, as playback follows the lecture. Each is made per frame from the two screenshots, so nothing double-exposes.
func phoneShot(_ name: String) -> CIImage {
    guard let colon = name.firstIndex(of: ":"), let gt = name.firstIndex(of: ">"), let at = name.firstIndex(of: "@") else {
        return ciImage(phoneFile(name)) }
    let kind = String(name[..<colon]), a = ciImage(phoneFile(String(name[name.index(after: colon)..<gt])))
    let b = ciImage(phoneFile(String(name[name.index(after: gt)..<at]))), t = Double(name[name.index(after: at)...]) ?? 1
    let H = Double(b.extent.height)
    func moved(_ i: CIImage, _ x: Double, _ y: Double) -> CIImage { i.transformed(by: CGAffineTransform(translationX: x, y: y)) }
    if kind == "push" {
        let X = b.extent.width > 2000 ? 2615.0 : 1165.0         // the rail, right of this, stays (open, or on the cover)
        let under = shade(moved(a, -0.3 * X * t, 0), 1 - 0.4 * t).cropped(to: CGRect(x: 0, y: 0, width: X, height: H))
        let over = moved(b, X * (1 - t), 0).cropped(to: CGRect(x: 0, y: 0, width: X, height: H))
        return over.composited(over: under).composited(over: b).cropped(to: b.extent)
    }
    // scroll: the transcript column moves up by D px (the same paragraph's place in A and in B); the player is B's
    let D = 989.0, colW = 1705.0, playerTop = 1380.0, off = D * t      // cut above the player's shadow
    // the two meet in a soft 300 px band, the same words in both, so the screen's own fixed gradient shows no step
    let lower = moved(b, 0, off - D).cropped(to: CGRect(x: 0, y: 0, width: colW, height: H))
    let seam = H - playerTop + off                              // y up: A is above this
    let fade = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: seam), "inputPoint1": CIVector(x: 0, y: seam + 300),
        "inputColor0": CIColor(red: 0, green: 0, blue: 0, alpha: 0), "inputColor1": CIColor(red: 1, green: 1, blue: 1, alpha: 1)])!.outputImage!
    let upper = moved(a, 0, off).cropped(to: CGRect(x: 0, y: seam, width: colW, height: playerTop - off))
        .applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: CIImage.empty(), kCIInputMaskImageKey: fade])
    let player = CGRect(x: 370, y: H - 1893, width: 1862, height: 422)
    let mask = cgImage(Int(b.extent.width), Int(H)) { c in
        c.setFillColor(rgb(0xffffff)); c.addPath(rounded(CGRect(x: player.minX, y: 1471, width: player.width, height: player.height), 62)); c.fillPath() }
    let bar = b.applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: CIImage.empty(), kCIInputMaskImageKey: mask])
    return bar.composited(over: upper.composited(over: lower)).composited(over: b).cropped(to: b.extent)
}
func innerFace(_ name: String) -> CIImage {
    if name.contains(":") { return bake(screenInto(mockInner, phoneShot(name), innerMask, left: innerLeft, top: innerTop)) }
    if let f = innerFaces[name] { return f }
    if innerFaces.count > 3 { innerFaces.removeAll() }
    let f = bake(screenInto(mockInner, ciImage(phoneFile(name)), innerMask, left: innerLeft, top: innerTop))
    innerFaces[name] = f; return f
}
func coverFace(_ name: String) -> CIImage {
    if name == "incision" { return bake(screenInto(mockOuter, incisionTexture(), coverMask, left: coverLeft, top: coverTop)) }
    if name.hasPrefix("mark|") { return bake(screenInto(mockOuter, markedShot(name), coverMask, left: coverLeft, top: coverTop)) }
    if let f = coverFaces[name] { return f }
    if coverFaces.count > 3 { coverFaces.removeAll() }
    let f = bake(screenInto(mockOuter, name.contains(":") ? phoneShot(name) : ciImage(phoneFile(name)), coverMask, left: coverLeft, top: coverTop))
    if !name.contains(":") { coverFaces[name] = f }
    return f
}
let edgeArt: CIImage = {
    let g = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 64, y: 0),
        "inputColor0": CIColor(red: 0.12, green: 0.14, blue: 0.19), "inputColor1": CIColor(red: 0.47, green: 0.55, blue: 0.68)])!.outputImage!
    let h = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 64, y: 0), "inputPoint1": CIVector(x: 128, y: 0),
        "inputColor0": CIColor(red: 0.47, green: 0.55, blue: 0.68), "inputColor1": CIColor(red: 0.08, green: 0.1, blue: 0.14)])!.outputImage!
    return bake(h.cropped(to: CGRect(x: 64, y: 0, width: 64, height: 512)).composited(over: g.cropped(to: CGRect(x: 0, y: 0, width: 64, height: 512))))
}()
let hingeShadow = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 900, y: 0),
    "inputColor0": CIColor(red: 1, green: 1, blue: 1), "inputColor1": CIColor(red: 0, green: 0, blue: 0)])!.outputImage!

// Where the Duo is: its centre (device (hinge, duoCY)) at `pos`, `scale` world px per device px, turned by yaw and roll.
// The inner screen's content: a still, or a crossfade between two. `theta` 0 = folded (the cover faces the camera).
// `tilt` lays it back (degrees about its own horizontal): 90 is flat on its back, the screen facing up.
struct Duo { var pos: V3; var scale = 0.9; var yaw = 0.0; var roll = 0.0; var tilt = 0.0; var theta = 180.0
             var inner = ""; var innerB = ""; var innerMix = 0.0; var cover = ""; var coverB = ""; var coverMix = 0.0
             var floor: Double? = nil   // the world y of the desk it stands or lies on, if it does
             func tilted(_ a: Double) -> Duo { var d = self; d.tilt = a; return d } }
func duoWorld(_ d: Duo) -> (V3) -> V3 {
    { p in rotY(rotX(rotZ(V3(x: p.x - hinge, y: p.y - duoCY, z: p.z) * d.scale, d.roll), d.tilt), d.yaw) + d.pos }
}
func fold(_ u: Double, _ v: Double, _ theta: Double, back: Double = 0) -> V3 {
    let th = theta * .pi / 180
    return V3(x: hinge + u * cos(th) + back * sin(th), y: v, z: u * sin(th) - back * cos(th))
}
func mixed(_ a: CIImage, _ b: CIImage?, _ t: Double) -> CIImage {
    guard let b = b, t > 0.001 else { return a }
    if t >= 0.999 { return b }
    return shade(b, 1, alpha: t).composited(over: shade(a, 1, alpha: 1)).cropped(to: a.extent)
}
// The real Duo's solid. A point of the half that folds: `u` px from the hinge, `v` down, `dd` deep behind its face. It
// turns about an axis on the face, half the space between the folded halves above it: open (theta 180) it lies left
// of the hinge, folded (0) over the other half, its back (the cover) up.
func fold3(_ u: Double, _ v: Double, _ theta: Double, _ dd: Double) -> V3 {
    let th = theta * .pi / 180, g = duoGap / 2
    return V3(x: hinge + u * cos(th) - (dd + g) * sin(th), y: v, z: g + u * sin(th) + (dd + g) * cos(th))
}
func vdot(_ a: V3, _ b: V3) -> Double { a.x * b.x + a.y * b.y + a.z * b.z }
func vunit(_ a: V3) -> V3 { a * (1 / max(1e-9, sqrt(vdot(a, a)))) }
func camEye(_ c: Cam) -> V3 { c.at + rotY(rotX(rotZ(V3(x: 0, y: 0, z: F / c.k), -c.roll), -c.pitch), -c.yaw) }
// Titanium as the key light (high, left, in front) and the lens find it.
func titanium(_ n: V3, _ toEye: V3, dark: Double = 1) -> CGColor {
    let nn = vunit(n), e = vunit(toEye), L = vunit(V3(x: -0.35, y: -0.85, z: 0.45))
    let diff = max(0, vdot(nn, L))
    let r = nn * (2 * vdot(nn, e)) - e
    // the edge mirrors what it faces: the softbox overhead, the dark floor below
    let sky = smooth(max(0, min(1, (-r.y + 0.15) / 0.6)))
    let spec = pow(max(0, vdot(r, L)), 18), rim = pow(1 - max(0, vdot(nn, e)), 2.5) * sky
    let up = max(0, -nn.y)                                   // the sky above (the studio's softbox) and the dark below
    // Night Sky titanium, as in the Duo's own art: a deep navy body (#1a222f) and a pale blue where it turns to the light
    // (#8cabd4)
    let body = (0.38 + 0.55 * diff + 0.35 * up) * dark, glint = (1.15 * spec + 0.4 * rim + 0.12 * up) * dark
    return CGColor(srgbRed: min(1, 0.098 * body + 0.55 * glint), green: min(1, 0.13 * body + 0.67 * glint),
                   blue: min(1, 0.19 * body + 0.83 * glint), alpha: 1)
}
// The polished edge where the glass meets the band: brighter where it turns toward the light.
func chamfer(_ n: V3, _ toEye: V3) -> CGColor {
    let nn = vunit(n), e = vunit(toEye), L = vunit(V3(x: -0.35, y: -0.85, z: 0.45))
    let h = vunit(L + e)
    let k = 0.35 + 0.9 * pow(max(0, vdot(nn, h)), 6) + 0.3 * max(0, -nn.y)
    return CGColor(srgbRed: min(1, 0.55 * k), green: min(1, 0.67 * k), blue: min(1, 0.83 * k), alpha: 0.9)
}
// Polygons in the frame's px (top-left origin), filled in one picture.
func polys(_ ps: [([CGPoint], CGColor)], lines: [([CGPoint], CGColor)] = [], width: Double = 0) -> CIImage {
    var x0 = Double.infinity, y0 = Double.infinity, x1 = -Double.infinity, y1 = -Double.infinity
    for (q, _) in ps + lines { for p in q { x0 = min(x0, Double(p.x)); y0 = min(y0, Double(p.y)); x1 = max(x1, Double(p.x)); y1 = max(y1, Double(p.y)) } }
    x0 = floor(max(-8, x0)); y0 = floor(max(-8, y0)); x1 = ceil(min(Ws + 8, x1)); y1 = ceil(min(Hs + 8, y1))
    guard x1 - x0 >= 1, y1 - y0 >= 1 else { return CIImage.empty() }
    return cgImage(Int(x1 - x0), Int(y1 - y0)) { c in
        c.translateBy(x: -x0, y: -y0)
        c.setLineWidth(1.4); c.setLineJoin(.round)
        for (q, col) in ps {
            c.beginPath(); c.addLines(between: q); c.closePath()
            c.setFillColor(col); c.setStrokeColor(col); c.drawPath(using: .fillStroke)
        }
        c.setLineWidth(width); c.setLineCap(.round)
        for (q, col) in lines { c.beginPath(); c.addLines(between: q); c.setStrokeColor(col); c.strokePath() }
    }.transformed(by: CGAffineTransform(translationX: x0, y: Hs - y1))
}
// A half's three outer sides, from the hinge at the top round to the hinge at the bottom: (u, v) and the outward normal.
let duoHalfW = 1490.5
let duoOutline: [(Double, Double, Double, Double)] = {
    var o: [(Double, Double, Double, Double)] = []
    let w = duoHalfW, h = 2133.0, r = duoR
    for i in 0..<6 { o.append((Double(i) / 6 * (w - r), 0, 0, -1)) }
    for i in 0...18 { let a = -Double.pi / 2 + Double(i) / 18 * Double.pi / 2; o.append((w - r + r * cos(a), r + r * sin(a), cos(a), sin(a))) }
    for i in 1..<8 { o.append((w, r + Double(i) / 8 * (h - 2 * r), 1, 0)) }
    for i in 0...18 { let a = Double(i) / 18 * Double.pi / 2; o.append((w - r + r * cos(a), h - r + r * sin(a), cos(a), sin(a))) }
    for i in 1...6 { o.append((w - r - Double(i) / 6 * (w - r), h, 0, 1)) }
    return o
}()
func duoLayer(_ d: Duo, _ c: Cam) -> CIImage { realDuo ? duoSolid(d, c) : duoLayerOld(d, c) }
func duoSolid(_ d: Duo, _ c: Cam) -> CIImage {
    let w = duoWorld(d), eye = camEye(c), T = duoT, H = 2133.0
    let th = d.theta * .pi / 180
    func rot(_ v: V3) -> V3 { rotY(rotX(rotZ(v, d.roll), d.tilt), d.yaw) }
    func sees(_ p: V3, _ n: V3) -> Bool { vdot(n, eye - p) > 0 }
    func front(_ ps: [V3]) -> Bool { ps.allSatisfy { depth($0, c) > 30 } }
    let innerImg: CIImage = d.inner.isEmpty ? mockInner : mixed(innerFace(d.inner), d.innerB.isEmpty ? nil : innerFace(d.innerB), d.innerMix)
    let coverImg: CIImage? = d.cover.isEmpty ? nil : mixed(coverFace(d.cover), d.coverB.isEmpty ? nil : coverFace(d.coverB), d.coverMix)
    // the two halves: a point (u from the hinge, v, dd deep) and the world direction of u
    let sP = { (u: Double, v: Double, dd: Double) in w(V3(x: hinge + u, y: v, z: -dd)) }
    let fP = { (u: Double, v: Double, dd: Double) in w(fold3(u, v, d.theta, dd)) }
    let sU = rot(V3(x: 1, y: 0, z: 0)), fU = rot(V3(x: cos(th), y: 0, z: sin(th))), vY = rot(V3(x: 0, y: 1, z: 0))
    func band(_ P: @escaping (Double, Double, Double) -> V3, _ U: V3, _ face: V3, buttons: Bool = false) -> CIImage {
        var q: [([CGPoint], CGColor)] = [], e: [([CGPoint], CGColor)] = []
        // the side is flat in the middle and rounds over into the glass and into the back: each strip lit by its own normal
        let strips: [(Double, Double, Double)] = [(0, 0.07, 0.9), (0.07, 0.16, 0.62), (0.16, 0.27, 0.3), (0.27, 0.73, 0),
                                                  (0.73, 0.84, -0.3), (0.84, 0.93, -0.62), (0.93, 1, -0.9)]
        for i in 0..<(duoOutline.count - 1) {
            let a = duoOutline[i], b = duoOutline[i + 1]
            let n0 = U * ((a.2 + b.2) / 2) + vY * ((a.3 + b.3) / 2)
            for (z0, z1, lean) in strips {
                let n = vunit(n0 * (1 - abs(lean) * 0.55) + face * lean)
                let m = P((a.0 + b.0) / 2, (a.1 + b.1) / 2, T * (z0 + z1) / 2)
                let corners = [P(a.0, a.1, T * z0), P(b.0, b.1, T * z0), P(b.0, b.1, T * z1), P(a.0, a.1, T * z1)]
                guard sees(m, n), front(corners) else { continue }
                q.append((corners.map { project($0, c) }, titanium(n, eye - m)))
            }
            let m = P((a.0 + b.0) / 2, (a.1 + b.1) / 2, 0)
            if sees(m, vunit(n0 + face)), front([P(a.0, a.1, 1), P(b.0, b.1, 1)]) { e.append(([P(a.0, a.1, 1), P(b.0, b.1, 1)].map { project($0, c) }, chamfer(vunit(n0 + face * 0.7), eye - m))) }
        }
        if buttons {
            // a button: a low box standing off the side, `out` px, between depths d0 and d1
            func box(_ c0: (Double, Double), _ c1: (Double, Double), _ out: (Double, Double), _ nOut: V3, _ along: V3) {
                let d0 = T * 0.24, d1 = T * 0.76
                let p = { (s: Double, o: Double, dd: Double) -> V3 in
                    P(mix(c0.0, c1.0, s) + out.0 * o, mix(c0.1, c1.1, s) + out.1 * o, dd) }
                let faces: [([V3], V3)] = [
                    ([p(0, 1, d0), p(1, 1, d0), p(1, 1, d1), p(0, 1, d1)], nOut),
                    ([p(0, 0, d0), p(1, 0, d0), p(1, 1, d0), p(0, 1, d0)], face),
                    ([p(0, 0, d1), p(1, 0, d1), p(1, 1, d1), p(0, 1, d1)], face * -1),
                    ([p(0, 0, d0), p(0, 1, d0), p(0, 1, d1), p(0, 0, d1)], along * -1),
                    ([p(1, 0, d0), p(1, 1, d0), p(1, 1, d1), p(1, 0, d1)], along)]
                for (f, n) in faces {
                    let m = f.reduce(V3(x: 0, y: 0, z: 0), +) * 0.25
                    guard sees(m, n), front(f) else { continue }
                    q.append((f.map { project($0, c) }, titanium(n, eye - m)))
                }
            }
            box((662, 0), (848, 0), (0, -9), vY * -1, U)
            box((896, 0), (1082, 0), (0, -9), vY * -1, U)
            box((duoHalfW, 596), (duoHalfW, 924), (8, 0), U, vY)
        }
        // the edge's width: about 0.25 mm at the phone's distance
        let px = hypot(Double(project(P(0, 0, 0), c).x - project(P(14, 0, 0), c).x), Double(project(P(0, 0, 0), c).y - project(P(14, 0, 0), c).y))
        return polys(q, lines: e, width: max(1, min(5 * SS, px * 0.33)))
    }
    func backFace(_ P: (Double, Double, Double) -> V3, _ n: V3) -> CIImage {
        let m = P(duoHalfW / 2, H / 2, T)
        guard front(duoOutline.map { P($0.0, $0.1, T) }) else { return CIImage.empty() }
        return polys([(duoOutline.map { project(P($0.0, $0.1, T), c) } + [project(P(0, H, T), c), project(P(0, 0, T), c)],
                       titanium(n, eye - m, dark: 0.55))])
    }
    // the static half (right): its face, or its back
    let sFront = rot(V3(x: 0, y: 0, z: 1))
    let fFront = rot(V3(x: sin(th), y: 0, z: -cos(th)))
    let facing = vdot(vunit(fFront), vunit(eye - fP(duoHalfW / 2, H / 2, 0)))
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    // the glass: the studio's soft box seen in it, a broad stripe that slides as the lens moves and grows toward grazing
    func sheen(_ img: CIImage, _ n: V3, _ u: V3) -> CIImage {
        let ctr = w(V3(x: hinge, y: duoCY, z: 0))
        let e = vunit(eye - ctr), nn = vunit(n)
        let cosi = max(0, vdot(e, nn))
        guard cosi > 0.02 else { return img }
        let r = nn * (2 * vdot(nn, e)) - e                   // the view, bounced off the glass
        let fres = 0.035 + 0.5 * pow(1 - cosi, 4)
        let ox = 2600 * vdot(r, vunit(u)), oy = 2600 * vdot(r, vunit(vY))
        let W = Double(img.extent.width), Hh = Double(img.extent.height)
        let cx = W / 2 - ox, cy = Hh / 2 + oy                // image space (bottom-left origin)
        let dir = (x: 0.5, y: 0.87), half = 900.0
        let p0 = CIVector(x: CGFloat(cx - dir.x * half), y: CGFloat(cy - dir.y * half)), pm = CIVector(x: CGFloat(cx), y: CGFloat(cy))
        let p1 = CIVector(x: CGFloat(cx + dir.x * half), y: CGFloat(cy + dir.y * half))
        let a = CGFloat(min(0.3, 0.04 + 0.9 * (fres - 0.035)))
        let clear = CIColor(red: 1, green: 1, blue: 1, alpha: 0), lit = CIColor(red: a, green: a, blue: a, alpha: a)
        let up = CIFilter(name: "CISmoothLinearGradient", parameters: ["inputPoint0": p0, "inputPoint1": pm, "inputColor0": clear, "inputColor1": lit])!.outputImage!
        let dn = CIFilter(name: "CISmoothLinearGradient", parameters: ["inputPoint0": pm, "inputPoint1": p1, "inputColor0": lit, "inputColor1": clear])!.outputImage!
        // one stripe: rising to the middle, falling after it
        let g = up.cropped(to: img.extent).applyingFilter("CIMinimumCompositing", parameters: [kCIInputBackgroundImageKey: dn.cropped(to: img.extent)])
        // only on the phone (the art's own alpha)
        let on = g.applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: img])
        return on.applyingFilter("CIAdditionCompositing", parameters: [kCIInputBackgroundImageKey: img]).cropped(to: img.extent)
    }
    // its shadow, on a floor a little below it: the halves dropped straight down, softened with the height
    let shadow: CIImage = {
        var pts: [V3] = []
        for o in duoOutline { pts.append(sP(o.0, o.1, T)); pts.append(fP(o.0, o.1, T)); pts.append(sP(o.0, o.1, 0)); pts.append(fP(o.0, o.1, 0)) }
        pts += [sP(0, 0, T), sP(0, H, T), fP(0, 0, T), fP(0, H, T)]
        let low = pts.map { $0.y }.max() ?? 0, top = pts.map { $0.y }.min() ?? 0
        let floorY = d.floor ?? (low + 0.22 * duoT * d.scale + 0.05 * (low - top))
        guard eye.y < floorY - 1 else { return CIImage.empty() }
        let flat0: [CGPoint] = pts.map { (p: V3) -> CGPoint in CGPoint(x: p.x, y: p.z) }
        let flat: [CGPoint] = flat0.sorted { (a: CGPoint, b: CGPoint) -> Bool in a.x == b.x ? a.y < b.y : a.x < b.x }
        func cross(_ o: CGPoint, _ a: CGPoint, _ b: CGPoint) -> CGFloat { (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x) }
        var lower: [CGPoint] = [], upper: [CGPoint] = []
        for p in flat { while lower.count >= 2 && cross(lower[lower.count - 2], lower[lower.count - 1], p) <= 0 { lower.removeLast() }; lower.append(p) }
        for p in flat.reversed() { while upper.count >= 2 && cross(upper[upper.count - 2], upper[upper.count - 1], p) <= 0 { upper.removeLast() }; upper.append(p) }
        let hull = Array(lower.dropLast()) + Array(upper.dropLast())
        guard hull.count >= 3 else { return CIImage.empty() }
        guard front(hull.map { V3(x: Double($0.x), y: floorY, z: Double($0.y)) }) else { return CIImage.empty() }
        let proj = hull.map { project(V3(x: Double($0.x), y: floorY, z: Double($0.y)), c) }
        // looking down on the floor the shadow is a soft pool; seen edge on, a thin line and fainter
        let n = Double(pts.count)
        let ctrF = V3(x: pts.map { $0.x }.reduce(0, +) / n, y: floorY, z: pts.map { $0.z }.reduce(0, +) / n)
        let look = max(0, vdot(vunit(eye - ctrF), V3(x: 0, y: -1, z: 0)))
        let a0 = project(sP(0, 0, 0), c), a1 = project(sP(duoHalfW, 0, 0), c)
        let size = hypot(Double(a0.x - a1.x), Double(a0.y - a1.y))
        let seen = min(1, 0.3 + look * 1.3)
        // the stage: a soft pool of the key light on the floor round the phone, for its shadow to fall in
        let mx = flat.map { Double($0.x) }.reduce(0, +) / Double(flat.count), mz = flat.map { Double($0.y) }.reduce(0, +) / Double(flat.count)
        let wide = hull.map { project(V3(x: mx + (Double($0.x) - mx) * 1.9, y: floorY, z: mz + (Double($0.y) - mz) * 1.9), c) }
        let glow = polys([(wide, CGColor(srgbRed: 0.2, green: 0.24, blue: 0.32, alpha: 1))])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(8 * SS, size * 0.32)])
        let pool = polys([(proj, CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))])
        let soft = shade(pool.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(4 * SS, size * 0.06)]), 0, alpha: 0.75 * seen)
        let contact = shade(pool.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(2 * SS, size * 0.012)]), 0, alpha: 0.85 * seen)
        return contact.composited(over: soft).composited(over: shade(glow, 1, alpha: 0.55 * seen)).cropped(to: frameRect)
    }()
    var staticPart = band(sP, sU, sFront)
    if d.theta < 0.5 {
        // shut: the inner screen is inside, so it is not drawn (it would show faintly through the cover)
    } else if sees(sP(duoHalfW / 2, H / 2, 0), sFront) {
        if d.theta >= 179.95 {
            return layer(sheen(innerImg, sFront, sU), { w(V3(x: $0, y: $1, z: 0)) }, c).composited(over: band(fP, fU, fFront, buttons: true)).composited(over: staticPart)
                .composited(over: shadow).cropped(to: frameRect)
        }
        let right = sheen(innerImg, sFront, sU).cropped(to: CGRect(x: hinge, y: 0, width: innerW - hinge, height: innerH)).transformed(by: CGAffineTransform(translationX: -hinge, y: 0))
        let s = sin(th) * 0.6
        var img = right
        if s > 0.01 {
            img = shade(right, 1 - s).applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: shade(right, 1 - s * 0.35), kCIInputMaskImageKey: hingeShadow])
                .cropped(to: right.extent)
        }
        staticPart = layer(img, { w(V3(x: hinge + $0, y: $1, z: 0)) }, c).composited(over: staticPart)
    } else {
        staticPart = backFace(sP, sFront * -1).composited(over: staticPart)
    }
    // the hinge's spine: from the static half's back edge round to the folding half's, flatter than a circle when shut
    var spine = CIImage.empty()
    let phi = 180 - d.theta
    if phi > 0.5 {
        let r0 = T + duoGap / 2, n = 14
        var pts: [(V3, V3)] = []                               // device point (x, z) at v = 0 and its outward normal
        for i in 0...n {
            let a = Double(i) / Double(n) * phi * .pi / 180
            let k = mix(0.37, 1, pow(Double(i) / Double(n), 4))
            pts.append((V3(x: hinge - r0 * sin(a) * k, y: 0, z: duoGap / 2 - r0 * cos(a)), V3(x: -sin(a), y: 0, z: -cos(a) * k)))
        }
        var q: [([CGPoint], CGColor)] = []
        for i in 0..<n {
            let a = pts[i], b = pts[i + 1]
            let nn = rot(vunit(a.1 + b.1)), m = w(V3(x: (a.0.x + b.0.x) / 2, y: H / 2, z: (a.0.z + b.0.z) / 2))
            let ws = [V3(x: a.0.x, y: 0, z: a.0.z), V3(x: b.0.x, y: 0, z: b.0.z), V3(x: b.0.x, y: H, z: b.0.z), V3(x: a.0.x, y: H, z: a.0.z)].map { w($0) }
            guard sees(m, nn), front(ws) else { continue }
            q.append((ws.map { project($0, c) }, titanium(nn, eye - m)))
        }
        for (v, ny) in [(0.0, -1.0), (H, 1.0)] {                // the ends
            let nn = rot(V3(x: 0, y: ny, z: 0)), m = w(V3(x: hinge - r0 * 0.3, y: v, z: 0))
            guard sees(m, nn), front(pts.map { w(V3(x: $0.0.x, y: v, z: $0.0.z)) }) else { continue }
            let ring = pts.map { project(w(V3(x: $0.0.x, y: v, z: $0.0.z)), c) } + [project(fP(0, v, 0), c), project(sP(0, v, 0), c)]
            q.append((ring, titanium(nn, eye - m, dark: 0.7)))
        }
        spine = polys(q)
    }
    // the half that folds: its face (the inner screen's left half) or its back (the cover)
    var foldPart = band(fP, fU, fFront, buttons: true)
    if sees(fP(duoHalfW / 2, H / 2, 0), fFront) {
        let left = sheen(innerImg, fFront, fU * -1).cropped(to: CGRect(x: 0, y: 0, width: hinge, height: innerH))
        foldPart = layer(left, { fP(hinge - $0, $1, 0) }, c, light: light).composited(over: foldPart)
    } else if let cov = coverImg {
        foldPart = safeLayer(sheen(cov, fFront * -1, fU), { fP($0, $1, T) }, c, light: light).composited(over: foldPart)
    } else {
        foldPart = backFace(fP, fFront * -1).composited(over: foldPart)
    }
    // far to near
    let sD = depth(sP(duoHalfW / 2, H / 2, T / 2), c), fD = depth(fP(duoHalfW / 2, H / 2, T / 2), c)
    let out = sD >= fD ? foldPart.composited(over: spine.composited(over: staticPart)) : staticPart.composited(over: spine.composited(over: foldPart))
    return out.composited(over: shadow).cropped(to: frameRect)
}
func duoLayerOld(_ d: Duo, _ c: Cam) -> CIImage {
    let w = duoWorld(d)
    let innerImg: CIImage? = d.inner.isEmpty ? nil : mixed(innerFace(d.inner), d.innerB.isEmpty ? nil : innerFace(d.innerB), d.innerMix)
    let coverImg = mixed(coverFace(d.cover), d.coverB.isEmpty ? nil : coverFace(d.coverB), d.coverMix)
    let theta = d.theta
    if theta >= 179.95, let inner = innerImg { return layer(inner, { w(V3(x: $0, y: $1, z: 0)) }, c) }
    let th = theta * .pi / 180
    let nrm = rotY(rotX(rotZ(V3(x: -sin(th), y: 0, z: cos(th)), d.roll), d.tilt), d.yaw)
    let facing = view(V3(x: 0, y: 0, z: 0) + nrm, c).z - view(V3(x: 0, y: 0, z: 0), c).z
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    var out = CIImage.empty()
    let coverMap = { (x: Double, y: Double) in w(fold(x - coverHingeX, y + coverDrop, theta)) }
    if theta <= 0.3 || innerImg == nil {
        return safeLayer(coverImg, coverMap, c, light: light)
    }
    let plain = innerImg!
    let right = plain.cropped(to: CGRect(x: hinge, y: 0, width: innerW - hinge, height: innerH)).transformed(by: CGAffineTransform(translationX: -hinge, y: 0))
    let s = sin(th) * 0.6
    var img = right
    if s > 0.01 {
        img = shade(right, 1 - s).applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: shade(right, 1 - s * 0.35), kCIInputMaskImageKey: hingeShadow])
            .cropped(to: right.extent)
    }
    out = layer(img, { w(V3(x: hinge + $0, y: $1, z: 0)) }, c).composited(over: out)
    if abs(facing) < 0.6 {
        let top = 58.0, bottom = 2188.0, dd = 54.0
        let e = [fold(freeEdge, top, theta), fold(freeEdge, top, theta, back: dd), fold(freeEdge, bottom, theta, back: dd), fold(freeEdge, bottom, theta)].map { project(w($0), c) }
        out = place(edgeArt, e).composited(over: out)
    }
    if area(quad(CGRect(x: 0, y: 0, width: coverW, height: coverH), coverMap, c)) > 0 {
        out = layer(coverImg, coverMap, c, light: light).composited(over: out)
    } else {
        let left = plain.cropped(to: CGRect(x: 0, y: 0, width: hinge, height: innerH))
        out = layer(left, { w(fold(hinge - $0, $1, theta)) }, c, light: light).composited(over: out)
    }
    return out.cropped(to: frameRect)
}
// A point of the Duo's inner screen (Simulator px) or cover screen (Simulator px), in the world.
func duoInnerPt(_ d: Duo, _ x: Double, _ y: Double) -> V3 { duoWorld(d)(V3(x: innerLeft + x, y: innerTop + y, z: 0)) }
func duoCoverPt(_ d: Duo, _ x: Double, _ y: Double) -> V3 {
    realDuo ? duoWorld(d)(fold3(coverLeft + x, coverTop + y, d.theta, duoT))
            : duoWorld(d)(fold(88 + x - coverHingeX, 80 + y + coverDrop, d.theta))
}

func cgImage(_ w: Int, _ h: Int, _ draw: (CGContext) -> Void) -> CIImage {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)        // top-left origin
    c.interpolationQuality = .high; c.setShouldAntialias(true)
    draw(c)
    return CIImage(cgImage: c.makeImage()!)
}
func rounded(_ r: CGRect, _ rad: Double) -> CGPath { CGPath(roundedRect: r, cornerWidth: rad, cornerHeight: rad, transform: nil) }
func grad(_ stops: [(Double, UInt32, Double)]) -> CGGradient {
    CGGradient(colorsSpace: space, colors: stops.map { rgb($0.1, $0.2) } as CFArray, locations: stops.map { CGFloat($0.0) })!
}
// MARK: the Mac
// The Mac is its screen, as macOS draws it on a 14-inch MacBook Pro (1512x982 points; here at 3x, 4536x2946 px): the
// wallpaper (drawn here, not one of Apple's), the menu bar, and the app's window as the app opens it: titled, with a
// transparent title bar over a page that fills the window (NSWindowStyleMaskFullSizeContentView, dark aqua), the window
// controls over its top left and, for Deck Tutor and OMFS, its title (Residency hides it). The page is the recording, the
// app's 1280x800 page at 3x. The menus are each app's own (archeus_native.py; Residency's mac/main.swift), after the
// Apple menu's logo, as macOS draws it (the system font's own glyph, U+F8FF). When Apple's MacBook Pro bezel is in assets/bezel/macbook.png the
// screen is set into its display, as the Duo's screens are into Apple's Duo art; until then the screen stands alone.
let P = 3.0                                             // px per point
let deskW = 1512 * P, deskH = 982 * P, menuH = 37 * P
let winW = 3840.0, winH = 2400.0, winX = 116 * P, winY = 110 * P, winR = 12 * P
// Deck Tutor and OMFS run full screen, as macOS shows an app on this display: no menu bar and no window controls (which would
// sit on the apps' own top-left pills), a black band beside the notch, and the page over all the rest. The 16:10 page fits
// that exactly: 1512 points across at 1.18 times, so its slides are that much larger too.
var fullScreen: Bool { film == "dt" || film == "omfs" }
let fullK = deskW / winW
var macApp = "", macMenus: [String] = [], macTitle = ""
func sysFont(_ size: Double, _ weight: NSFont.Weight) -> CTFont { NSFont.systemFont(ofSize: size, weight: weight) as CTFont }
func sysText(_ c: CGContext, _ s: String, _ f: CTFont, _ color: CGColor, x: Double, midY: Double, align: Double = 0) -> Double {
    let attrs: [CFString: Any] = [kCTFontAttributeName: f, kCTForegroundColorAttributeName: color]
    let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, attrs as CFDictionary))
    var a: CGFloat = 0, d: CGFloat = 0
    let w = Double(CTLineGetTypographicBounds(line, &a, &d, nil))
    c.saveGState()
    c.translateBy(x: x - w * align, y: midY + Double(a - d) / 2); c.scaleBy(x: 1, y: -1)
    c.textPosition = .zero; CTLineDraw(line, c)
    c.restoreGState()
    return w
}
// An SF Symbol in white, its middle at (x, midY) when align is 0.5, in a top-left context.
func symbol(_ c: CGContext, _ name: String, _ pt: Double, x: Double, midY: Double, align: Double = 0.5, alpha: Double = 1) -> Double {
    guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: pt, weight: .regular)) else { fatalError("no symbol " + name) }
    let w = Double(img.size.width) * P, h = Double(img.size.height) * P
    var r = CGRect(x: 0, y: 0, width: w, height: h)
    guard let cg = img.cgImage(forProposedRect: &r, context: nil, hints: [.ctm: NSAffineTransform(transform: AffineTransform(scaleByX: P, byY: P))]) else { fatalError() }
    let rect = CGRect(x: x - w * align, y: midY - h / 2, width: w, height: h)
    c.saveGState()
    c.translateBy(x: 0, y: rect.midY * 2); c.scaleBy(x: 1, y: -1)       // the mask upright in the flipped context
    c.clip(to: rect, mask: cg)
    c.setFillColor(rgb(0xffffff, alpha)); c.fill(rect)
    c.restoreGState()
    return w
}
let wallArt: CIImage = cgImage(Int(deskW / 2), Int(deskH / 2)) { c in
    let w = deskW / 2, h = deskH / 2
    c.setFillColor(rgb(0x070a14)); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
    for (x, y, r, col, a) in [(0.18, 0.82, 0.75, 0x1b3f7a as UInt32, 0.9), (0.86, 0.12, 0.62, 0x3a2470, 0.8), (0.72, 0.9, 0.55, 0x0d5f78, 0.7),
                              (0.42, 0.35, 0.5, 0x22305e, 0.6)] {
        let g = grad([(0, col, a), (1, col, 0)])
        let p = CGPoint(x: x * w, y: y * h)
        c.drawRadialGradient(g, startCenter: p, startRadius: 0, endCenter: p, endRadius: r * w, options: [])
    }
}.transformed(by: CGAffineTransform(scaleX: 2, y: 2))
func menuArt(_ app: String, _ menus: [String]) -> CIImage {
    cgImage(Int(deskW), Int(menuH)) { c in
        c.setShadow(offset: .zero, blur: 6, color: rgb(0x000000, 0.35))
        var x = 18 * P
        x += sysText(c, "\u{F8FF}", sysFont(15 * P, .regular), rgb(0xffffff, 0.96), x: x, midY: menuH / 2 - 0.5 * P) + 21 * P
        x += sysText(c, app, sysFont(13 * P, .bold), rgb(0xffffff, 0.96), x: x, midY: menuH / 2) + 21 * P
        for m in menus { x += sysText(c, m, sysFont(13 * P, .regular), rgb(0xffffff, 0.96), x: x, midY: menuH / 2) + 21 * P }
        var r = deskW - 14 * P
        r -= sysText(c, film == "omfs" ? "Thu Dec 17  9:41 AM" : "Wed Dec 16  9:41 PM", sysFont(13 * P, .regular), rgb(0xffffff, 0.96), x: r, midY: menuH / 2, align: 1) + 15 * P
        r -= symbol(c, "switch.2", 13, x: r, midY: menuH / 2, align: 1) + 15 * P
        r -= symbol(c, "wifi", 13, x: r, midY: menuH / 2, align: 1) + 15 * P
        _ = symbol(c, "battery.100percent", 13, x: r, midY: menuH / 2, align: 1)
    }
}
var menus: [String: CIImage] = [:]
func menuBar(_ finder: Bool) -> CIImage {
    let key = finder ? "Finder" : macApp
    if let m = menus[key] { return m }
    let m = finder ? menuArt("Finder", ["File", "Edit", "View", "Go", "Window", "Help"]) : menuArt(macApp, macMenus)
    menus[key] = m; return m
}
let winMask: CIImage = cgImage(Int(winW), Int(winH)) { c in
    c.setFillColor(rgb(0xffffff)); c.addPath(rounded(CGRect(x: 0, y: 0, width: winW, height: winH), winR)); c.fillPath()
}
// The window's own chrome over the page: the controls, the title, and the hairline edge dark windows have.
var chrome: CIImage? = nil
func winChrome() -> CIImage {
    if let c = chrome { return c }
    let img = cgImage(Int(winW), Int(winH)) { c in
        for (i, col) in [0xff5f57 as UInt32, 0xfebc2e, 0x28c840].enumerated() {
            let r = CGRect(x: (20 + 20 * Double(i)) * P - 6.25 * P, y: 14 * P - 6.25 * P, width: 12.5 * P, height: 12.5 * P)
            c.setFillColor(rgb(col)); c.fillEllipse(in: r)
            c.setStrokeColor(rgb(0x000000, 0.18)); c.setLineWidth(0.5 * P); c.strokeEllipse(in: r.insetBy(dx: 0.25 * P, dy: 0.25 * P))
        }
        if !macTitle.isEmpty { _ = sysText(c, macTitle, sysFont(13 * P, .semibold), rgb(0xffffff, 0.82), x: winW / 2, midY: 14 * P, align: 0.5) }
        c.setStrokeColor(rgb(0xffffff, 0.16)); c.setLineWidth(1 * P)
        c.addPath(rounded(CGRect(x: 0.5 * P, y: 0.5 * P, width: winW - P, height: winH - P), winR - 0.5 * P)); c.strokePath()
    }
    chrome = img; return img
}
let winShadow: CIImage = cgImage(Int(winW / 4 + 120), Int(winH / 4 + 120)) { c in
    c.setShadow(offset: CGSize(width: 0, height: 9), blur: 24, color: rgb(0x000000, 0.6))
    c.setFillColor(rgb(0x000000, 0.9)); c.addPath(rounded(CGRect(x: 60, y: 60, width: winW / 4, height: winH / 4), winR / 4)); c.fillPath()
}
// The screen, deskW x deskH, origin at the bottom left as Core Image has it.
func deskImage(_ m: Mac) -> CIImage {
    var out = wallArt.cropped(to: CGRect(x: 0, y: 0, width: deskW, height: deskH))
    let open = m.open
    if fullScreen && !m.screen.isEmpty {
        let page = CIImage(cgImage: macClip(m.screen).frame(m.at)).clampedToExtent()
            .applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: fullK, kCIInputAspectRatioKey: 1])
            .cropped(to: CGRect(x: 0, y: 0, width: deskW, height: winH * fullK))
        out = page.composited(over: CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: deskW, height: deskH)))
        return (m.on < 1 ? shade(out, m.on) : out).cropped(to: CGRect(x: 0, y: 0, width: deskW, height: deskH))
    }
    if open > 0 && !m.screen.isEmpty {
        var page = CIImage(cgImage: macClip(m.screen).frame(m.at))
        if !m.screenB.isEmpty && m.mix > 0.001 {
            let b = CIImage(cgImage: macClip(m.screenB).frame(m.atB))
            page = m.mix >= 0.999 ? b : shade(b, 1, alpha: m.mix).composited(over: page).cropped(to: page.extent)
        }
        let win = winChrome().composited(over: page)
            .applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: CIImage.empty(), kCIInputMaskImageKey: winMask])
        let e = easeOutQuint(open), s = mix(0.9, 1, e)
        let ox = winX + winW / 2, oy = deskH - winY - winH / 2           // the window's middle, bottom-left origin
        let place = CGAffineTransform(translationX: -winW / 2, y: -winH / 2).concatenating(CGAffineTransform(scaleX: s, y: s))
            .concatenating(CGAffineTransform(translationX: ox, y: oy))
        let sh = winShadow.transformed(by: CGAffineTransform(translationX: -60, y: -60).concatenating(CGAffineTransform(scaleX: 4, y: 4))
            .concatenating(CGAffineTransform(translationX: -winW / 2, y: -winH / 2)).concatenating(CGAffineTransform(scaleX: s, y: s))
            .concatenating(CGAffineTransform(translationX: ox, y: oy)))
        out = shade(sh, 1, alpha: e).composited(over: out)
        out = shade(win.transformed(by: place), 1, alpha: smooth(open / 0.6)).composited(over: out)
    }
    out = menuBar(open <= 0.05).transformed(by: CGAffineTransform(translationX: 0, y: deskH - menuH)).composited(over: out)
    if m.on < 1 { out = shade(out, m.on) }
    return out.cropped(to: CGRect(x: 0, y: 0, width: deskW, height: deskH))
}
// The Mac stands upright facing the lens, its screen's bottom edge on y = 0, the middle at x = 0: one world px per screen
// px. `yaw` turns it. A point of its screen, in screen px from the top left:
// `lid` is the angle the lid stands open from the keyboard (90 upright, as the screen-only films have it; 0 shut).
struct Mac { var pos: V3; var scale = 1.0; var yaw = 0.0; var screen = ""; var at = 0.0; var screenB = ""; var atB = 0.0; var mix = 0.0
             var open = 1.0; var on = 1.0; var lid = 90.0 }
func macWorld(_ m: Mac) -> (V3) -> V3 { { p in rotY(p * m.scale, m.yaw) + m.pos } }
func macScreenPt(_ m: Mac, _ x: Double, _ y: Double) -> V3 { macWorld(m)(lidLocal(m, x - deskW / 2, mbChin + deskH - y, 0)) }
func macLayer(_ m: Mac, _ c: Cam) -> CIImage {
    if realMac { return macSolid(m, c) }
    let d = deskImage(m)
    return layer(d, { macScreenPt(m, $0, $1) }, c, light: 1).cropped(to: frameRect)
}

// MARK: the MacBook Pro
// Every film's Mac is the whole machine (OMFS, Deck Tutor, and Residency's ending): a 14-inch MacBook Pro in Space Gray, to Apple's tech specs. It is 31.26 x 22.12
// x 1.55 cm; its Liquid Retina XDR display is 3024 x 1964 px at 254 ppi, 302.4 x 196.4 mm, which is the screen drawn
// here (4536 x 2946 px), so the world is 15 px a mm (the Duo beside it is scaled to the same). The lid (5 mm) carries the
// display in black glass to a thin aluminium lip, the notch (186 x 32 pt) over the menu bar's middle, and the hinge's
// strip below the glass; the base (10.5 mm) has the black keyboard well (the 14-inch's ANSI layout, a full-height
// function row with Touch ID), the speaker grilles either side, and the Force Touch trackpad. The lid's back carries the
// polished Apple logo in its middle, about 27 mm tall, drawn from the system font's own glyph (U+F8FF): a mirror finish,
// dark where it reflects the room and bright where it catches the softbox.
// Lid local: x across from the middle, v up the lid from its hinge edge, w into it (0 the glass, -lidT its back); the
// hinge runs along the deck's top at the lid's glass, so the screen-only films' placement (screen bottom on y = 0, in
// the plane z = 0, the lid at 90) is unchanged.
let realMac = true
let mmPx = 15.0
let mbW = 312.6 * mmPx, mbD = 221.2 * mmPx, mbBase = 10.5 * mmPx, mbLidT = 5.0 * mmPx
let mbChin = 12.5 * mmPx, mbLidH = mbChin + 2946.0 + 5.0 * mmPx, mbR = 11 * mmPx
let mbBack = -6.0 * mmPx                                 // the base's back edge, behind the hinge
let mbDeckY = mbChin, mbFloorY = mbChin + mbBase
func lidLocal(_ m: Mac, _ x: Double, _ v: Double, _ w: Double) -> V3 {
    let a = m.lid * .pi / 180
    let U = V3(x: 0, y: -sin(a), z: cos(a)), N = V3(x: 0, y: cos(a), z: sin(a))
    return V3(x: x, y: mbDeckY, z: 0) + U * v + N * w
}
// A rounded rectangle's edge, w x h from its top left, radius r: points with their outward normals, clockwise, closed.
func roundRectOutline(_ w: Double, _ h: Double, _ r: Double, arc: Int = 10, side: Int = 6) -> [(Double, Double, Double, Double)] {
    var o: [(Double, Double, Double, Double)] = []
    let corners: [(Double, Double, Double)] = [(w - r, r, -90), (w - r, h - r, 0), (r, h - r, 90), (r, r, 180)]
    for (k, cn) in corners.enumerated() {
        for i in 0...arc {
            let a = (cn.2 + Double(i) / Double(arc) * 90) * .pi / 180
            o.append((cn.0 + r * cos(a), cn.1 + r * sin(a), cos(a), sin(a)))
        }
        // the straight side to the next corner
        let nx = corners[(k + 1) % 4], a1 = (cn.2 + 90) * .pi / 180
        let from = (cn.0 + r * cos(a1), cn.1 + r * sin(a1)), to = (nx.0 + r * cos(a1), nx.1 + r * sin(a1))
        for i in 1..<side { let t = Double(i) / Double(side); o.append((mix(from.0, to.0, t), mix(from.1, to.1, t), cos(a1), sin(a1))) }
    }
    o.append(o[0])
    return o
}
// Space Gray: bead-blasted aluminium, a soft broad sheen, the edge mirroring the softbox above and the floor below.
func aluminium(_ n: V3, _ toEye: V3, k: Double = 1) -> CGColor {
    let nn = vunit(n), e = vunit(toEye), L = vunit(V3(x: -0.35, y: -0.85, z: 0.45))
    let diff = max(0, vdot(nn, L)), r = nn * (2 * vdot(nn, e)) - e
    let sky = smooth(max(0, min(1, (-r.y + 0.15) / 0.6)))
    let spec = pow(max(0, vdot(r, L)), 9), rim = pow(1 - max(0, vdot(nn, e)), 2.2) * sky
    let up = max(0, -nn.y)
    let body = (0.16 + 0.42 * diff + 0.22 * up) * k, gl = (0.3 * spec + 0.22 * rim) * k
    return CGColor(srgbRed: min(1, 0.29 * body + 0.7 * gl), green: min(1, 0.3 * body + 0.72 * gl), blue: min(1, 0.325 * body + 0.77 * gl), alpha: 1)
}
// The Apple logo: the system font's glyph, its outline and bounds in the font's units (y up).
let appleLogo: (path: CGPath, box: CGRect) = {
    let f = NSFont.systemFont(ofSize: 1000) as CTFont
    var ch: [UniChar] = [0xF8FF], g: [CGGlyph] = [0]
    guard CTFontGetGlyphsForCharacters(f, &ch, &g, 1), let path = CTFontCreatePathForGlyph(f, g[0], nil) else { fatalError("no Apple glyph") }
    return (path, path.boundingBoxOfPath)
}()
// The polished logo: a mirror, so its colour is what it reflects, the dark room and the softbox above.
func polished(_ n: V3, _ toEye: V3) -> CGColor {
    let nn = vunit(n), e = vunit(toEye), L = vunit(V3(x: -0.35, y: -0.85, z: 0.45))
    let r = nn * (2 * vdot(nn, e)) - e
    let sky = smooth(max(0, min(1, (-r.y + 0.05) / 0.75)))
    let spec = pow(max(0, vdot(r, L)), 30)
    let v = 0.07 + 0.42 * sky + 0.55 * spec
    return CGColor(srgbRed: min(1, 0.92 * v), green: min(1, 0.95 * v), blue: min(1, 1.0 * v), alpha: 1)
}
// The display's own corners (rounded at the top) and the notch, as a mask over the screen.
let macScreenMask: CIImage = {
    let w = Int(deskW / 4), h = Int((deskH / 4).rounded(.up))
    return cgImage(w, h) { c in
        let r = 30.0 / 4
        c.setFillColor(rgb(0xffffff))
        c.addPath(rounded(CGRect(x: 0, y: 0, width: Double(w), height: Double(h) + 4 * r), r)); c.fillPath()     // the top corners
        // the notch: 186 x 32 pt, its lower corners rounded
        c.setBlendMode(.clear)
        let nw = 186 * P / 4, nh = 32 * P / 4
        c.addPath(rounded(CGRect(x: Double(w) / 2 - nw / 2, y: -20, width: nw, height: nh + 20), 8 * P / 4)); c.fillPath()
    }.transformed(by: CGAffineTransform(scaleX: deskW / Double(w), y: deskH / Double(h)))
}()
// The 14-inch keyboard, in key units (18.6 mm a key): each row's keys by width; the last row's arrows are half height.
let mbKeyRows: [[Double]] = [
    [1.5] + Array(repeating: 1, count: 13),
    Array(repeating: 1, count: 13) + [1.5],
    [1.5] + Array(repeating: 1, count: 13),
    [1.75] + Array(repeating: 1, count: 11) + [1.75],
    [2.25] + Array(repeating: 1, count: 10) + [2.25],
    [1, 1, 1, 1.25, 5, 1.25, 1]]
func macSolid(_ m: Mac, _ c: Cam) -> CIImage {
    let W = macWorld(m), eye = camEye(c)
    func yawed(_ v: V3) -> V3 { rotY(v, m.yaw) }
    func sees(_ p: V3, _ n: V3) -> Bool { vdot(n, eye - p) > 0 }
    // a polygon cut where it passes behind a plane just in front of the lens, then projected
    let near = 60.0
    func clipQ(_ pts: [V3]) -> [CGPoint] {
        var outP: [V3] = []
        let ds = pts.map { depth($0, c) }
        for i in 0..<pts.count {
            let j = (i + 1) % pts.count
            if ds[i] >= near { outP.append(pts[i]) }
            if (ds[i] >= near) != (ds[j] >= near) { let t = (near - ds[i]) / (ds[j] - ds[i]); outP.append(vmix(pts[i], pts[j], t)) }
        }
        return outP.count >= 2 ? outP.map { project($0, c) } : []
    }
    func allNear(_ pts: [V3]) -> Bool { pts.allSatisfy { depth($0, c) >= near } }
    let a = m.lid * .pi / 180
    let lidN = yawed(V3(x: 0, y: cos(a), z: sin(a))), lidU = yawed(V3(x: 0, y: -sin(a), z: cos(a)))
    let upN = V3(x: 0, y: -1, z: 0), xN = yawed(V3(x: 1, y: 0, z: 0)), zN = yawed(V3(x: 0, y: 0, z: 1))
    // the base: a point (x across, z from its back edge, d down from the deck)
    let bP = { (x: Double, z: Double, d: Double) in W(V3(x: x - mbW / 2, y: mbDeckY + d, z: mbBack + z)) }
    // the lid: (x from its left, v up from the hinge edge, w into it)
    let lP = { (x: Double, v: Double, w: Double) in W(lidLocal(m, x - mbW / 2, v, w)) }
    let outB = roundRectOutline(mbW, mbD, mbR), outL = roundRectOutline(mbW, mbLidH, mbR)
    // a slab's edge: strips across its thickness, each lit by a normal leaning from the outline's toward a face
    let strips: [(Double, Double, Double)] = [(0, 0.12, 0.85), (0.12, 0.3, 0.4), (0.3, 0.8, 0), (0.8, 0.92, -0.4), (0.92, 1, -0.8)]
    func edge(_ out: [(Double, Double, Double, Double)], _ P: (Double, Double, Double) -> V3, depth: Double,
              _ inPlane: (Double, Double) -> V3, _ faceA: V3, _ q: inout [([CGPoint], CGColor)]) {
        for i in 0..<(out.count - 1) {
            let a = out[i], b = out[i + 1]
            let n0 = vunit(inPlane((a.2 + b.2) / 2, (a.3 + b.3) / 2))
            for (z0, z1, lean) in strips {
                let n = vunit(n0 * (1 - abs(lean) * 0.55) + faceA * lean)
                let mid = P((a.0 + b.0) / 2, (a.1 + b.1) / 2, depth * (z0 + z1) / 2)
                guard sees(mid, n) else { continue }
                let pg = clipQ([P(a.0, a.1, depth * z0), P(b.0, b.1, depth * z0), P(b.0, b.1, depth * z1), P(a.0, a.1, depth * z1)])
                if pg.count >= 3 { q.append((pg, aluminium(n, eye - mid))) }
            }
        }
    }
    // a flat face lit across its area: a coarse grid of the lighting laid on the plane, cut to the face's outline
    func plate(_ out: [(Double, Double, Double, Double)], _ w: Double, _ h: Double, _ P: @escaping (Double, Double) -> V3, _ n: V3, k: Double = 1) -> CIImage {
        let g = 20
        var cols: [[CGColor]] = []
        for j in 0..<g { var row: [CGColor] = []
            for i in 0..<g { row.append(aluminium(n, eye - P(w * (Double(i) + 0.5) / Double(g), h * (Double(j) + 0.5) / Double(g)), k: k)) }
            cols.append(row) }
        let img = cgImage(g, g) { cx in for j in 0..<g { for i in 0..<g { cx.setFillColor(cols[j][i]); cx.fill(CGRect(x: i, y: j, width: 1, height: 1)) } } }
        let shape = clipQ(out.map { P($0.0, $0.1) })
        guard shape.count >= 3 else { return CIImage.empty() }
        // a face partly behind the lens takes its middle's colour, flat
        if !allNear([P(0, 0), P(w, 0), P(w, h), P(0, h)]) { return polys([(shape, cols[g / 2][g / 2])]) }
        let lit = layer(img.clampedToExtent().cropped(to: img.extent), { P(w * $0 / Double(g), h * $1 / Double(g)) }, c)
        let mask = polys([(shape, rgb(0xffffff))])
        return lit.applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: mask])
    }
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, _ P: (Double, Double) -> V3) -> [CGPoint] {
        clipQ(roundRectOutline(w, h, r, arc: 3, side: 1).map { P(x + $0.0, y + $0.1) })
    }

    // its shadow and the light it stands in, on the floor under the base
    let floorPt = { (x: Double, z: Double) in W(V3(x: x - mbW / 2, y: mbFloorY, z: mbBack + z)) }
    var out = CIImage.empty()
    if eye.y < W(V3(x: 0, y: mbFloorY, z: 0)).y - 1 {
        let size = min(Ws, hypot(Double(project(floorPt(0, mbD / 2), c).x - project(floorPt(mbW, mbD / 2), c).x),
                                 Double(project(floorPt(0, mbD / 2), c).y - project(floorPt(mbW, mbD / 2), c).y)))
        let foot = clipQ(outB.map { floorPt($0.0, $0.1) })
        let wide = clipQ(outB.map { floorPt(mbW / 2 + ($0.0 - mbW / 2) * 1.5, mbD / 2 + ($0.1 - mbD / 2) * 1.6) })
        let glow = shade(polys([(wide, CGColor(srgbRed: 0.2, green: 0.24, blue: 0.32, alpha: 1))])
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(8 * SS, size * 0.18)]), 1, alpha: 0.5)
        let pool = polys([(foot, rgb(0x000000))])
        let soft = shade(pool.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(4 * SS, size * 0.04)]), 0, alpha: 0.75)
        let contact = shade(pool.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: max(2 * SS, size * 0.008)]), 0, alpha: 0.9)
        if foot.count >= 3 && wide.count >= 3 { out = contact.composited(over: soft).composited(over: glow) }
    }
    // the base: its sides, its deck
    var q: [([CGPoint], CGColor)] = []
    edge(outB, bP, depth: mbBase, { xN * $0 + zN * $1 }, upN, &q)
    out = polys(q).composited(over: out)
    if sees(bP(mbW / 2, mbD / 2, 0), upN) {
        out = plate(outB, mbW, mbD, { bP($0, $1, 0) }, upN, k: 0.92).composited(over: out)
        var k: [([CGPoint], CGColor)] = []
        let mm = mmPx, pitch = 18.6 * mm, gap = 2.6 * mm
        let kbW = 14.5 * pitch - gap, kbX = (mbW - kbW) / 2, kbZ = 14.6 * mm, kbH = 6 * pitch - gap
        let well = rect(kbX - 1.6 * mm, kbZ - 1.6 * mm, kbW + 3.2 * mm, kbH + 3.2 * mm, 2.5 * mm, { bP($0, $1, 0) })
        k.append((well, rgb(0x060607)))
        let keyTop = aluminium(upN, eye - bP(mbW / 2, mbD / 3, 0), k: 0.2)
        for (j, row) in mbKeyRows.enumerated() {
            var x = kbX
            let z = kbZ + Double(j) * pitch
            for (i, u) in row.enumerated() {
                let w = u * pitch - gap
                if j == 5 && i == row.count - 1 {
                    // the arrows: left, up over down, right, the left and right half height
                    let hh = (pitch - gap) / 2 - 0.6 * mm
                    k.append((rect(x + w + gap, z + hh + 1.2 * mm, pitch - gap, hh, 1.2 * mm, { bP($0, $1, 0) }), keyTop))
                    k.append((rect(x + w + gap + pitch, z, pitch - gap, hh, 1.2 * mm, { bP($0, $1, 0) }), keyTop))
                    k.append((rect(x + w + gap + pitch, z + hh + 1.2 * mm, pitch - gap, hh, 1.2 * mm, { bP($0, $1, 0) }), keyTop))
                    k.append((rect(x + w + gap + 2 * pitch, z + hh + 1.2 * mm, pitch - gap, hh, 1.2 * mm, { bP($0, $1, 0) }), keyTop))
                }
                k.append((rect(x, z, w, pitch - gap, 1.6 * mm, { bP($0, $1, 0) }), keyTop))
                x += u * pitch
            }
        }
        // Touch ID: the function row's last key, a ring round it
        let tx = kbX + 13.5 * pitch, ring = rect(tx + 0.5 * mm, kbZ + 0.5 * mm, pitch - gap - mm, pitch - gap - mm, 1.4 * mm, { bP($0, $1, 0) })
        k = k.filter { $0.0.count >= 3 }
        out = polys(k, lines: [(ring, CGColor(srgbRed: 0.3, green: 0.31, blue: 0.33, alpha: 0.6))], width: max(1, 0.25 * mm * c.k * SS)).composited(over: out)
        // the speaker grilles, a field of small holes either side of the keys
        var holes: [([CGPoint], CGColor)] = []
        let hole = rgb(0x1a1b1e), hp = 1.25 * mm, hr = 0.33 * mm
        for side in [kbX - 14.2 * mm, kbX + kbW + 1.7 * mm] {
            var zz = kbZ, row = 0
            while zz < kbZ + kbH {
                var xx = side + (row % 2 == 0 ? 0 : hp / 2)
                while xx < side + 12.5 * mm { let h4 = clipQ([bP(xx, zz - hr, 0), bP(xx + hr, zz, 0), bP(xx, zz + hr, 0), bP(xx - hr, zz, 0)]); if h4.count >= 3 { holes.append((h4, hole)) }; xx += hp }
                zz += hp * 0.87; row += 1
            }
        }
        out = polys(holes).composited(over: out)
        // the trackpad: glass in the same finish, a hairline round it
        let tpW = 131 * mm, tpH = 81 * mm, tpZ = mbD - 9 * mm - tpH
        let tp = rect((mbW - tpW) / 2, tpZ, tpW, tpH, 4 * mm, { bP($0, $1, 0) })
        if tp.count >= 3 { out = polys([(tp, aluminium(upN, eye - bP(mbW / 2, tpZ + tpH / 2, 0), k: 0.98))], lines: [(tp + [tp[0]], CGColor(srgbRed: 0.1, green: 0.1, blue: 0.11, alpha: 0.7))],
                    width: max(1, 0.3 * mm * c.k * SS)).composited(over: out) }
    }
    // the lid: its edges, then its back or its front (the glass, the hinge strip, the screen and the notch)
    var lq: [([CGPoint], CGColor)] = []
    edge(outL.map { ($0.0, mbLidH - $0.1, $0.2, -$0.3) }, lP, depth: -mbLidT, { xN * $0 + lidU * $1 }, lidN, &lq)
    let lidOut = outL.map { ($0.0, mbLidH - $0.1, $0.2, -$0.3) }
    if sees(lP(mbW / 2, mbLidH / 2, -mbLidT), lidN * -1) {
        out = polys(lq).composited(over: out)
        out = plate(lidOut, mbW, mbLidH, { lP($0, $1, -mbLidT) }, lidN * -1).composited(over: out)
        // the logo, upright for someone facing the open lid's back, so its bite is on their right; a gradient of what
        // it reflects from its top to its foot
        let lh = 27 * mmPx, box = appleLogo.box, sc = lh / box.height, lw = box.width * sc
        let px = 640.0, ph = px * lh / lw
        let cv = mbLidH / 2 + 6 * mmPx
        let lp = { (u: Double, v: Double) in lP(mbW / 2 + (u / px - 0.5) * lw, cv + (0.5 - v / ph) * lh, -mbLidT - 0.02 * mmPx) }
        let nb = lidN * -1
        if allNear([lp(0, 0), lp(px, 0), lp(px, ph), lp(0, ph)]) {
            let top = polished(nb, eye - lp(px / 2, 0)), foot = polished(nb, eye - lp(px / 2, ph))
            let img = cgImage(Int(px), Int(ph.rounded(.up))) { cx in
                // the glyph is y up; the context is top-left, so flip it back, and mirror it: the lid's x runs as the
                // viewer in front sees it, the logo is read from behind
                cx.saveGState()
                cx.translateBy(x: px, y: ph); cx.scaleBy(x: -px / box.width, y: -ph / box.height)
                cx.translateBy(x: -box.minX, y: -box.minY)
                cx.addPath(appleLogo.path); cx.clip()
                cx.drawLinearGradient(CGGradient(colorsSpace: space, colors: [top, foot] as CFArray, locations: [0, 1])!,
                                      start: CGPoint(x: 0, y: box.maxY), end: CGPoint(x: 0, y: box.minY), options: [])
                cx.restoreGState()
            }
            out = layer(img, lp, c, light: 1).composited(over: out)
        }
    } else if sees(lP(mbW / 2, mbLidH / 2, 0), lidN) {
        out = polys(lq).composited(over: out)
        // aluminium where the glass is not: the lip and the hinge strip
        out = plate(lidOut, mbW, mbLidH, { lP($0, $1, 0) }, lidN, k: 0.8).composited(over: out)
        let lip = 0.7 * mmPx, glassV0 = 6.5 * mmPx
        let glass = rect(lip, lip, mbW - 2 * lip, mbLidH - lip - glassV0, mbR - lip, { lP($0, mbLidH - $1, 0) })
        if glass.count >= 3 { out = polys([(glass, rgb(0x050506))]).composited(over: out) }
        let scrOK = allNear([macScreenPt(m, 0, 0), macScreenPt(m, deskW, 0), macScreenPt(m, deskW, deskH), macScreenPt(m, 0, deskH)])
        if !scrOK {
        } else if m.on > 0.003 {
            let scr = deskImage(m).applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: macScreenMask])
            out = layer(scr, { macScreenPt(m, $0, $1) }, c, light: 1).composited(over: out)
        } else {
            let mask = layer(macScreenMask, { macScreenPt(m, $0, $1) }, c)
            out = shade(mask, 0.012).composited(over: out)
        }
    }
    return out.cropped(to: frameRect)
}

// MARK: light
// Nothing on the stage is ever blurred: every screen is sharp from edge to edge in every shot.
// A soft band of light crossing the frame (0...1 across), tilted, only where `img` is: two opposed ramps, the lesser.
func sweep(_ img: CIImage, _ s: Double, strength: Double) -> CIImage {
    if s <= 0 || s >= 1 || strength <= 0 { return img }
    let cx = mix(-0.35, 1.35, s) * Ws, cy = Hs / 2, half = 0.16 * Ws
    let dx = cos(0.35), dy = sin(0.35)            // across the band, tilted
    func ramp(_ sign: Double) -> CIImage {
        CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: cx + sign * dx * half, y: cy + sign * dy * half), "inputPoint1": CIVector(x: cx, y: cy),
            "inputColor0": CIColor(red: 0, green: 0, blue: 0, alpha: 0),
            "inputColor1": CIColor(red: CGFloat(strength), green: CGFloat(strength), blue: CGFloat(strength), alpha: CGFloat(strength))])!.outputImage!
    }
    let light = ramp(1).applyingFilter("CIMinimumCompositing", parameters: [kCIInputBackgroundImageKey: ramp(-1)]).cropped(to: frameRect)
    let only = light.applyingFilter("CISourceInCompositing", parameters: [kCIInputBackgroundImageKey: img])
    return only.applyingFilter("CIAdditionCompositing", parameters: [kCIInputBackgroundImageKey: img]).cropped(to: frameRect)
}

// MARK: a moment of the film
// What is on the stage at one instant. `light`: a sweep of light 0...1 across, if set.
struct Moment { var cam: Cam; var mac: Mac? = nil; var duo: Duo? = nil; var light = -1.0; var lightK = 0.22; var halo = 0.0   // halo: the Duo's screen lighting the air round it
                var over: ((Cam) -> CIImage)? = nil }   // drawn over the Duo: the incision's cut walls
func picture(_ m: Moment) -> CIImage {
    let c = m.cam
    var layers: [(Double, CIImage)] = []
    if let mac = m.mac {
        let img = macLayer(mac, c)
        let ctr = macScreenPt(mac, deskW / 2, deskH / 2)
        layers.append((depth(ctr, c), img))
    }
    if let duo = m.duo {
        var img = duoLayer(duo, c)
        if let o = m.over { img = o(c).composited(over: img) }
        if m.halo > 0.003 {
            // a soft copy under the phone, never over it: the screens stay sharp
            let g = img.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.5, kCIInputBrightnessKey: 0, kCIInputContrastKey: 1])
                .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 95 * SS])
            img = img.composited(over: shade(g, 1.5, alpha: m.halo)).cropped(to: frameRect)
        }
        let ctr = duoWorld(duo)(V3(x: hinge, y: duoCY, z: 0))
        layers.append((depth(ctr, c), img))
    }
    var out = CIImage.empty()
    if let mac = m.mac, let duo = m.duo, layers.count == 2 {
        // by where the Duo stands, not by the depth of the two middles (which a close, turned lens can invert)
        let local = rotY(duoWorld(duo)(V3(x: hinge, y: duoCY, z: 0)) - mac.pos, -mac.yaw)
        let duoFront = local.z > -mbLidT
        out = duoFront ? layers[1].1.composited(over: layers[0].1) : layers[0].1.composited(over: layers[1].1)
    } else {
        for (_, img) in layers.sorted(by: { $0.0 > $1.0 }) { out = img.composited(over: out) }
    }
    if m.light >= 0 { out = sweep(out, m.light, strength: m.lightK) }
    return out.cropped(to: frameRect)
}

// MARK: keyframes
// A camera move: keys at times, eased between with `ease` (0 = even, 1 = smoothest), as a Catmull-Rom path in each value.
struct Key { let t: Double; let c: Cam }
func K(_ t: Double, _ at: V3, _ k: Double, _ yaw: Double = 0, _ pitch: Double = 0, roll: Double = 0, ox: Double = 0, oy: Double = 0) -> Key {
    Key(t: t, c: Cam(at: at, k: k, yaw: yaw, pitch: pitch, roll: roll, ox: ox, oy: oy))
}
func camAt(_ keys: [Key], _ t: Double, ease: Double = 0.35) -> Cam {
    if t <= keys[0].t { return keys[0].c }
    if t >= keys[keys.count - 1].t { return keys[keys.count - 1].c }
    var i = 0
    while keys[i + 1].t <= t { i += 1 }
    let a = keys[i], b = keys[i + 1]
    let s = (t - a.t) / (b.t - a.t), e = mix(s, smoother(s), ease)
    func lerp(_ f: (Cam) -> Double) -> Double { mix(f(a.c), f(b.c), e) }
    // the distance eases in log space, so a pull-back reads as an even move outward
    let k = exp(mix(log(a.c.k), log(b.c.k), e))
    return Cam(at: vmix(a.c.at, b.c.at, e), k: k, yaw: lerp { $0.yaw }, pitch: lerp { $0.pitch }, roll: lerp { $0.roll },
               ox: lerp { $0.ox }, oy: lerp { $0.oy })
}
// How fast the camera is pulling in or out at t, in film px a frame at the frame's edge: the zoom blur's amount.
func zoomSpeed(_ keys: [Key], _ t: Double, ease: Double = 0.35) -> Double {
    let a = camAt(keys, t - 0.5 / Double(FPS), ease: ease).k, b = camAt(keys, t + 0.5 / Double(FPS), ease: ease).k
    return abs(log(b / a)) * Wd / 2
}

// MARK: the incision (Residency's cold open)
// The app's own opening, drawn here from the app's own code (the shared kit's kit-door.js and kit-surface.css: the
// blade, the blood each lip wells, the drops, the cut faces, the wound bed, the recoil and the hooks) so it can run
// in slow motion and be flown low over, sharp, and look as it does on the phone. One clock: `incision.ms`, the app's
// own milliseconds since the cut began (the take's frame 133.3). In the app, at 2 device px to the point:
//   0-440 ms     the blade: a point of cyan-white light with a 340 pt wake runs the diagonal, bottom left to top
//                right (ease .33,.1,.36,1), a dark cut line and a glow behind it (gone 400-600 ms); the door's words
//                fade in 300 ms, leaving the dark veil, now two halves either side of the cut;
//   behind it    each lip wells blood station by station (heavier on the lower lip), three drops bead on the lower;
//   400-1440 ms  the lips spring apart by their own recoil (to 6.4 pt, overshoot and settle), then the hooks draw
//                them apart (to 56 pt each) over the dark wet bed; the blood fades 800-1160, the bed 900-1400,
//                the halves 980-1440, and the map (the room) is there.
// Everything stays on the screen: the halves are clipped to it as the app's are.
struct Incision { var ms = -1.0 }                         // < 0: not cut yet
var incision = Incision()
let incW = 1398, incH = 2034
let incL = hypot(Double(incW), Double(incH))
let incU = (x: Double(incW) / incL, y: -Double(incH) / incL)              // along the cut
let incN = (x: Double(incH) / incL, y: Double(incW) / incL)               // across it, toward the lower right
let incS = 2.0                                                             // device px to the app's pt
func rgbaPixels(_ img: CGImage) -> [Float] {
    var buf = [UInt8](repeating: 0, count: incW * incH * 4)
    buf.withUnsafeMutableBytes { b in
        let c = CGContext(data: b.baseAddress, width: incW, height: incH, bitsPerComponent: 8, bytesPerRow: incW * 4, space: space,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(img, in: CGRect(x: 0, y: 0, width: incW, height: incH))
    }
    return buf.map { Float($0) / 255 }
}
func rgbaPixels(_ path: String) -> [Float] { rgbaPixels(loadImage(path)) }
// A CSS cubic-bezier easing: the progress at time fraction x.
func cssEase(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ x: Double) -> Double {
    let x = min(1, max(0, x))
    func b(_ s: Double, _ p1: Double, _ p2: Double) -> Double { 3 * (1 - s) * (1 - s) * s * p1 + 3 * (1 - s) * s * s * p2 + s * s * s }
    var lo = 0.0, hi = 1.0
    for _ in 0..<40 { let m = (lo + hi) / 2; if b(m, x1, x2) < x { lo = m } else { hi = m } }
    return b((lo + hi) / 2, y1, y2)
}
// The app's geometry, in its points: the screen, its diagonal, the blood's stations along it.
enum IncApp {
    static let W = Double(incW) / incS, H = Double(incH) / incS, D = hypot(W, H)
    static let A1 = 110.0, A2 = 300.0, bladeMs = 440.0
    static let sc = min(1.25, max(0.85, D / 1698)), M = Int((D / 28).rounded())
    static let g1 = min(12, max(6, D * 0.0052)), g2 = min(120, max(52, min(W, H) * 0.08))
    static func blade(_ ms: Double) -> Double { -A1 + (D + A1 + A2) * cssEase(0.33, 0.1, 0.36, 1, ms / bladeMs) }   // the head, along
    static let st: [(w: Double, tp: Double)] = (0...M).map { i in
        let f = Double(i) / Double(M), y = (f * D + A1) / (D + A1 + A2)
        var lo = 0.0, hi = 1.0
        for _ in 0..<40 { let m = (lo + hi) / 2; if cssEase(0.33, 0.1, 0.36, 1, m) < y { lo = m } else { hi = m } }
        let w = sc * (0.35 + 5.6 * pow(abs(sin(Double(i) * 0.61 + 0.3) * sin(Double(i) * 1.37 + 1.1)), 1.3) + 0.9 * abs(sin(Double(i) * 2.9 + 0.5)))
        return (w, bladeMs * (lo + hi) / 2)
    }
    static func station(_ a: Double) -> (w: Double, tp: Double) {        // between stations, as the app's polygons are
        let f = min(Double(M), max(0, a / D * Double(M))), i = min(M - 1, Int(f)), u = f - Double(i)
        return (st[i].w + (st[i + 1].w - st[i].w) * u, st[i].tp + (st[i + 1].tp - st[i].tp) * u)
    }
    // the lips' offset from the cut, each its own way: recoil, then the hooks
    static func part(_ ms: Double) -> Double {
        let u = (ms - 400) / 1040
        if u <= 0 { return 0 }
        if u < 0.19 { return 1.24 * g1 * cssEase(0.15, 0.75, 0.3, 1, u / 0.19) }
        if u < 0.33 { return mix(1.24 * g1, 0.93 * g1, cssEase(0.45, 0, 0.55, 1, (u - 0.19) / 0.14)) }
        if u < 0.43 { return mix(0.93 * g1, g1, cssEase(0.45, 0, 0.55, 1, (u - 0.33) / 0.1)) }
        return mix(g1, g2, cssEase(0.55, 0, 0.15, 1, (u - 0.43) / 0.57))
    }
    // the three drops on the lower lip: where (pt, the cut's own frame), size, when
    static let drops: [(a: Double, off: Double, rx: Double, ry: Double, at: Double)] = [(0.29, 2.6, 3.6), (0.52, 2.2, 3.1), (0.73, 2.5, 3.4)].enumerated().map { k, q in
        let i = Int((q.0 * Double(M)).rounded())
        return (Double(i) / Double(M) * D, st[i].w * 1.25 * 0.85, q.1, q.2, st[i].tp + 260 + Double(k) * 40)
    }
}
enum IncPix {                                             // the take's own frames, loaded when first used
    static let door = rgbaPixels(phoneFile("res-take-132"))             // the door, before the cut
    static let room = rgbaPixels(phoneFile("res-take-199"))             // the Map, settled
    // The veil (the halves' own dark blue): frame 150 away from the cut and the status bar, smoothed across them.
    // the system's own marks (the clock, Wi-Fi, the camera, the home bar), with a margin: bright or black, top right or bottom
    static func icon(_ f: [Float], _ x: Int, _ y: Int) -> Bool {
        guard (x > 1020 && y < 520) || y > 1930 else { return false }
        for (dx, dy) in [(0, 0), (-6, 0), (6, 0), (0, -6), (0, 6)] {
            let xx = min(incW - 1, max(0, x + dx)), yy = min(incH - 1, max(0, y + dy)), o = (yy * incW + xx) * 4
            let l = 0.3 * f[o] + 0.59 * f[o + 1] + 0.11 * f[o + 2]
            if l > 0.1 || l < 0.03 { return true }
        }
        return false
    }
    static let veil: [Float] = {
        let f = rgbaPixels(phoneFile("res-take-150")), W = incW, H = incH
        var acc = [Float](repeating: 0, count: W * H * 4)
        for y in 0..<H { for x in 0..<W {
            let px = Double(x) + 0.5, py = Double(y) + 0.5 - Double(H)
            let d = px * incN.x + py * incN.y
            let o = (y * W + x) * 4
            let keep: Float = abs(d) < 90 || icon(f, x, y) ? 0 : 1
            acc[o] = f[o] * keep; acc[o + 1] = f[o + 1] * keep; acc[o + 2] = f[o + 2] * keep; acc[o + 3] = keep
        } }
        func box(_ a: inout [Float], _ r: Int) {                           // one horizontal and one vertical pass
            var tmp = [Float](repeating: 0, count: W * H * 4)
            for y in 0..<H { for c in 0..<4 {
                var s: Float = 0
                for x in -r...r { s += a[(y * W + min(W - 1, max(0, x))) * 4 + c] }
                for x in 0..<W {
                    tmp[(y * W + x) * 4 + c] = s / Float(2 * r + 1)
                    s += a[(y * W + min(W - 1, x + r + 1)) * 4 + c] - a[(y * W + max(0, x - r)) * 4 + c]
                }
            } }
            for x in 0..<W { for c in 0..<4 {
                var s: Float = 0
                for y in -r...r { s += tmp[(min(H - 1, max(0, y)) * W + x) * 4 + c] }
                for y in 0..<H {
                    a[(y * W + x) * 4 + c] = s / Float(2 * r + 1)
                    s += tmp[(min(H - 1, y + r + 1) * W + x) * 4 + c] - tmp[(max(0, y - r) * W + x) * 4 + c]
                }
            } }
        }
        for _ in 0..<3 { box(&acc, 80) }
        var out = [Float](repeating: 0, count: W * H * 4)
        for i in stride(from: 0, to: W * H * 4, by: 4) {
            let k = f[i + 3] > 0 ? 1 : 0
            if acc[i + 3] > 0.001 {
                // keep the frame's own pixels where they are the veil; the smoothed veil where they were the cut or the bar
                let px = (i / 4) % W, py = (i / 4) / W
                let d = (Double(px) + 0.5) * incN.x + (Double(py) + 0.5 - Double(H)) * incN.y
                let clean = !(abs(d) < 90 || icon(f, px, py))
                for c in 0..<3 { out[i + c] = clean ? f[i + c] : acc[i + c] / acc[i + 3] }
            }
            out[i + 3] = Float(k)
        }
        return out
    }()
    // The status bar and the home bar (the system's, over everything): where the door frame stands off the veil.
    static let chrome: [Float] = {
        let f = door, v = veil, W = incW, H = incH
        var a = [Float](repeating: 0, count: W * H)
        for y in 0..<H { for x in 0..<W where (x > 1020 && y < 520) || y > 1930 {
            let o = (y * W + x) * 4
            let lf = 0.3 * f[o] + 0.59 * f[o + 1] + 0.11 * f[o + 2], lv = 0.3 * v[o] + 0.59 * v[o + 1] + 0.11 * v[o + 2]
            a[y * W + x] = min(1, max(0, (lf - lv - 0.015) / 0.12, (lv - lf - 0.008) / 0.03))
        } }
        return a
    }()
}
func incisionTexture() -> CIImage {
    let W = incW, H = incH, ms = incision.ms, S = incS
    typealias C = (Double, Double, Double)
    let D = IncApp.D
    let head = IncApp.blade(ms)
    let content = 1 - cssEase(0, 0, 0.58, 1, (ms - 150) / 300)                // the door's words: ease-out, 300 ms (as the take has them)
    let partOff = IncApp.part(ms)                                            // pt
    let halves = 1 - cssEase(0.4, 0, 0.7, 1, (ms - 980) / 460)
    let bloodA = 1 - cssEase(0.4, 0, 0.6, 1, (ms - 800) / 360)
    let bedA = 1 - cssEase(0.4, 0, 0.6, 1, (ms - 900) / 500)
    let hotA = 1 - cssEase(0, 0, 0.58, 1, (ms - 400) / 200)
    let lipA = cssEase(0.2, 0.7, 0.3, 1, (ms - 420) / 340)
    let bladeA = ms < 0.8 * IncApp.bladeMs ? 1 : max(0, 1 - (ms / IncApp.bladeMs - 0.8) / 0.2)
    // premultiplied gradient stops, by distance
    typealias Stop = (Double, Double, Double, Double, Double)               // at, r, g, b, a
    func grad(_ s: [Stop], _ e: Double) -> (C, Double) {
        if e <= s[0].0 { return ((s[0].1, s[0].2, s[0].3), s[0].4) }
        for i in 0..<(s.count - 1) where e < s[i + 1].0 {
            let a = s[i], b = s[i + 1], k = (e - a.0) / (b.0 - a.0)
            let al = a.4 + (b.4 - a.4) * k
            if al < 1e-6 { return ((0, 0, 0), 0) }
            let r = (a.1 * a.4 + (b.1 * b.4 - a.1 * a.4) * k) / al, g = (a.2 * a.4 + (b.2 * b.4 - a.2 * a.4) * k) / al,
                bl = (a.3 * a.4 + (b.3 * b.4 - a.3 * a.4) * k) / al
            return ((r, g, bl), al)
        }
        let l = s[s.count - 1]; return ((l.1, l.2, l.3), l.4)
    }
    let faceA: [Stop] = [(0, 214, 236, 250, 0.55), (1.1, 120, 150, 170, 0.12), (2.2, 36, 5, 10, 0.72), (5, 18, 2, 5, 0.45), (11, 18, 2, 5, 0)]
    let faceB: [Stop] = [(0, 150, 176, 196, 0.18), (1.4, 34, 5, 10, 0.78), (5, 16, 2, 5, 0.5), (12, 16, 2, 5, 0)]
    let bed: [Stop] = [(0, 9, 2, 4, 0), (0.26, 9, 2, 4, 0.5), (0.43, 12, 2, 5, 0.94), (0.484, 20, 2, 7, 1), (0.496, 31, 4, 10, 1), (0.5, 38, 6, 12, 1),
                       (0.505, 29, 4, 9, 1), (0.517, 17, 2, 6, 1), (0.57, 12, 2, 5, 0.94), (0.74, 9, 2, 4, 0.5), (1, 9, 2, 4, 0)]
    let bloom: [Stop] = [(0, 255, 255, 255, 1), (0.04, 240, 252, 255, 0.96), (0.12, 160, 230, 255, 0.5), (0.4, 60, 200, 255, 0.14),
                         (0.7, 34, 190, 255, 0.04), (1, 34, 190, 255, 0)]
    let wake: [Stop] = [(0, 90, 200, 255, 0), (0.4, 110, 210, 255, 0.16), (0.82, 170, 232, 255, 0.6), (0.99, 255, 255, 255, 1), (1, 255, 255, 255, 1)]
    // the glow behind the blade: dashes of these lengths ending at its head (width, colour, alpha)
    let hot: [(Double, Double, C, Double)] = [(560, 9, (90, 205, 255), 0.10), (300, 4.5, (120, 220, 255), 0.16), (150, 1.5, (214, 246, 255), 0.75), (46, 1.6, (255, 255, 255), 1)]
    var out = [UInt8](repeating: 255, count: W * H * 4)
    IncPix.door.withUnsafeBufferPointer { DR in IncPix.room.withUnsafeBufferPointer { RM in IncPix.veil.withUnsafeBufferPointer { VL in
    IncPix.chrome.withUnsafeBufferPointer { CH in out.withUnsafeMutableBufferPointer { O in
        func sample(_ P: UnsafeBufferPointer<Float>, _ x: Double, _ y: Double) -> C? {
            if x < 0 || y < 0 || x > Double(W) || y > Double(H) { return nil }
            let fx = min(Double(W) - 1.001, max(0, x - 0.5)), fy = min(Double(H) - 1.001, max(0, y - 0.5))
            let ix = Int(fx), iy = Int(fy), u = fx - Double(ix), v = fy - Double(iy)
            let i00 = (iy * W + ix) * 4, i10 = i00 + 4, i01 = i00 + W * 4, i11 = i01 + 4
            func ch(_ k: Int) -> Double {
                (Double(P[i00 + k]) * (1 - u) + Double(P[i10 + k]) * u) * (1 - v) + (Double(P[i01 + k]) * (1 - u) + Double(P[i11 + k]) * u) * v
            }
            return (ch(0), ch(1), ch(2))
        }
        func over(_ c: inout C, _ s: C, _ a: Double) {                       // colours 0-1
            let a = min(1, max(0, a)); c = (c.0 + (s.0 - c.0) * a, c.1 + (s.1 - c.1) * a, c.2 + (s.2 - c.2) * a)
        }
        func c255(_ c: C) -> C { (c.0 / 255, c.1 / 255, c.2 / 255) }
        let px1 = 1 / S                                                      // a device px, in pt
        func cover(_ inside: Double) -> Double { min(1, max(0, 0.5 + inside / px1)) }   // AA: signed distance (pt) inside an edge
        for y in 0..<H {
            for x in 0..<W {
                let px = Double(x) + 0.5, py = Double(y) + 0.5, ry = py - Double(H)
                let a = (px * incU.x + ry * incU.y) / S, d = (px * incN.x + ry * incN.y) / S      // pt: along, across
                let o = (y * W + x) * 4, oi = y * W + x
                var c = (Double(RM[o]), Double(RM[o + 1]), Double(RM[o + 2]))              // the room: the Map
                if ms >= 0 {
                    // the wound bed, under the halves
                    let (bc, ba) = grad(bed, (d + 140) / 280)
                    over(&c, c255(bc), ba * bedA)
                    // the halves: each the veil, moved off the cut, clipped to the screen
                    for side in [-1.0, 1.0] {
                        let dl = d - side * partOff                             // in the half's own frame
                        let inside = side < 0 ? -dl : dl
                        guard inside > -px1 else { continue }
                        let sx = px - side * incN.x * partOff * S, sy = py - side * incN.y * partOff * S
                        guard let v = sample(VL, sx, sy) else { continue }
                        var hc = v
                        if let dr = sample(DR, px, py) { over(&hc, dr, content) }
                        over(&c, hc, halves * cover(inside))
                        // its cut face
                        let (fc, fa) = grad(side < 0 ? faceA : faceB, max(0, inside))
                        over(&c, c255(fc), fa * lipA * halves * cover(inside))
                        // its blood, from the cut into the half, where the blade has been
                        guard a > -1, a < D + 1 else { continue }
                        let s = IncApp.station(a)
                        let g = 1 - pow(1 - min(1, max(0, (ms - s.tp - 45) / 520)), 3)
                        let wb = s.w * (side < 0 ? 0.62 : 1.25) * g
                        if wb > 0.01 && bloodA > 0 {
                            let edge = cover(inside)
                            func band(_ m: Double) -> Double { edge * cover(m - inside) }
                            over(&c, c255((30, 3, 7)), 0.45 * bloodA * band(wb * 1.4 + 0.6 * g))
                            over(&c, c255((61, 7, 15)), bloodA * band(wb))
                            over(&c, c255((42, 4, 9)), bloodA * band(wb * 0.38))
                            if wb > 3.4 * IncApp.sc {                               // the wet line
                                let dw = abs(inside - wb * 0.8)
                                over(&c, c255((255, 220, 228)), 0.11 * bloodA * min(1, max(0, 0.5 + (0.35 - dw) / px1)))
                            }
                        }
                        if side > 0 && bloodA > 0 {                                 // the drops, beading and running
                            for q in IncApp.drops {
                                let gq = 1 - pow(1 - min(1, max(0, (ms - q.at) / 460)), 3)
                                guard gq > 0.001 else { continue }
                                // the drop's centre in screen pt (x right, y down), its top fixed as it grows
                                let cx = q.a * incU.x + (q.off + partOff) * incN.x
                                let cyTop = q.a * incU.y + (q.off + partOff) * incN.y - q.ry
                                let cy = cyTop + q.ry * gq + 2.2 * gq * gq
                                let qx = px / S - cx, qy = (py - Double(H)) / S - cy
                                let r = sqrt(qx * qx / (q.rx * q.rx * gq * gq) + qy * qy / (q.ry * q.ry * gq * gq))
                                let rpt = (1 - r) * min(q.rx, q.ry) * gq
                                over(&c, c255((95, 11, 23)), bloodA * cover(rpt))
                            }
                        }
                    }
                    // the cut line and the glow behind the blade (on the screen, not on the halves)
                    if hotA > 0 {
                        func stroke(_ a0: Double, _ a1: Double, _ w: Double) -> Double {   // round-capped, AA
                            let b0 = max(0, a0), b1 = min(D, a1)
                            guard b1 > b0 else { return 0 }
                            let ca = min(max(a, b0), b1), dist = hypot(a - ca, d)
                            return min(1, max(0, 0.5 + (w / 2 - dist) / px1))
                        }
                        over(&c, (2 / 255, 2 / 255, 4 / 255), 0.85 * hotA * stroke(0, head, 1.1))
                        for h in hot { over(&c, c255(h.2), h.3 * hotA * stroke(head - h.0, head, h.1)) }
                    }
                    // the blade
                    if bladeA > 0 {
                        let da = a - head
                        if da > -340 && da <= 0 && abs(d) < 1 + px1 {
                            let (wc, wa) = grad(wake, (da + 340) / 340)
                            over(&c, c255(wc), wa * bladeA * min(1, max(0, 0.5 + (1 - abs(d)) / px1)))
                        }
                        let r = sqrt((da / 110) * (da / 110) + (d / 40) * (d / 40))
                        if r < 1 { let (bc2, ba2) = grad(bloom, r); over(&c, c255(bc2), ba2 * bladeA) }
                    }
                } else if let dr = sample(DR, px, py) { c = dr }
                // the status bar and the home bar, over all of it
                let ka = Double(CH[oi])
                if ka > 0 { over(&c, (Double(DR[o]), Double(DR[o + 1]), Double(DR[o + 2])), ka) }
                O[o] = UInt8(max(0, min(255, c.0 * 255))); O[o + 1] = UInt8(max(0, min(255, c.1 * 255))); O[o + 2] = UInt8(max(0, min(255, c.2 * 255)))
            }
        }
    } } } } }
    let provider = CGDataProvider(data: Data(out) as CFData)!
    let cg = CGImage(width: W, height: H, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: W * 4, space: space,
                     bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil,
                     shouldInterpolate: true, intent: .defaultIntent)!
    return CIImage(cgImage: cg)
}
// A point of the cover screen (its px, top-left origin) `h` above the glass (negative: into it), in the world.
func coverPt3(_ d: Duo, _ x: Double, _ y: Double, _ h: Double) -> V3 {
    realDuo ? duoWorld(d)(fold3(coverLeft + x, coverTop + y, d.theta, duoT + h))
            : duoWorld(d)(fold(88 + x - coverHingeX, 80 + y + coverDrop, d.theta, back: -h))
}
// The same in the cut's own terms (device px): `a` along it from the bottom-left corner, `s` across.
func incPt(_ d: Duo, _ a: Double, _ s: Double, _ h: Double) -> V3 {
    coverPt3(d, a * incU.x + s * incN.x, Double(incH) + a * incU.y + s * incN.y, h)
}
// A take's frame with a touch on it: "mark|frame|kind|x|y|r|alpha". kind "tap": the soft disc a touch leaves; "ring":
// a ring of light, for Touch ID's match.
func markedShot(_ name: String) -> CIImage {
    let f = name.split(separator: "|").map(String.init)
    let base = ciImage(phoneFile(f[1].first!.isNumber ? "res-take-" + f[1] : f[1]))
    let x = Double(f[3])!, y = Double(f[4])!, r = Double(f[5])!, a = Double(f[6])!
    let over = cgImage(incW, incH) { c in
        let rect = CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)
        if f[2] == "tap" {
            c.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.34 * a)); c.fillEllipse(in: rect)
            c.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.5 * a)); c.setLineWidth(3); c.strokeEllipse(in: rect.insetBy(dx: 1.5, dy: 1.5))
        } else {
            c.setShadow(offset: .zero, blur: 26, color: CGColor(srgbRed: 0.45, green: 0.75, blue: 1, alpha: a))
            c.setStrokeColor(CGColor(srgbRed: 0.62, green: 0.84, blue: 1, alpha: a)); c.setLineWidth(5); c.strokeEllipse(in: rect)
        }
    }
    return over.composited(over: base).cropped(to: base.extent)
}
// A camera that looks from `eye` at `target` with `up` the way up in the picture (for flying low over a surface).
func lookCam(_ eye: V3, _ target: V3, _ up: V3, ox: Double = 0, oy: Double = 0) -> Cam {
    let f = vunit(target - eye)
    let pitch = asin(max(-1, min(1, -f.y))) * 180 / .pi, yaw = atan2(f.x, -f.z) * 180 / .pi
    let u = rotX(rotY(up, yaw), pitch)
    var roll = (-Double.pi / 2 - atan2(u.y, u.x)) * 180 / .pi
    while roll > 180 { roll -= 360 }
    while roll <= -180 { roll += 360 }
    return Cam(at: target, k: F / sqrt(vdot(target - eye, target - eye)), yaw: yaw, pitch: pitch, roll: roll, ox: ox, oy: oy)
}
// Two cameras mixed, `e` of the way from a to b: angles the short way round, the distance in log space.
func camMix(_ a: Cam, _ b: Cam, _ e: Double) -> Cam {
    func ang(_ x: Double, _ y: Double) -> Double { var d = y - x; while d > 180 { d -= 360 }; while d < -180 { d += 360 }; return x + d * e }
    return Cam(at: vmix(a.at, b.at, e), k: exp(mix(log(a.k), log(b.k), e)), yaw: ang(a.yaw, b.yaw), pitch: mix(a.pitch, b.pitch, e),
               roll: ang(a.roll, b.roll), ox: mix(a.ox, b.ox, e), oy: mix(a.oy, b.oy, e))
}

// MARK: the films
struct Caption { let t0, t1: Double; let text: String; var top = false }
// Words beside the phone: what was typed to an assistant, as a message (`who` over it, `text` typed from t0 in a soft
// bubble), then `reply` under it from `at`. x, y: the bubble's top left (it is as wide as its words), in film px from the top left.
struct Bubble { let t0, t1: Double; let who: String; let lines: [String]; let at: Double; let reply: String; let x, y: Double }
var bubbles: [Bubble] = []
struct Title { let t0, t1: Double; let text: String; let fill: Fill; let y: Double; let size: Double; var back = false; var x: Double? = nil }   // back: hung behind what is on the stage
var sky: (Double, Double)? = nil
struct Shot { let t0, t1: Double; let fadeIn: Double; let moment: (Double) -> Moment }
var shots: [Shot] = []
var captions: [Caption] = []
var titles: [Title] = []
var endAt = 0.0, duration = 0.0, appName = ""
// dips: moments where the frame goes briefly to black (t, half-length)
var dips: [(Double, Double)] = []
// The card the film opens on, before everything else (`cardLen` s): the app's icon, the stage it is for, its name, and
// what it is, held while the narrator says "Meet …". The film's own clock starts when it ends.
struct Meet { let icon: String; let tint: UInt32; let kicker: String; let title: String; let line: String }
var meet: Meet? = nil
var cardLen = 0.0

// Where things stand: the Mac at the origin, its hinge along x; the Duo upright to its right, a little nearer the lens.
let mac0 = Mac(pos: V3(x: 0, y: 0, z: 0))
let duoHome = V3(x: 3350, y: -1180, z: 700)
// A point of the Mac's screen in its page's px (the app's 1280x800 page; the recording is 3x), and the camera distance
// that shows `w` page px across the frame.
func MP(_ x: Double, _ y: Double) -> V3 {
    fullScreen ? macScreenPt(mac0, 3 * fullK * x, menuH + 3 * fullK * y) : macScreenPt(mac0, winX + 3 * x, winY + 3 * y)
}
func kPage(_ w: Double) -> Double { Wd / (3 * w * (fullScreen ? fullK : 1)) }
// The same for the Duo's screens, in Simulator px: `w` Simulator px across.
func kSim(_ w: Double, _ d: Duo) -> Double { Wd / (w * d.scale) }
// The wide view of both, and its key.
let wideAt = V3(x: 1250, y: -1150, z: 700)
func wide(_ t: Double, k: Double = 0.235, yaw: Double = -9, pitch: Double = -11) -> Key { K(t, wideAt, k, yaw, pitch) }
// The Mac's screen showing a recorded scene from `from` (scene seconds) at film time t0.
func shows(_ scene: String, _ t: Double, _ t0: Double, _ from: Double) -> Mac { var m = mac0; m.screen = scene; m.at = from + (t - t0); return m }
func glide(_ t0: Double, _ t1: Double, fadeIn: Double = 0.3, _ keys: [Key], ease: Double = 0.35, _ make: @escaping (Double, Cam) -> Moment) -> Shot {
    Shot(t0: t0, t1: t1, fadeIn: fadeIn) { t in make(t, camAt(keys, t, ease: ease)) }
}

// The two framings of the Mac. `whole`: the machine, its screen above the caption's clear band. `close`: page point
// (x, y) in the middle, `w` page px across, held still while the app is used.
let UP = -78.0, SYNC_XY = "360|918"
func whole(_ t0: Double, _ t1: Double, _ scene: String, _ from: Double, fadeIn: Double = 0) -> Shot {
    glide(t0, t1, fadeIn: fadeIn, [K(t0, macScreenPt(mac0, winX + 1920, winY + 1164), Wd / 6330, -3, -2, oy: -62), K(t1, macScreenPt(mac0, winX + 1920, winY + 1164), Wd / 6180, -2, -2, oy: -62)]) { t, c in
        Moment(cam: c, mac: shows(scene, t, t0, from)) }
}
func close(_ t0: Double, _ t1: Double, _ scene: String, _ from: Double, _ x: Double, _ y: Double, _ w: Double, fadeIn: Double = 0) -> Shot {
    glide(t0, t1, fadeIn: fadeIn, [K(t0, MP(x, y), kPage(w)), K(t1, MP(x, y), kPage(w))]) { t, c in Moment(cam: c, mac: shows(scene, t, t0, from)) }
}

if film == "dt" {
    macApp = "archeus Deck Tutor"; macMenus = ["Edit", "View", "Window", "Help"]; macTitle = "archeus Deck Tutor"
    appName = "Deck Tutor"
    meet = Meet(icon: "deck-tutor.png", tint: 0xb2acfa, kicker: "BOARDS", title: "Deck Tutor", line: "Your study partner for boards.")
    cardLen = 3.2; dips = [(0, 0.4)]
    // What is in it first: every organ system, then a line asked about (is it high yield, the point, the trap, its
    // source). Then how it studies with you: taught aloud, Recall, ink. Then the phone: sync, the same ink, and both.
    // Every feature is two framings with a straight cut between them: the whole Mac with its benefit under it, then the
    // part being used, close and still (kPage 960 or more, so the screen is never past its own pixels).
    let sR = mmPx / 18.11
    var d0 = Duo(pos: V3(x: 3800, y: mbFloorY - duoCY * sR, z: 700), scale: sR, yaw: -18, theta: 0, inner: "dt-reader-ink", cover: "dt-cover-sync")
    d0.floor = mbFloorY
    // 1. Every system: the whole grid, close on it as it scrolls to the last, and Cardiovascular opened
    shots.append(whole(0, 2.4, "library", 0, fadeIn: 0))
    shots.append(close(2.4, 4.9, "library", 2.4, 640, 400, 1010))
    shots.append(whole(4.9, 6.7, "library", 4.9))
    // 2. High-yield: the line selected and asked about, then the answer
    shots.append(close(6.7, 9.5, "highyield", 0.8, 632, 444, 1210))
    shots.append(close(9.5, 15.9, "highyield", 3.6, 740, 341, 1080))
    // 3. Taught out loud
    shots.append(whole(15.9, 18.1, "teach", 0.3, fadeIn: 0.5))
    shots.append(close(18.1, 21.5, "teach", 2.5, 640, 402, 1080))
    // 4. Recall
    shots.append(close(21.5, 25.2, "recall", 0.95, 640, 330, 960))
    // 5. Ink
    shots.append(whole(25.2, 27.0, "zoom", 0.5))
    shots.append(close(27.0, 30.2, "zoom", 2.3, 640, 300, 960))
    // 6. On the folded Duo: Sync now, and it is all there; 7. it opens on the same slide, the same ink
    let k6 = [K(30.2, duoCoverPt(d0, 660, 690), kSim(2500, d0), 15, 1), K(34.1, duoCoverPt(d0, 660, 690), kSim(2480, d0), 15, 1), K(35.1, duoCoverPt(d0, 700, 1000), kSim(3700, d0), 11, 2, oy: UP)]
    shots.append(glide(30.2, 35.1, fadeIn: 0.5, k6) { t, c in
        var d = d0
        if t < 31.8 { d.cover = "dt-cover-sync" }
        else if t < 32.2 { let u = (t - 31.8) / 0.4; d.cover = String(format: "mark|dt-cover-sync|tap|\(SYNC_XY)|%.1f|%.3f", 52 + 10 * u, smooth(u / 0.25) * (1 - smooth((u - 0.6) / 0.4))) }
        else { d.cover = t < 33.2 ? "dt-cover-syncing" : "dt-cover-synced" }
        return Moment(cam: c, duo: d) })
    let k7 = [K(35.1, duoCoverPt(d0, 700, 1000), kSim(3700, d0), 11, 2, oy: UP), K(37.3, duoInnerPt(d0, 1426, 1003), kSim(4250, d0), 12, 3, oy: UP)]
    shots.append(glide(35.1, 38.5, fadeIn: 0, k7, ease: 1) { t, c in
        var d = d0; d.cover = "dt-cover-synced"; d.theta = 180 * smoother((t - 35.3) / 1.6)
        return Moment(cam: c, duo: d) })
    shots.append(glide(38.5, 41.3, fadeIn: 0, [K(38.5, duoInnerPt(d0, 1800, 1120), kSim(2900, d0), 14, 2), K(41.3, duoInnerPt(d0, 1800, 1120), kSim(2880, d0), 14, 2)]) { t, c in
        var d = d0; d.cover = "dt-cover-synced"; d.theta = 180
        return Moment(cam: c, duo: d) })
    // 8. Both on the desk: the Duo folds and the camera draws back to the Mac, still open on the ink
    let k8 = [K(41.3, V3(x: 3300, y: -900, z: 900), 0.28, 12, -5, oy: UP), K(45.5, V3(x: 1250, y: -1000, z: 900), 0.215, 5, -9, oy: -60)]
    shots.append(glide(41.3, 46.5, fadeIn: 0.5, k8, ease: 1) { t, c in
        var d = d0; d.cover = "dt-cover-today"; d.theta = 180 * (1 - smoother((t - 42.1) / 1.3))
        return Moment(cam: c, mac: shows("zoom", t, 0, 5.8), duo: d, light: (t - 42.3) / 3.2, lightK: 0.1) })
    captions = [
        Caption(t0: 0.1, t1: 2.4, text: "Every organ system."),
        Caption(t0: 4.95, t1: 6.7, text: "All 18, in one deck."),
        Caption(t0: 16.15, t1: 18.1, text: "Taught out loud."),
        Caption(t0: 25.2, t1: 27.0, text: "Ink on any figure."),
        Caption(t0: 36.2, t1: 38.5, text: "Same slide. Same ink."),
        Caption(t0: 43.1, t1: 46.1, text: "On your Mac, and in your pocket."),
    ]
    endAt = 46.5; duration = endAt + 4.8
}

if film == "omfs" {
    macApp = "archeus OMFS"; macMenus = ["Edit", "View", "Window", "Help"]; macTitle = "archeus OMFS"
    appName = "OMFS"
    meet = Meet(icon: "omfs.png", tint: 0x8edbfb, kicker: "THE OR", title: "OMFS", line: "Built for surgical training.")
    cardLen = 3.2; dips = [(0, 0.4)]
    let sR = mmPx / 18.11
    var d0 = Duo(pos: V3(x: 3800, y: mbFloorY - duoCY * sR, z: 700), scale: sR, yaw: -18, theta: 0, inner: "tf-scroll-000", cover: "omc-list")
    d0.floor = mbFloorY
    // What is already in it first: the library, a search, the slide it finds, taught aloud; then a question, answered
    // from a slide it opens. Then what it can also do beside all that: record a lecture and make slides of it. Then the
    // phone, Timefold, and both. Each Mac feature is two framings with a straight cut between: the whole machine with the
    // benefit under it, then the part being used, close and still, never past the recording's own pixels.
    // 1. The library and a search
    shots.append(whole(0, 2.5, "home", 0, fadeIn: 0))
    shots.append(close(2.5, 4.95, "home", 2.5, 640, 420, 960))
    shots.append(whole(4.95, 6.4, "home", 4.95))
    // 2. It teaches the slide aloud
    shots.append(close(6.4, 12.2, "teach", 0.6, 640, 402, 1080, fadeIn: 0))
    // 3. Ask archeus: the question typed, a short answer, and the slide it came from opened
    shots.append(whole(12.2, 14.3, "ask", 0.6, fadeIn: 0.5))
    shots.append(close(14.3, 19.9, "ask", 3.9, 715, 356, 1130))
    shots.append(close(19.9, 22.3, "ask", 9.5, 640, 388, 1230))
    // 4. It can record a lecture: the sheet over that slide, then the words typed as they are said
    shots.append(whole(22.3, 24.9, "record", 1.4, fadeIn: 0.5))
    shots.append(close(24.9, 31.7, "record", 4.2, 760, 330, 1040))
    // 5. Three slides made from it
    shots.append(whole(31.7, 34.0, "review", 0.5))
    shots.append(close(34.0, 36.7, "review", 2.8, 640, 370, 1190))
    // 6. The same lecture on the folded Duo: opened and playing, its transcript with it
    let k6 = [K(36.7, duoCoverPt(d0, 700, 1000), kSim(3900, d0), 22, 2, oy: UP), K(39.5, duoCoverPt(d0, 700, 1000), kSim(3750, d0), 17, 2, oy: UP)]
    func lecture(_ t: Double) -> String {
        if t < 38.3 { return "omc-list" }
        if t < 38.7 { let u = (t - 38.3) / 0.4; return String(format: "mark|omc-list|tap|620|926|%.1f|%.3f", 52 + 10 * u, smooth(u / 0.25) * (1 - smooth((u - 0.6) / 0.4))) }
        if t < 39.15 { return String(format: "push:omc-list>omc-play-0@%.4f", 1 - pow(1 - (t - 38.7) / 0.45, 3)) }
        return "omc-play-\(min(11, Int((t - 39.15) / 1.2)))"
    }
    shots.append(glide(36.7, 40.5, fadeIn: 0.5, k6) { t, c in var d = d0; d.cover = lecture(t); return Moment(cam: c, duo: d) })
    shots.append(glide(40.5, 43.9, fadeIn: 0, [K(40.5, duoCoverPt(d0, 640, 900), kSim(2500, d0), 17, 2), K(43.9, duoCoverPt(d0, 640, 900), kSim(2480, d0), 17, 2)]) { t, c in
        var d = d0; d.cover = lecture(t); return Moment(cam: c, duo: d) })
    // Timefold, on the Duo alone, from the app's own takes (film/recorder/omfs/timefold.md), each used only where no
    // face is in a picture: 7. folded, its drum of months turning from January up to today, then flat on its back; 8. it opens and the days scroll by; 9. the cards turn over to
    // the questions asked on them; 10. a month turned like a page
    let Y = 43.9, T0 = Y + 6.0           // the year on the cover, then the phone lies down
    let dT = Duo(pos: V3(x: 0, y: 0, z: 0), scale: 0.9, yaw: 0, tilt: 0, theta: 0, inner: "tf-scroll-000", cover: "tf-months-185")
    // One camera move from the phone standing to the days on its open screen: the half starts to lift as the phone
    // settles on its back, so nothing stops or jumps between the two.
    var dF = dT; dF.tilt = 90
    shots.append(Shot(t0: Y, t1: T0 + 7.8, fadeIn: 0.5) { t in
        let s = t - T0, y = t - Y
        var d = dT
        d.cover = take("tf-months", y, 185)                    // a frame of the take to a frame of the film
        let lay = smoother((s - 0.5) / 2.3)
        d.tilt = 90 * lay
        d.theta = 180 * smoother((s - 2.45) / 2.15)
        scrolled(&d, (s - 4.3) / 3.4)
        // in one arc past the phone, right of the words; then to the middle as it lies down
        let arc = smoother(y / 9.0), back = smoother((y - 1.0) / 8.0), mid = smoother((s + 0.5) / 2.6)
        let over = smoother((s - 2.2) / 2.3), up = smoother((s - 2.5) / 5.1)
        let folded = duoCoverPt(dT.tilted(90 * lay), 699, 1017 + 260 * lay)
        let cam = Cam(at: vmix(folded, duoInnerPt(dF, 1500, 1003), over),
                      k: kSim(mix(mix(4080, 3740, back), 4000, over), d), yaw: mix(mix(24, -4, arc), -2, up),
                      pitch: mix(mix(-3, -13, smoother((s + 1.2) / 4.2)), -66, up),
                      roll: mix(1.2, 0, arc), ox: mix(330, 0, mid), oy: mix(8, UP, over))
        return Moment(cam: cam, duo: d, halo: mix(0.12, 0.42, smooth((s - 2.6) / 2.0))) })
    var dO = dF; dO.theta = 180
    shots.append(glide(T0 + 7.8, T0 + 12.0, fadeIn: 0, [K(T0 + 7.8, duoInnerPt(dO, 1700, 1150), kSim(2900, dO), -6, -52),
                                                       K(T0 + 12.0, duoInnerPt(dO, 1700, 1100), kSim(2900, dO), -4, -56)]) { t, c in
        var d = dO
        // the turn as the app draws it, captured at a fifth of its speed and played at 0.6x, so the wave reads
        d.inner = take("tf-flip", t - T0 - 8.1, 135)
        return Moment(cam: c, duo: d, halo: 0.42) })
    shots.append(glide(T0 + 12.0, T0 + 15.2, fadeIn: 0, [K(T0 + 12.0, duoInnerPt(dO, 1426, 1003), kSim(4100, dO), 0, -62, oy: UP),
                                                        K(T0 + 15.2, duoInnerPt(dO, 1426, 1003), kSim(4000, dO), 0, -66, oy: UP)]) { t, c in
        var d = dO
        d.inner = take("tf-book", 0.8 + t - T0 - 12.0, 94)      // a new frame of the take every film frame
        return Moment(cam: c, duo: d, halo: 0.42) })
    // 11. Both on the desk, the phone still playing; then the lid comes down
    let E = T0 + 15.2
    let kE = [K(E, V3(x: 1250, y: -1000, z: 900), 0.222, -4, -7, oy: -60), K(E + 5.4, V3(x: 1250, y: -900, z: 1000), 0.212, -2, -11, oy: -60)]
    shots.append(glide(E, E + 5.4, fadeIn: 0.5, kE) { t, c in
        var d = d0; d.cover = "omc-play-5"
        var m = shows("review", t, 0, 6.6)
        m.lid = 110 * (1 - smoother((t - E - 3.2) / 1.8)); m.on = smooth((m.lid - 6) / 34)
        return Moment(cam: c, mac: m, duo: d, light: (t - E - 0.4) / 3.0, lightK: 0.1) })
    captions = [
        Caption(t0: 0.1, t1: 2.5, text: "4,375 slides. Already built in."),
        Caption(t0: 12.45, t1: 14.3, text: "Ask archeus."),
        Caption(t0: 22.55, t1: 24.9, text: "It records lectures, too."),
        Caption(t0: 31.75, t1: 34.0, text: "Your lecture, now slides."),
        Caption(t0: 37.1, t1: 40.3, text: "All of it on your iPhone."),
        Caption(t0: T0 + 5.2, t1: T0 + 7.75, text: "Every slide, day by day."),
        Caption(t0: T0 + 12.4, t1: T0 + 15.0, text: "Back through the months."),
        Caption(t0: E + 0.5, t1: E + 3.2, text: "On your Mac, and in your pocket."),
    ]
    // Timefold has a sky of its own, the app's: the name hangs in it while the phone lies down, and the half that opens
    // swings up in front of the letters
    titles = [Title(t0: T0 + 1.75, t1: T0 + 4.45, text: "Timefold", fill: .sheen, y: 330, size: 210, back: true),
              Title(t0: Y + 0.45, t1: Y + 5.75, text: "Your whole year,", fill: .white, y: 546, size: 84, x: 104),
              Title(t0: Y + 0.75, t1: Y + 5.75, text: "month by month.", fill: .sheen, y: 642, size: 84, x: 104)]
    sky = (Y, T0 + 15.2)
    endAt = E + 5.4; duration = endAt + 4.8
}

// Residency: the film for iPhone Duo (drone.swift and the earlier cut) gets a cold open and a new ending from here,
// on the film's own clock, after the 4.4 s "Meet Residency" card (film/recorder/duo/drone.sh joins them):
//   0-8.9 s    the folded Duo's cover, close: the app's door ("Evening list.", Scrub in with Touch ID; the take's own
//              frames), a touch on Scrub in, the system's Touch ID sheet, the match; one glide down to the bottom-left
//              corner, then the app's own incision drawn here in slow motion (see "the incision"), the camera low over
//              the middle of the cut behind the blade; as the lips part it settles over the Northeast, the halves
//              fading to the Map beneath, onto the earlier film's own close-up of it at 1.0 s (its 30th frame), where
//              it cuts, just before that film pulls back to the whole map;
//   62.1 s on the earlier film's last frames of the folded Duo, matched to drone.swift's camera, then a pull back
//              that finds the MacBook beside it on the Mac app's own Command center, a sweep of light, the lid down,
//              and the end card.
// Phone stills: phone/res-take-000…199 (the live take at 30 fps) and res-cover (drone/cap/cover.png).
// The Mac's page: mac/res-page/ (one frame, the Mac app at 1280x800, 3x).
if film == "res" {
    macApp = "archeus residency"; macMenus = ["File", "Edit", "View", "Window"]; macTitle = ""
    appName = "Residency"
    let dc = Duo(pos: duoHome, scale: 0.9, yaw: -10, theta: 0, cover: "res-take-000")
    func cp(_ x: Double, _ y: Double) -> V3 { duoCoverPt(dc, x, y) }
    // The cold open's clock: the live take (drone/cap/res-take.mov, 30 fps from 3.7 s, as phone/res-take-NNN) has the
    // system's Touch ID sheet arrive at its frame 67 and the finger match at 131; the incision runs to about 165 and the
    // map has settled by 174. Here the sheet comes up at 2.15 and the match is at 3.35: the sheet's still middle is cut.
    func takeFrame(_ t: Double) -> Int {
        let f: Double
        if t < 2.65 { f = 67 + (t - 2.15) * 30 } else { f = 131 - (3.35 - t) * 30 }
        return min(199, max(0, Int(f.rounded())))
    }
    meet = Meet(icon: "residency.png", tint: 0xb6b5fc, kicker: "THE MATCH", title: "Residency", line: "Your guide to the Match.")
    cardLen = 3.2
    // The door, the touch on Scrub in, the Touch ID sheet and the match; then one glide down to the screen's bottom-left
    // corner, and the incision in slow motion (the app's 1.5 s over 4.1 s: the blade at a sixth of its speed, the
    // opening at about half), the camera low over the middle of the cut, behind the blade, the halves to either side;
    // as the lips part it settles, in one move, down over the Northeast, the halves fading to the Map beneath it, onto
    // the earlier film's own view at 1.0 s (sharp, just before it pulls back to the whole map), where it cuts.
    let k1 = [K(0, cp(560, 760), kSim(2350, dc), 13, -5),         // the day: "Evening list."
              K(1.3, cp(560, 800), kSim(2300, dc), 10, -4),
              K(2.05, cp(560, 1480), kSim(2150, dc), 8, -4),        // down to Scrub in and its fingerprint
              K(3.25, cp(690, 1000), kSim(2350, dc), 4, -3)]        // back for the Touch ID sheet
    let glideA = 3.55, cutA = 4.5, bladeT = 2.2, openT = 1.9
    let endO = cutA + bladeT + openT + 0.3                               // 8.9: the app's 1500 ms (the Map alone) at 8.6
    // the app's clock: a sixth of its speed for the blade, then about half for the opening, eased between
    let rate1 = IncApp.bladeMs / bladeT, rate2 = (1500 - IncApp.bladeMs) / openT
    func appMs(_ t: Double) -> Double {
        if t <= cutA { return t < cutA ? -1 : 0 }
        let n = 240, h = (t - cutA) / Double(n)
        var m = 0.0
        for i in 0..<n {
            let tt = cutA + (Double(i) + 0.5) * h
            m += h * mix(rate1, rate2, smooth((tt - (cutA + bladeT - 0.25)) / 0.5))
        }
        return m
    }
    // low over the cut, behind the blade, looking along it; steady, no bank
    func flight(_ t: Double) -> Cam {
        let u = smoother((t - cutA + 0.15) / (bladeT + 0.9))
        let s = mix(0, 0.7 * incL, u)
        let eye = incPt(dc, s - 1050, 0, 760), target = incPt(dc, s + 430, 0, 0)
        return lookCam(eye, target, incPt(dc, s, 0, 1) - incPt(dc, s, 0, 0))
    }
    // where it settles: the whole phone, the Map on it
    func tune(_ k: String, _ v: Double) -> Double { Double(ProcessInfo.processInfo.environment[k] ?? "") ?? v }
    let ne = K(endO, cp(700, 1000), kSim(3800, dc), 9, 2, oy: UP).c
    let settleA = cutA + bladeT - 0.45
    shots.append(Shot(t0: 0, t1: endO, fadeIn: 0) { t in
        var d = dc
        var c: Cam
        if t < 3.62 {
            c = t < glideA ? camAt(k1, t, ease: 0.55) : camMix(camAt(k1, t, ease: 0.55), flight(cutA), smoother((t - glideA) / (cutA + 0.15 - glideA)))
            if t < 3.3 {
                let f = takeFrame(t)
                if t > 1.72 && t < 2.2 {                                      // the touch on Scrub in
                    let u = (t - 1.72) / 0.48
                    d.cover = String(format: "mark|%03d|tap|291|1771|%.1f|%.3f", f, 52 + 10 * u, smooth(u / 0.25) * (1 - smooth((u - 0.6) / 0.4)))
                } else { d.cover = "res-take-" + String(format: "%03d", f) }
            } else {                                                          // the finger matches: a ring of light on the sheet's fingerprint
                let u = (t - 3.3) / 0.32
                d.cover = String(format: "mark|128|ring|256|737|%.1f|%.3f", 70 + 60 * easeOutQuint(u), 1 - smooth(u))
            }
            return Moment(cam: c, duo: d)
        }
        incision = Incision(ms: appMs(t))
        d.cover = t < cutA ? "res-take-132" : "incision"
        if t < cutA + 0.15 {
            c = camMix(camAt(k1, t, ease: 0.55), flight(cutA), smoother((t - glideA) / (cutA + 0.15 - glideA)))
        } else {
            c = camMix(flight(t), ne, smoother((t - settleA) / (endO - 1.0 / 30 - settleA)))
        }
        return Moment(cam: c, duo: d)
    })
    // The app, from its own page recorded live (film/recorder/duo/live.cjs), on the open phone. The phone stands as the
    // cold open left it, then turns to face the lens as it opens; each screen is the whole phone, then a straight cut in.
    var d1 = dc; d1.cover = "res-map"
    let A = endO
    let kA = [Key(t: A, c: ne), Key(t: A + 1.4, c: ne),
              K(A + 3.3, duoInnerPt(dc, 1426, 1003), kSim(4250, dc), 8, 2, oy: UP), K(A + 4.8, duoInnerPt(dc, 1426, 1003), kSim(4250, dc), 8, 2, oy: UP)]
    shots.append(glide(A, A + 4.8, fadeIn: 0, kA, ease: 1) { t, c in
        var d = d1; d.theta = 180 * smoother((t - A - 1.4) / 1.6); d.inner = take("rl-map", t - A - 1.7, 150)
        return Moment(cam: c, duo: d) })
    d1.theta = 180
    func open(_ t0: Double, _ t1: Double, _ scene: String, _ from: Double, _ last: Int, wide: Bool, _ x: Double = 1426, _ y: Double = 930, fadeIn: Double = 0) {
        let a = wide ? K(t0, duoInnerPt(dc, 1426, 1003), kSim(4250, dc), 8, 2, oy: UP) : K(t0, duoInnerPt(dc, x, y), kSim(3000, dc), 10, 0)
        shots.append(glide(t0, t1, fadeIn: fadeIn, [a, Key(t: t1, c: a.c)]) { t, c in
            var d = d1; d.inner = take(scene, from + t - t0, last); return Moment(cam: c, duo: d) })
    }
    open(A + 4.8, A + 7.2, "rl-map", 3.1, 150, wide: false)
    let P = A + 7.2
    open(P, P + 4.4, "rl-program", 0.6, 165, wide: false, fadeIn: 0.5)
    open(P + 4.4, P + 7.4, "rl-compare", 0.3, 120, wide: true)
    open(P + 7.4, P + 11.6, "rl-deadlines", 0.5, 150, wide: false)
    open(P + 11.6, P + 14.4, "rl-externships", 0.4, 135, wide: false)
    open(P + 14.4, P + 18.6, "rl-rank", 0.5, 150, wide: false)
    // Claude adds a to-do, and it lands on the page: what was typed on the left, the phone on the right
    let Q = P + 18.6
    shots.append(glide(Q, Q + 7.0, fadeIn: 0.5, [K(Q, duoInnerPt(dc, 1750, 1003), kSim(4700, dc), 10, 1, ox: 430), K(Q + 7, duoInnerPt(dc, 1750, 1003), kSim(4600, dc), 8, 1, ox: 430)]) { t, c in
        var d = d1; d.inner = take("rl-assist", t - Q, 210); return Moment(cam: c, duo: d) })
    bubbles = [Bubble(t0: Q + 0.4, t1: Q + 6.9, who: "Claude", lines: ["Remind me to email", "the Michigan coordinator", "by December 21."], at: Q + 3.2, reply: "Added to your to-dos.", x: 70, y: 440)]
    // And on the Mac: asked, answered from the list
    let M = Q + 7.0
    shots.append(whole(M, M + 2.1, "res-ask", 0.2, fadeIn: 0.5))
    shots.append(close(M + 2.1, M + 7.2, "res-ask", 2.6, 640, 300, 960))
    // Both on the desk, then the lid
    let E = M + 7.2
    var dE = dc; dE.pos = V3(x: duoHome.x + 450, y: mbFloorY - duoCY * mmPx / 18.11, z: duoHome.z); dE.scale = mmPx / 18.11; dE.yaw = -18; dE.cover = "res-cover"; dE.floor = mbFloorY
    let kE = [K(E, V3(x: 1250, y: -1000, z: 900), 0.222, -4, -7, oy: -60), K(E + 5.2, V3(x: 1250, y: -900, z: 1000), 0.212, -2, -11, oy: -60)]
    shots.append(glide(E, E + 5.2, fadeIn: 0.5, kE) { t, c in
        var m = mac0; m.screen = "res-page"; m.at = 0
        m.lid = 110 * (1 - smoother((t - E - 3.0) / 1.8)); m.on = smooth((m.lid - 6) / 34)
        return Moment(cam: c, mac: m, duo: dE, light: (t - E - 0.4) / 3.0, lightK: 0.1) })
    captions = [
        Caption(t0: A + 0.1, t1: A + 2.4, text: "All 114 programs."),
        Caption(t0: A + 2.8, t1: A + 4.8, text: "Your list, lit up."),
        Caption(t0: P + 4.5, t1: P + 7.4, text: "Side by side."),
        Caption(t0: M + 0.25, t1: M + 2.1, text: "Ask archeus."),
        Caption(t0: E + 0.4, t1: E + 3.0, text: "On your Mac, too."),
    ]
    dips = [(0, 0.4)]
    endAt = E + 5.2; duration = endAt + 4.8
}

// A check of the incision alone: INC_TEST="ms,ms,..." writes the screen at those app milliseconds and stops.
if let list = ProcessInfo.processInfo.environment["INC_TEST"], film == "res" {
    for v in list.split(separator: ",") {
        incision = Incision(ms: Double(v)!)
        let img = incisionTexture()
        try! ci.writePNGRepresentation(of: img, to: URL(fileURLWithPath: (ProcessInfo.processInfo.environment["INC_OUT"] ?? ".") + "/inc-\(v).png"),
                                       format: .RGBA8, colorSpace: space)
    }
    exit(0)
}

// The website's phones, from the films' own Duo: STILL="name|yaw|pitch|width|theta|screen,..." writes each Duo alone, on
// nothing, to STILL_OUT/name.png, `width` device px across the frame, open by `theta` (0 folded, 180 flat), and prints where
// the open screen's corners fall in it (px from the top left). See recorder/site-phones.sh.
if let list = ProcessInfo.processInfo.environment["STILL"] {
    for item in list.split(separator: ",") {
        let p = item.split(separator: "|").map(String.init), th = Double(p[4])!
        let d = Duo(pos: V3(x: 0, y: 0, z: 0), scale: 0.9, yaw: 0, tilt: 0, theta: th, inner: p[5], cover: "tf-cover")
        let at = vmix(duoCoverPt(d, 699, 1017), duoInnerPt(d, 1426.5, 1003.5), smooth(th / 180))
        let c = Cam(at: th < 1 ? duoCoverPt(d, 699, 1017) : at, k: kSim(Double(p[3])!, d), yaw: Double(p[1])!, pitch: Double(p[2])!, roll: 0, ox: 0, oy: 0)
        let img = duoLayer(d, c).cropped(to: frameRect)
        try! ci.writePNGRepresentation(of: img.composited(over: CIImage(color: .clear).cropped(to: frameRect)), to: URL(fileURLWithPath:
            ProcessInfo.processInfo.environment["STILL_OUT"]! + "/" + p[0] + ".png"), format: .RGBA8, colorSpace: space)
        print(p[0], [(0.0, 0.0), (2853.0, 2007.0)].map { project(duoInnerPt(d, $0.0, $0.1), c) })
    }
    exit(0)
}

// MARK: render
let noCaptions = ProcessInfo.processInfo.environment["STAGE_NO_CAPTIONS"] != nil
let capFont = font("FKGroteskTrial-Medium.otf", 54)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let scrim = CGGradient(colorsSpace: space, colors: [rgb(0x020304, 0.97), rgb(0x020304, 0.9), rgb(0x020304, 0)] as CFArray, locations: [0, 0.5, 1])!
func draw(_ ctx: CGContext, _ img: CIImage, alpha: Double) {
    let small = img.cropped(to: frameRect).applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: outK / SS, kCIInputAspectRatioKey: 1])
    let cg = ci.createCGImage(small, from: CGRect(x: 0, y: 0, width: Wo, height: Ho))!
    ctx.saveGState(); ctx.setAlpha(alpha); ctx.draw(cg, in: full); ctx.restoreGState()
}
let kickerFont = font("FKGroteskTrial-Medium.otf", 30), meetFont = font("FKGroteskTrial-Medium.otf", 124)
// The 1024 px icons the suite film uses (the site's are 140 px, too small for a film).
let appIconDir = ProcessInfo.processInfo.environment["APP_ICONS"] ?? (fontsDir + "/../../../film/recorder/app-icons")
let meetIcon: CGImage? = meet.map { loadImage(appIconDir + "/" + $0.icon) }
func drawCard(_ ctx: CGContext, _ m: Meet, _ t: Double) {
    // The suite film's chapter card (journey.swift): the app's light washes the whole frame and drifts, the icon rises in.
    drawBackdrop(ctx)
    let out = (t - (cardLen - 0.55)) / 0.5
    let wash = smooth((t + 0.6) / 1.2) * (1 - smooth(out))
    func aura(_ a: Double) -> CGGradient {
        CGGradient(colorsSpace: space, colors: [rgb(m.tint, a), rgb(m.tint, a * 0.35), rgb(m.tint, 0)] as CFArray, locations: [0, 0.45, 1])!
    }
    let c1 = CGPoint(x: Wd * (0.5 + 0.05 * sin(t * 0.21)), y: Hd * (0.42 + 0.03 * cos(t * 0.17)))
    ctx.drawRadialGradient(aura(0.18 * wash), startCenter: c1, startRadius: 0, endCenter: c1, endRadius: Wd * 0.55, options: [])
    let c2 = CGPoint(x: Wd * (0.18 + 0.04 * cos(t * 0.13)), y: Hd * (0.86 + 0.03 * sin(t * 0.19)))
    ctx.drawRadialGradient(aura(0.18 * 0.55 * wash), startCenter: c2, startRadius: 0, endCenter: c2, endRadius: Wd * 0.42, options: [])
    if let icon = meetIcon {
        let a = smooth(t / 0.55) * (1 - smooth(out))
        let size = 136.0 * mix(0.9, 1, easeOutQuint(t / 1.0)), cy = 420.0 + 24 * (1 - easeOutQuint(t / 1.0)) - 14 * smooth(out)
        ctx.saveGState(); ctx.setAlpha(a); ctx.interpolationQuality = .high
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 40, color: rgb(0x000000, 0.55))
        ctx.draw(icon, in: CGRect(x: Wd / 2 - size / 2, y: Hd - cy - size / 2, width: size, height: size))
        ctx.restoreGState()
    }
    drawLine(ctx, Line(text: m.kicker, font: kickerFont, fill: .tint(m.tint), y: 560, delay: 0.3, track: 0.16), age: t, out: out)
    drawLine(ctx, Line(text: m.title, font: meetFont, fill: .sheen, y: 660, delay: 0.42), age: t, out: out)
    drawLine(ctx, Line(text: m.line, font: sub, fill: .soft, y: 772, delay: 0.62), age: t, out: out)
    drawVignette(ctx)
    drawGrain(ctx)
    ctx.setFillColor(rgb(0x000000, 1 - smooth(t / 0.5))); ctx.fill(full)
}
// MARK: the wall
// Before the end card, everything the app does at once, the way Apple closes each part of a keynote: a wall of tiles,
// small real screens (the same captures the film uses) and feature names (tools/app-features.py), the app's name in the
// middle. It opens close on one tile and a single pull back finds the rest. OMFS opens on its twelve units, each with the
// icon the iPhone app gives it (ios App/Shell/Flavor.swift deckSymbol; the skull and the plate are the app's own
// drawings). The other icons are the apps' own line icons (film/recorder/wall/icons, from the reader page's set).
enum TileKind {
    case shot(String, String, Double, Double, Double)        // label, picture, crop x, y, width (fractions of the picture)
    case card(String, String)                                // icon, label
    case name, units
}
struct Tile { let c, r, w, h: Double; let kind: TileKind
    var rect: CGRect { CGRect(x: 56 + c * 152, y: 48 + r * 139.5, width: w * 152 - 16, height: h * 139.5 - 16) } }
struct Wall { var tiles: [Tile]; var hero: Int; var zoom: Double; var pull: Double; var pullLen: Double; var length: Double }
var wall: Wall? = nil
var wallAt = 0.0
let iconDir = ProcessInfo.processInfo.environment["WALL_ICONS"] ?? (fontsDir + "/../../../film/recorder/wall/icons")
let units: [(String, String)] = [("skull", "Anatomy"), ("sf:waveform.path.ecg", "Peri-Operative"), ("sf:syringe", "Anesthesia"), ("plate", "Teeth & Titanium"),
    ("sf:ruler", "Orthognathic"), ("sf:bandage", "Trauma"), ("sf:figure.and.child.holdinghands", "Cleft Lip & Palate"), ("sf:gearshape.2", "TMJ"),
    ("sf:face.smiling", "Cosmetics"), ("sf:microbe", "Pathology"), ("sf:scissors", "Ablation"), ("sf:puzzlepiece.extension", "Reconstruction")]
func cards(_ c0: Double, _ r0: Double, _ cols: Int, _ list: [(String, String)]) -> [Tile] {
    list.enumerated().map { i, x in Tile(c: c0 + 2 * Double(i % cols), r: r0 + Double(i / cols), w: 2, h: 1, kind: .card(x.0, x.1)) }
}
if film == "omfs" {
    wall = Wall(tiles: [
        Tile(c: 4, r: 0, w: 4, h: 3, kind: .units),
        Tile(c: 4, r: 3, w: 4, h: 2, kind: .name),
        Tile(c: 0, r: 0, w: 4, h: 3, kind: .shot("Record a lecture", "mac/record/00250.jpg", 0, 0.02, 1)),
        Tile(c: 8, r: 0, w: 4, h: 3, kind: .shot("Taught out loud", "mac/teach/00150.jpg", 0.09, 0.08, 0.82)),
        Tile(c: 0, r: 3, w: 4, h: 2, kind: .shot("Search every slide", "mac/home/00140.jpg", 0.2, 0.25, 0.6)),
        Tile(c: 8, r: 3, w: 4, h: 2, kind: .shot("Timefold", "phone/tf-book-094.jpg", 0.035, 0.09, 0.865)),
        Tile(c: 0, r: 5, w: 3, h: 3, kind: .shot("Slides from a lecture", "mac/review/00115.jpg", 0.07, 0.08, 0.51)),
        Tile(c: 9, r: 5, w: 3, h: 3, kind: .shot("Lectures on iPhone", "phone/om-lecture-play.png", 0.035, 0.12, 0.53)),
    ] + cards(3, 5, 3, [("ntQuestion", "Quiz and recall"), ("pen", "Mark it up"), ("spark", "Ask archeus"),
                        ("notes", "Notes that link"), ("book", "Source books"), ("ntClipboard", "Clinical tools"),
                        ("mic", "Say \u{201C}archeus\u{201D}"), ("sound", "Works with Siri"), ("ntLink", "archeus Link")]),
        hero: 0, zoom: 2.8, pull: 3.0, pullLen: 2.9, length: 9.4)
}
if film == "dt" {
    wall = Wall(tiles: [
        Tile(c: 0, r: 0, w: 4, h: 3, kind: .shot("Taught out loud", "mac/teach/00150.jpg", 0.09, 0.08, 0.82)),
        Tile(c: 4, r: 2, w: 4, h: 2, kind: .name),
        Tile(c: 4, r: 0, w: 4, h: 2, kind: .shot("Quick recall", "mac/recall/00060.jpg", 0.2, 0.15, 0.6)),
        Tile(c: 8, r: 0, w: 4, h: 3, kind: .shot("Ink on any figure", "mac/zoom/00120.jpg", 0.1, 0.135, 0.76)),
        Tile(c: 0, r: 3, w: 4, h: 3, kind: .shot("Today\u{2019}s plan", "phone/dt-today.png", 0.0, 0.118, 0.9)),
        Tile(c: 8, r: 3, w: 4, h: 3, kind: .shot("Sticky notes", "site/mac-note.webp", 0.47, 0.3, 0.53)),
    ] + cards(4, 4, 2, [("moon", "Hide answers"), ("spark", "Ask archeus"), ("grid", "Practice test folders"), ("sound", "Works with Siri")])
      + cards(0, 6, 6, [("search", "Search every deck"), ("refresh", "Due review"), ("ntChart", "Levels and scores"), ("hi", "Highlight"), ("notes", "Notes pages"), ("book", "Reader view"),
                        ("text", "Select and ask"), ("mic", "Say \u{201C}archeus\u{201D}"), ("ntBulb", "Vignette me"), ("lock", "Stays on your Mac"), ("ntKey", "Keyboard first"), ("ntLink", "archeus Link")]),
        hero: 0, zoom: 2.6, pull: 0.7, pullLen: 3.0, length: 7.6)
}
if film == "res" {
    wall = Wall(tiles: [
        Tile(c: 4, r: 0, w: 4, h: 3, kind: .shot("All 114 programs", "phone/res-map.png", 0.02, 0.355, 0.96)),
        Tile(c: 3, r: 3, w: 6, h: 2, kind: .name),
        Tile(c: 0, r: 0, w: 4, h: 3, kind: .shot("Command center", "mac/res-page/00000.jpg", 0.22, 0.0, 0.78)),
        Tile(c: 8, r: 0, w: 4, h: 3, kind: .shot("Every program, in depth", "hi/program-p072.png", 0, 0.0, 1)),
        Tile(c: 0, r: 3, w: 3, h: 3, kind: .shot("Compare", "hi/compare.png", 0.0, 0.14, 1)),
        Tile(c: 9, r: 3, w: 3, h: 3, kind: .shot("Deadlines", "hi/deadlines.png", 0.0, 0.2, 1)),
        Tile(c: 0, r: 6, w: 3, h: 2, kind: .shot("Externship planner", "hi/externships.png", 0.0, 0.16, 1)),
        Tile(c: 9, r: 6, w: 3, h: 2, kind: .shot("Rank list", "hi/rank.png", 0.0, 0.145, 1)),
    ] + cards(3, 5, 3, [("target", "My chances"), ("refresh", "Should I retake?"), ("ntChart", "Scorecard and fit"),
                        ("spark", "Ask archeus"), ("ntMemo", "Letters"), ("ntClipboard", "Checklist"),
                        ("ntQuestion", "Interview prep"), ("sound", "Works with Siri"), ("ntLink", "Claude and Muse")]),
        hero: 0, zoom: 2.6, pull: 0.7, pullLen: 3.0, length: 7.6)
}
var shotsEnd = endAt                                      // where the last shot gives way: to the wall, or to the end card
if let w = wall { wallAt = endAt; endAt += w.length; duration += w.length }

var wallShots: [Int: CGImage] = [:]
func wallShot(_ i: Int, _ file: String, _ x: Double, _ y: Double, _ w: Double, _ box: CGSize) -> CGImage {
    if let c = wallShots[i] { return c }
    let path = file.hasPrefix("site/") ? fontsDir + "/" + file.dropFirst(5) : assets + "/" + file
    let src = loadImage(path), sw = Double(src.width), cw = w * sw
    let ch = cw * box.height / box.width, y0 = y * Double(src.height)
    let part = src.cropping(to: CGRect(x: x * sw, y: y0, width: cw, height: min(ch, Double(src.height) - y0)))!
    // close tiles keep their detail; the rest are drawn once at twice their size, so the wall stays still and clean
    let k = min(1, (i == wall!.hero ? 3.0 : 2.0) * box.width / cw)
    let ow = Int((Double(part.width) * k).rounded()), oh = Int((Double(part.height) * k).rounded())
    let small = CIImage(cgImage: part).clampedToExtent().applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: k, kCIInputAspectRatioKey: 1])
    let img = ci.createCGImage(small, from: CGRect(x: 0, y: 0, width: ow, height: oh))!
    wallShots[i] = img
    return img
}
var iconCache: [String: CGImage] = [:]
func iconMask(_ name: String) -> CGImage {
    if let c = iconCache[name] { return c }
    let img: NSImage
    if name.hasPrefix("sf:") {
        guard let s = NSImage(systemSymbolName: String(name.dropFirst(3)), accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 100, weight: .regular)) else { fatalError("no symbol " + name) }
        img = s
    } else {
        guard let s = NSImage(contentsOfFile: iconDir + "/" + name + ".svg") else { fatalError("no icon " + name) }
        img = s
    }
    let k = 320 / max(img.size.width, img.size.height)
    let w = Int(img.size.width * k), h = Int(img.size.height * k)
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    img.draw(in: NSRect(x: 0, y: 0, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    iconCache[name] = c.makeImage()!
    return iconCache[name]!
}
// An icon in one colour, fitted in a box `s` across centred at (x, y); the context is y up.
func drawIcon(_ c: CGContext, _ name: String, _ x: Double, _ y: Double, _ s: Double, _ color: CGColor) {
    let m = iconMask(name), k = s / Double(max(m.width, m.height))
    let r = CGRect(x: x - Double(m.width) * k / 2, y: y - Double(m.height) * k / 2, width: Double(m.width) * k, height: Double(m.height) * k)
    c.saveGState(); c.beginTransparencyLayer(in: r, auxiliaryInfo: nil)
    c.draw(m, in: r); c.setBlendMode(.sourceIn); c.setFillColor(color); c.fill(r)
    c.endTransparencyLayer(); c.restoreGState()
}
func wallText(_ c: CGContext, _ s: String, _ f: CTFont, _ color: CGColor, _ x: Double, _ y: Double, center: Bool = false, maxW: Double = 1e9) {
    let size = Double(CTFontGetSize(f))
    let a: [CFString: Any] = [kCTFontAttributeName: f, kCTKernAttributeName: -0.018 * size, kCTForegroundColorAttributeName: color]
    let l = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, a as CFDictionary))
    let w = Double(CTLineGetTypographicBounds(l, nil, nil, nil))
    if w > maxW { FileHandle.standardError.write("too wide: \(s) \(w) > \(maxW)\n".data(using: .utf8)!) }
    c.textPosition = CGPoint(x: center ? x - w / 2 : x, y: y - size * 0.35)
    CTLineDraw(l, c)
}
let labelFont = font("FKGroteskTrial-Medium.otf", 25), cardFont = font("FKGroteskTrial-Medium.otf", 21), unitFont = font("FKGroteskTrial-Medium.otf", 15)
let nameFont = font("FKGroteskTrial-Medium.otf", 84)
let tileFill = grad([(0, 0x1a2436, 1), (1, 0x0d131e, 1)])
func drawWall(_ ctx: CGContext, _ w: Wall, _ t: Double) {
    let hero = w.tiles[w.hero].rect, tint = meet!.tint
    // one move: a slow drift in on the first tile, then back to the whole wall, which never quite stops
    let e = smoother((t - w.pull) / w.pullLen)
    let z = exp(mix(log(w.zoom * (1 + 0.012 * t)), log(1 - 0.0035 * max(0, t - w.pull - w.pullLen)), e))
    // the centre follows the zoom, so the first tile stays where it is in the picture as it shrinks into place
    let f = (1 / z - 1 / w.zoom) / (1 - 1 / w.zoom), g = clamp(f)
    let cx = mix(hero.midX, Wd / 2, g), cy = mix(hero.midY, Hd / 2, g)
    let leave = smooth((t - (w.length - 0.55)) / 0.5)
    ctx.saveGState()
    ctx.setAlpha(1 - leave)
    ctx.translateBy(x: Wd / 2, y: Hd / 2); ctx.scaleBy(x: z, y: z); ctx.translateBy(x: -cx, y: cy - Hd)
    ctx.interpolationQuality = .high
    for (i, tile) in w.tiles.enumerated() {
        let r0 = tile.rect
        let dist = hypot(r0.midX - hero.midX, r0.midY - hero.midY)
        let at = i == w.hero ? 0 : w.pull + 0.25 + dist / 1250 * 1.15
        let a = smooth((t - at) / 0.55)
        if a <= 0 { continue }
        let s = i == w.hero ? 1 : mix(0.9, 1, easeOutQuint((t - at) / 1.1))
        let r = CGRect(x: r0.minX, y: Hd - r0.maxY, width: r0.width, height: r0.height)       // y up
        ctx.saveGState()
        ctx.setAlpha(a * (1 - leave))
        ctx.translateBy(x: r.midX, y: r.midY); ctx.scaleBy(x: s, y: s); ctx.translateBy(x: -r.midX, y: -r.midY)
        ctx.beginTransparencyLayer(in: r.insetBy(dx: -2, dy: -2), auxiliaryInfo: nil)
        let shape = rounded(r, 26)
        ctx.saveGState(); ctx.addPath(shape); ctx.clip()
        ctx.drawLinearGradient(tileFill, start: CGPoint(x: r.minX, y: r.maxY), end: CGPoint(x: r.minX, y: r.minY), options: [])
        switch tile.kind {
        case .shot(let label, let file, let x, let y, let cw):
            wallText(ctx, label, labelFont, rgb(0xf5f7fb), r.minX + 24, r.maxY - 32, maxW: r.width - 40)
            let box = CGRect(x: r.minX + 20, y: r.minY - 2, width: r.width - 40, height: r.height - 60)
            let img = wallShot(i, file, x, y, cw, box.size)
            let h = box.width * Double(img.height) / Double(img.width)
            let pr = CGRect(x: box.minX, y: box.maxY - h, width: box.width, height: h)
            let pp = rounded(CGRect(x: box.minX, y: box.minY - 40, width: box.width, height: box.height + 40), 14)
            ctx.saveGState(); ctx.addPath(pp); ctx.clip(); ctx.setFillColor(rgb(0x070b12)); ctx.fill(box)
            ctx.draw(img, in: pr); ctx.restoreGState()
            ctx.addPath(pp); ctx.setStrokeColor(rgb(0xffffff, 0.1)); ctx.setLineWidth(1); ctx.strokePath()
        case .card(let icon, let label):
            drawIcon(ctx, icon, r.minX + 38, r.maxY - 42, 34, rgb(tint))
            wallText(ctx, label, cardFont, rgb(0xf5f7fb), r.minX + 22, r.minY + 29, maxW: r.width - 34)
        case .name:
            let glow = grad([(0, tint, 0.3), (1, tint, 0.02)])
            ctx.drawRadialGradient(glow, startCenter: CGPoint(x: r.midX, y: r.midY), startRadius: 0, endCenter: CGPoint(x: r.midX, y: r.midY), endRadius: r.width * 0.62, options: [])
            // a long name is set smaller, icon and all, so the tile keeps an even margin round it
            func wide(_ size: Double) -> Double {
                Double(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, meet!.title as CFString,
                    [kCTFontAttributeName: font("FKGroteskTrial-Medium.otf", size), kCTKernAttributeName: -0.035 * size] as CFDictionary)), nil, nil, nil)) }
            let nk = min(1, (r.width - 112) / (124 + wide(84))), ns = 84 * nk
            let attrs: [CFString: Any] = [kCTFontAttributeName: nk == 1 ? nameFont : font("FKGroteskTrial-Medium.otf", ns), kCTKernAttributeName: -0.035 * ns]
            let l = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, meet!.title as CFString, attrs as CFDictionary))
            let tw = Double(CTLineGetTypographicBounds(l, nil, nil, nil)), ic = 96.0 * nk, gap = 28.0 * nk
            let x0 = r.midX - (ic + gap + tw) / 2
            if ic + gap + tw > r.width - 30 { FileHandle.standardError.write("name too wide\n".data(using: .utf8)!) }
            let ir = CGRect(x: x0, y: r.midY - ic / 2, width: ic, height: ic)
            ctx.saveGState(); ctx.addPath(rounded(ir, ic * 0.2237)); ctx.clip(); ctx.draw(meetIcon!, in: ir); ctx.restoreGState()
            ctx.saveGState()
            ctx.textPosition = CGPoint(x: x0 + ic + gap, y: r.midY - ns * 0.35)
            ctx.setTextDrawingMode(.clip); CTLineDraw(l, ctx)
            let span = tw * 2.35, sh = (span - tw) * (0.12 + 0.55 * smooth((t - at) / 3.4))
            ctx.drawLinearGradient(sheen, start: CGPoint(x: x0 + ic + gap - sh, y: r.midY), end: CGPoint(x: x0 + ic + gap - sh + span, y: r.midY + span * 0.1),
                                   options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            ctx.restoreGState()
        case .units:
            wallText(ctx, "12 units. 151 topics.", labelFont, rgb(0xf5f7fb), r.minX + 24, r.maxY - 36)
            let cw = (r.width - 24) / 4, ch = (r.height - 72) / 3
            for (j, u) in units.enumerated() {
                let tj = t - 0.35 - 0.12 * Double(j), aj = smooth(tj / 0.45)
                if aj <= 0 { continue }
                let x = r.minX + 12 + cw * (Double(j % 4) + 0.5), y = r.maxY - 62 - ch * (Double(j / 4) + 0.5) - 14 * (1 - easeOutQuint(tj / 0.9))
                ctx.saveGState(); ctx.setAlpha(aj)
                drawIcon(ctx, u.0, x, y + 14, 42 * mix(0.75, 1, easeOutQuint(tj / 0.8)), rgb(tint))
                wallText(ctx, u.1, unitFont, rgb(0xdfe5ee), x, y - 30, center: true, maxW: cw - 6)
                ctx.restoreGState()
            }
        }
        ctx.restoreGState()
        ctx.addPath(rounded(r.insetBy(dx: 0.5, dy: 0.5), 25.5)); ctx.setStrokeColor(rgb(0xffffff, 0.09)); ctx.setLineWidth(1); ctx.strokePath()
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }
    ctx.restoreGState()
}
let sayFont = font("FKGroteskTrial-Regular.otf", 40), whoFont = font("FKGroteskTrial-Medium.otf", 30)
func drawBubble(_ ctx: CGContext, _ b: Bubble, _ t: Double) {
    let a = smooth((t - b.t0) / 0.35) * (1 - smooth((t - b.t1 + 0.4) / 0.4)), lh = 54.0, h = Double(b.lines.count) * lh + 52
    func line(_ s: String, _ f: CTFont, _ col: CGColor, _ x: Double, _ y: Double, _ al: Double) {
        let l = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, [kCTFontAttributeName: f, kCTForegroundColorAttributeName: col] as CFDictionary))
        ctx.saveGState(); ctx.setAlpha(a * al); ctx.textPosition = CGPoint(x: x, y: Hd - y); CTLineDraw(l, ctx); ctx.restoreGState()
    }
    line(b.who, whoFont, rgb(0x9aa6ba), b.x + 6, b.y - 22, 1)
    ctx.saveGState(); ctx.setAlpha(a)
    let w = b.lines.map { s in Double(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, s as CFString, [kCTFontAttributeName: sayFont] as CFDictionary)), nil, nil, nil)) }.max()! + 72
    let r = CGRect(x: b.x, y: Hd - b.y - h, width: w, height: h)
    ctx.addPath(rounded(r, 34)); ctx.setFillColor(rgb(0x1b2230)); ctx.fillPath()
    ctx.addPath(rounded(r.insetBy(dx: 0.75, dy: 0.75), 33)); ctx.setStrokeColor(rgb(0xffffff, 0.12)); ctx.setLineWidth(1.5); ctx.strokePath()
    ctx.restoreGState()
    var left = max(0, Int((t - b.t0 - 0.3) * 34))                            // typed
    for (i, s) in b.lines.enumerated() where left > 0 {
        line(String(s.prefix(left)), sayFont, rgb(0xf5f7fb), b.x + 36, b.y + 66 + Double(i) * lh, 1); left -= s.count
    }
    let u = t - b.at
    if u > 0 { line("\u{2713}  " + b.reply, sayFont, rgb(0x8fd8ff), b.x + 36, b.y + h + 62 - 10 * easeOutQuint(u / 0.6) + 10, smooth(u / 0.4)) }
}
// Timefold's sky: the app's own aqua and violet light over a field of stars, drifting slowly.
let skyStars: [(x: Double, y: Double, r: Double, a: Double, p: Double)] = {
    var s: UInt64 = 0x51ab7c3d9e2f4417
    func u() -> Double { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Double(s % 1_000_003) / 1_000_003 }
    return (0..<460).map { _ in let m = pow(u(), 5); return (u() * (Wd + 160) - 80, u() * (Hd + 80) - 40, 0.7 + 1.7 * m, 0.16 + 0.74 * m * (0.6 + 0.4 * u()) + 0.12 * u(), u() * 6.283) }
}()
func drawSky(_ ctx: CGContext, _ t: Double, _ a: Double) {
    if a <= 0.002 { return }
    ctx.saveGState(); ctx.setAlpha(a)
    ctx.setBlendMode(.plusLighter)
    for (x, y, rad, col, k, sp) in [(0.24, 0.80, 0.60, 0x1fbcf5 as UInt32, 0.17, 0.11), (0.80, 0.74, 0.62, 0x7d5cff, 0.22, 0.09), (0.52, 1.02, 0.55, 0x3a7bff, 0.15, 0.13), (0.50, 0.30, 0.50, 0x5a3fd0, 0.10, 0.07)] {
        let c = CGPoint(x: Wd * (x + 0.035 * sin(t * sp * 2 + x * 9)), y: Hd * (y + 0.03 * cos(t * sp * 2 + y * 7)))
        let g = CGGradient(colorsSpace: space, colors: [rgb(col, k), rgb(col, k * 0.42), rgb(col, k * 0.1), rgb(col, 0)] as CFArray, locations: [0, 0.35, 0.7, 1])!
        ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: Wd * rad, options: [])
    }
    for s in skyStars {
        let tw = 0.8 + 0.2 * sin(t * 1.3 + s.p)
        let x = s.x - t * 2.2 * s.r, y = s.y + t * 0.9 * s.r            // the near ones drift faster
        ctx.setFillColor(rgb(s.p < 2 ? 0xcfe9ff : s.p < 3.4 ? 0xe2d8ff : 0xffffff, s.a * tw))
        ctx.fillEllipse(in: CGRect(x: x - s.r, y: y - s.r, width: 2 * s.r, height: 2 * s.r))
    }
    ctx.restoreGState()
}
func render(_ ctx: CGContext, _ tt: Double) {
    if let m = meet, tt < cardLen { drawCard(ctx, m, tt); return }
    let t = tt - cardLen
    drawBackdrop(ctx)
    if let (a, b) = sky, t > a - 0.1, t < b { drawSky(ctx, t - a, smooth((t - a) / 1.4) * (1 - smooth((t - (b - 0.25)) / 0.25))) }
    func drawTitles(back: Bool) {
        for ti in titles where ti.back == back && t >= ti.t0 && t < ti.t1 {
            drawLine(ctx, Line(text: ti.text, font: font("FKGroteskTrial-Medium.otf", ti.size), fill: ti.fill, y: ti.y, delay: 0, x: ti.x), age: t - ti.t0, out: (t - (ti.t1 - 0.5)) / 0.5)
        }
    }
    drawTitles(back: true)
    for (i, s) in shots.enumerated() {
        let next = i + 1 < shots.count ? shots[i + 1] : nil
        // A change of shot dips through the dark stage: the old one fades out before its cut, the new one in after
        // it, never the two at once, so no screen's words show through another's. At least 0.5 s from end to end.
        func dip(_ x: Shot) -> Double { x.fadeIn <= 0 ? 0 : max(x.fadeIn, 0.5) }
        let start = s.t0 - dip(s) / 2, stop = next.map { $0.t0 + dip($0) / 2 } ?? shotsEnd + 0.3
        if t < start || t >= stop { continue }
        let aIn = dip(s) <= 0 ? 1 : smooth((t - s.t0) / (dip(s) / 2))
        let aOut = next.map { n in dip(n) <= 0 ? 1 : 1 - smooth((t - (n.t0 - dip(n) / 2)) / (dip(n) / 2)) } ?? 1
        let a = aIn * aOut
        let fade = t > shotsEnd - 0.4 ? 1 - smooth((t - (shotsEnd - 0.4)) / 0.6) : 1
        if a <= 0 || fade <= 0 { continue }
        draw(ctx, picture(s.moment(min(max(t, s.t0), s.t1))), alpha: a * fade)
    }
    for cap in captions where t >= cap.t0 && t < cap.t1 && !noCaptions {
        drawLine(ctx, Line(text: cap.text, font: capFont, fill: .white, y: cap.top ? 96 : 1108, delay: 0), age: t - cap.t0, out: (t - (cap.t1 - 0.35)) / 0.35)
    }
    for b in bubbles where t >= b.t0 && t < b.t1 { drawBubble(ctx, b, t) }
    drawTitles(back: false)
    if let w = wall, t >= wallAt, t < endAt { drawWall(ctx, w, t - wallAt) }
    if t >= endAt {
        let age = t - endAt
        drawOrb(ctx, orbEnd.frame(0.35 + age), centerY: 455, sphere: 190 * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: smooth(age / 0.6))
        drawLine(ctx, Line(text: appName, font: word, fill: .sheen, y: 700, delay: 0.75), age: age, out: 0)
        drawLine(ctx, Line(text: "by archeus  \u{00B7}  iPhone and Mac", font: sub, fill: .soft, y: 812, delay: 1.35), age: age, out: 0)
    }
    drawVignette(ctx)
    drawGrain(ctx)
    for (d0, len) in dips where t >= d0 - len && t < d0 + len {
        let a = 1 - smooth(abs(t - d0) / len)
        ctx.setFillColor(rgb(0x000000, a)); ctx.fill(full)
    }
    let fin = 1 - smooth((t - (duration - 0.9)) / 0.8)
    if fin < 1 { ctx.setFillColor(rgb(0x000000, 1 - fin)); ctx.fill(full) }
}

// MARK: write raw BGRA frames to stdout: `t0-t1` (s), and optionally every nth frame
let span = args[4].split(separator: "-").map { Double($0)! }
let first = Int((span[0] * Double(FPS)).rounded()), last = Int((span[1] * Double(FPS)).rounded())
let step = args.count > 5 ? Int(args[5])! : 1
let bytesPerRow = Wo * 4
let data = UnsafeMutableRawPointer.allocate(byteCount: bytesPerRow * Ho, alignment: 64)
let ctx = CGContext(data: data, width: Wo, height: Ho, bitsPerComponent: 8, bytesPerRow: bytesPerRow, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
ctx.scaleBy(x: outK, y: outK); ctx.interpolationQuality = .high
let out = FileHandle.standardOutput
for f in stride(from: first, to: last, by: step) {
    autoreleasepool {
        render(ctx, Double(f) / Double(FPS))
        out.write(Data(bytesNoCopy: data, count: bytesPerRow * Ho, deallocator: .none))
    }
    if f % 60 == 0 { FileHandle.standardError.write("frame \(f)/\(last)\n".data(using: .utf8)!) }
}
