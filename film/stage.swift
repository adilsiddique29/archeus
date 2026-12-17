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

let args = CommandLine.arguments
let film = args[1], assets = args[2], fontsDir = args[3]
let W = 1920, H = 1200, FPS = 30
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
        names = (try? FileManager.default.contentsOfDirectory(atPath: dir).filter { $0.hasSuffix("." + ext) }.sorted()) ?? []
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

// MARK: type
enum Fill { case white, soft, sheen }
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double; var x: Double? = nil }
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

struct Cam { var at: V3; var k, yaw, pitch, roll, ox, oy, dof: Double }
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

// MARK: the Duo (drone.swift's)
// Device space is the open phone's art (3093x2247 px): the hinge is x = 1546; the cover half folds about it. The inner
// screen starts at (120, 120), 1 px per Simulator px; the cover art (1574x2194) sits with its hinge edge (x = 36) on that
// line, 26 px lower, its screen at (88, 80).
func screenInto(_ art: CIImage, _ shot: CIImage, _ mask: CIImage, left: Double, top: Double) -> CIImage {
    let y = art.extent.height - top - shot.extent.height
    let m = mask.transformed(by: CGAffineTransform(scaleX: shot.extent.width / mask.extent.width, y: shot.extent.height / mask.extent.height))
        .applyingFilter("CIMorphologyMinimum", parameters: ["inputRadius": 1.5])
        .transformed(by: CGAffineTransform(translationX: left, y: y))
    return shot.transformed(by: CGAffineTransform(translationX: left, y: y))
        .applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: art, kCIInputMaskImageKey: m]).cropped(to: art.extent)
}
let mockOuter = ciImage(assets + "/bezel/mock-outer.png"), mockInner = ciImage(assets + "/bezel/mock-inner.png")
let coverMask = ciImage(assets + "/bezel/mask0.png")
let innerMaskR = ciImage(assets + "/bezel/mask1.png").oriented(.right)
let innerMask = innerMaskR.transformed(by: CGAffineTransform(translationX: -innerMaskR.extent.minX, y: -innerMaskR.extent.minY))
let hinge = 1546.0, innerH = mockInner.extent.height, innerW = mockInner.extent.width
let coverH = mockOuter.extent.height, coverW = mockOuter.extent.width
let coverHingeX = 36.0, coverDrop = 26.0, freeEdge = 1488.0
var innerFaces: [String: CIImage] = [:], coverFaces: [String: CIImage] = [:]
func innerFace(_ name: String) -> CIImage {
    if let f = innerFaces[name] { return f }
    if innerFaces.count > 3 { innerFaces.removeAll() }
    let f = bake(screenInto(mockInner, ciImage(assets + "/phone/" + name + ".png"), innerMask, left: 120, top: 120))
    innerFaces[name] = f; return f
}
func coverFace(_ name: String) -> CIImage {
    if let f = coverFaces[name] { return f }
    if coverFaces.count > 3 { coverFaces.removeAll() }
    let f = bake(screenInto(mockOuter, ciImage(assets + "/phone/" + name + ".png"), coverMask, left: 88, top: 80))
    coverFaces[name] = f; return f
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

// Where the Duo is: its centre (device (1546, 1123)) at `pos`, `scale` world px per device px, turned by yaw and roll.
// The inner screen's content: a still, or a crossfade between two. `theta` 0 = folded (the cover faces the camera).
struct Duo { var pos: V3; var scale = 0.9; var yaw = 0.0; var roll = 0.0; var theta = 180.0
             var inner = ""; var innerB = ""; var innerMix = 0.0; var cover = ""; var coverB = ""; var coverMix = 0.0 }
func duoWorld(_ d: Duo) -> (V3) -> V3 {
    { p in rotY(rotZ(V3(x: p.x - hinge, y: p.y - 1123, z: p.z) * d.scale, d.roll), d.yaw) + d.pos }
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
func duoLayer(_ d: Duo, _ c: Cam) -> CIImage {
    let w = duoWorld(d)
    let innerImg: CIImage? = d.inner.isEmpty ? nil : mixed(innerFace(d.inner), d.innerB.isEmpty ? nil : innerFace(d.innerB), d.innerMix)
    let coverImg = mixed(coverFace(d.cover), d.coverB.isEmpty ? nil : coverFace(d.coverB), d.coverMix)
    let theta = d.theta
    if theta >= 179.95, let inner = innerImg { return layer(inner, { w(V3(x: $0, y: $1, z: 0)) }, c) }
    let th = theta * .pi / 180
    let nrm = rotY(rotZ(V3(x: -sin(th), y: 0, z: cos(th)), d.roll), d.yaw)
    let facing = view(V3(x: 0, y: 0, z: 0) + nrm, c).z - view(V3(x: 0, y: 0, z: 0), c).z
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    var out = CIImage.empty()
    let coverMap = { (x: Double, y: Double) in w(fold(x - coverHingeX, y + coverDrop, theta)) }
    if theta <= 0.3 || innerImg == nil {
        return layer(coverImg, coverMap, c, light: light)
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
func duoInnerPt(_ d: Duo, _ x: Double, _ y: Double) -> V3 { duoWorld(d)(V3(x: 120 + x, y: 120 + y, z: 0)) }
func duoCoverPt(_ d: Duo, _ x: Double, _ y: Double) -> V3 { duoWorld(d)(fold(88 + x - coverHingeX, 80 + y + coverDrop, d.theta)) }

// MARK: the MacBook
// Mac px: the screen is the recording, 3840x2400 (the app's 1280x800 page at 3x). The lid is the screen with its bezel,
// 4140x2760, hinged along its bottom edge; the base, 4140x2900, runs from the hinge toward the camera. `lid` is the angle
// between them in degrees (0 = shut). Where: the hinge's middle at `pos`, `scale` world px per Mac px, turned by yaw.
let lidW = 4140.0, lidH = 2760.0, scrX = 150.0, scrY = 170.0, scrW = 3840.0, scrH = 2400.0, baseD = 2900.0, baseT = 64.0
func cgImage(_ w: Int, _ h: Int, _ draw: (CGContext) -> Void) -> CIImage {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: CGFloat(h)); c.scaleBy(x: 1, y: -1)        // top-left origin
    draw(c)
    return CIImage(cgImage: c.makeImage()!)
}
func rounded(_ r: CGRect, _ rad: Double) -> CGPath { CGPath(roundedRect: r, cornerWidth: rad, cornerHeight: rad, transform: nil) }
let bezelArt: CIImage = cgImage(Int(lidW), Int(lidH)) { c in
    let outer = CGRect(x: 0, y: 0, width: lidW, height: lidH)
    c.addPath(rounded(outer, 120)); c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [rgb(0x8e949d), rgb(0x5d6168), rgb(0x7d828a)] as CFArray, locations: [0, 0.5, 1])!,
                         start: .zero, end: CGPoint(x: 0, y: lidH), options: [])
    c.addPath(rounded(outer.insetBy(dx: 12, dy: 12), 110)); c.setFillColor(rgb(0x060709)); c.fillPath()
    c.setBlendMode(.clear)
    c.addPath(rounded(CGRect(x: scrX, y: scrY, width: scrW, height: scrH), 28)); c.fillPath()
    c.setBlendMode(.normal)
    c.setFillColor(rgb(0x15171b)); c.fillEllipse(in: CGRect(x: lidW / 2 - 15, y: 70, width: 30, height: 30))
    c.setFillColor(rgb(0x2c3a4a, 0.9)); c.fillEllipse(in: CGRect(x: lidW / 2 - 6, y: 79, width: 12, height: 12))
}
let lidBackArt: CIImage = cgImage(Int(lidW / 4), Int(lidH / 4)) { c in
    c.addPath(rounded(CGRect(x: 0, y: 0, width: lidW / 4, height: lidH / 4), 30)); c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [rgb(0x565b63), rgb(0x3b3f46), rgb(0x2f3238)] as CFArray, locations: [0, 0.6, 1])!,
                         start: .zero, end: CGPoint(x: lidW / 4, y: lidH / 4), options: [])
}
let baseArt: CIImage = cgImage(Int(lidW / 2), Int(baseD / 2)) { c in
    c.scaleBy(x: 0.5, y: 0.5)
    let all = CGRect(x: 0, y: 0, width: lidW, height: baseD)
    c.addPath(rounded(all, 110)); c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [rgb(0x2a2d33), rgb(0x3a3e45), rgb(0x44484f)] as CFArray, locations: [0, 0.55, 1])!,
                         start: .zero, end: CGPoint(x: 0, y: baseD), options: [])
    // the keyboard: a well, then six rows of keys
    let kx = 370.0, ky = 250.0, kw = lidW - 2 * kx
    c.addPath(rounded(CGRect(x: kx - 26, y: ky - 26, width: kw + 52, height: 1352), 34)); c.setFillColor(rgb(0x1a1c20)); c.fillPath()
    let u = kw / 14.5, gap = 26.0
    let rows: [(Double, [Double])] = [
        (118, Array(repeating: 14.5 / 14, count: 14)),
        (205, Array(repeating: 1, count: 13) + [1.5]),
        (205, [1.5] + Array(repeating: 1, count: 12) + [1]),
        (205, [1.75] + Array(repeating: 1, count: 11) + [1.75]),
        (205, [2.25] + Array(repeating: 1, count: 10) + [2.25]),
        (205, [1, 1, 1, 1.25, 5, 1.25, 1, 3]),
    ]
    var y = ky
    for (h, keys) in rows {
        var x = kx
        for k in keys {
            let r = CGRect(x: x + gap / 2, y: y + gap / 2, width: k * u - gap, height: h - gap)
            c.addPath(rounded(r, 22)); c.setFillColor(rgb(0x0b0c0e)); c.fillPath()
            c.addPath(rounded(r.insetBy(dx: 2, dy: 2), 20)); c.setStrokeColor(rgb(0x2a2d32, 0.7)); c.setLineWidth(3); c.strokePath()
            x += k * u
        }
        y += h
    }
    // the trackpad
    let tp = CGRect(x: lidW / 2 - 850, y: 1720, width: 1700, height: 980)
    c.addPath(rounded(tp, 48)); c.setFillColor(rgb(0x3c4047)); c.fillPath()
    c.addPath(rounded(tp, 48)); c.setStrokeColor(rgb(0x51555d)); c.setLineWidth(6); c.strokePath()
}
let edgeFront: CIImage = cgImage(512, 16) { c in
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [rgb(0x8a8f97), rgb(0x41444a)] as CFArray, locations: [0, 1])!,
                         start: .zero, end: CGPoint(x: 0, y: 16), options: [])
}
struct Mac { var pos: V3; var scale = 1.0; var yaw = 0.0; var lid = 108.0; var screen = ""; var at = 0.0; var screenB = ""; var atB = 0.0; var mix = 0.0 }
func macWorld(_ m: Mac) -> (V3) -> V3 { { p in rotY(p * m.scale, m.yaw) + m.pos } }
// A lid point, `x` across from its left edge and `v` down from its top edge.
func lidPt(_ m: Mac, _ x: Double, _ v: Double) -> V3 {
    let a = m.lid * .pi / 180, d = lidH - v
    return macWorld(m)(V3(x: x - lidW / 2, y: -d * sin(a), z: d * cos(a)))
}
func macScreenPt(_ m: Mac, _ x: Double, _ y: Double) -> V3 { lidPt(m, scrX + x, scrY + y) }
func macLayer(_ m: Mac, _ c: Cam) -> CIImage {
    let w = macWorld(m)
    var out = CIImage.empty()
    // the base: its top, then its front edge
    let baseMap = { (x: Double, y: Double) in w(V3(x: x * 2 - lidW / 2, y: 0, z: y * 2)) }
    out = layer(baseArt, baseMap, c, light: 0.92).composited(over: out)
    let fe = [V3(x: -lidW / 2 + 60, y: 0, z: baseD), V3(x: lidW / 2 - 60, y: 0, z: baseD), V3(x: lidW / 2 - 60, y: baseT, z: baseD - 8), V3(x: -lidW / 2 + 60, y: baseT, z: baseD - 8)]
    let feq = fe.map { project(w($0), c) }
    if area(feq) > 0 { out = place(edgeFront, feq).composited(over: out) }
    // the lid: its screen and bezel when they face the camera, else its back
    let a = m.lid * .pi / 180
    let nrm = rotY(V3(x: 0, y: cos(a), z: sin(a)), m.yaw)
    let facing = view(nrm, c).z - view(V3(x: 0, y: 0, z: 0), c).z
    if facing > 0 {
        let light = 0.55 + 0.45 * pow(min(1, facing), 0.7)
        if !m.screen.isEmpty {
            var scr = CIImage(cgImage: macClip(m.screen).frame(m.at))
            if !m.screenB.isEmpty && m.mix > 0.001 {
                let b = CIImage(cgImage: macClip(m.screenB).frame(m.atB))
                scr = m.mix >= 0.999 ? b : shade(b, 1, alpha: m.mix).composited(over: scr).cropped(to: scr.extent)
            }
            let sw = Double(scr.extent.width), sh = Double(scr.extent.height)
            out = layer(scr, { lidPt(m, scrX + $0 * scrW / sw, scrY + $1 * scrH / sh) }, c, light: light).composited(over: out)
        }
        out = layer(bezelArt, { lidPt(m, $0, $1) }, c, light: light).composited(over: out)
    } else {
        out = layer(lidBackArt, { lidPt(m, $0 * 4, $1 * 4) }, c, light: 0.9).composited(over: out)
    }
    return out.cropped(to: frameRect)
}

// MARK: focus, blur and light
// The focused layer is sharp in a band through the point the camera looks at and softens away from it along the
// direction the surface falls away from the lens. Other layers blur by how far they sit from the focal plane.
func focusBlur(_ img: CIImage, _ c: Cam, along u: V3, _ v: V3) -> CIImage {
    if c.dof < 0.01 { return img }
    // the depth gradient across the frame: depth at the focus point and a little way along the surface
    let p0 = project(c.at, c), d0 = depth(c.at, c)
    var gx = 0.0, gy = 0.0
    for e in [u, v] {
        let p = c.at + e * 60, pp = project(p, c), dd = depth(p, c) - d0
        let sx = Double(pp.x - p0.x), sy = Double(pp.y - p0.y), n2 = sx * sx + sy * sy
        if n2 > 1e-6 { gx += dd * sx / n2; gy += dd * sy / n2 }
    }
    let g = hypot(gx, gy)               // depth change per frame px
    let tilt = g * F / (F / c.k) * 4     // how steeply the surface falls away
    let radius = c.dof * 9 * SS * min(1, tilt / 0.35)
    if radius < 0.6 { return img }
    let dx = gx / g, dy = -gy / g
    let f = CGPoint(x: p0.x, y: CGFloat(Hs) - p0.y), band = 320 * SS, rampLen = 760 * SS
    func ramp(_ s: Double) -> CIImage {
        CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: f.x + CGFloat(s * dx * band), y: f.y + CGFloat(s * dy * band)),
            "inputPoint1": CIVector(x: f.x + CGFloat(s * dx * (band + rampLen)), y: f.y + CGFloat(s * dy * (band + rampLen))),
            "inputColor0": CIColor(red: 0, green: 0, blue: 0), "inputColor1": CIColor(red: 1, green: 1, blue: 1)])!.outputImage!
    }
    let mask = ramp(1).applyingFilter("CIMaximumCompositing", parameters: [kCIInputBackgroundImageKey: ramp(-1)]).cropped(to: frameRect)
    return img.clampedToExtent().applyingFilter("CIMaskedVariableBlur", parameters: ["inputMask": mask, "inputRadius": radius]).cropped(to: img.extent)
}
// The image over a clear frame, so clamping its edges for a blur smears nothing but clear.
func padded(_ img: CIImage) -> CIImage { img.composited(over: CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 0)).cropped(to: frameRect)) }
func softBlur(_ img: CIImage, _ r: Double) -> CIImage {
    r < 0.5 ? img : padded(img).clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: r]).cropped(to: frameRect)
}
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
func zoomBlur(_ img: CIImage, _ amount: Double) -> CIImage {
    amount < 0.5 ? img : padded(img).clampedToExtent().applyingFilter("CIZoomBlur", parameters: [kCIInputCenterKey: CIVector(x: Ws / 2, y: Hs / 2), kCIInputAmountKey: amount]).cropped(to: frameRect)
}

// MARK: a moment of the film
// What is on the stage at one instant. `focus` names the layer the camera focuses on ("mac" or "duo"); the other blurs
// by its distance from the focal plane. `zoom`: zoom blur, film px. `light`: a sweep of light 0...1 across, if set.
struct Moment { var cam: Cam; var mac: Mac? = nil; var duo: Duo? = nil; var focus = "mac"; var zoom = 0.0; var light = -1.0; var lightK = 0.22 }
func picture(_ m: Moment) -> CIImage {
    let c = m.cam
    var layers: [(Double, CIImage)] = []
    if let mac = m.mac {
        var img = macLayer(mac, c)
        let ctr = macScreenPt(mac, scrW / 2, scrH / 2)
        if m.focus == "mac" {
            let u = macScreenPt(mac, scrW / 2 + 1, scrH / 2) - ctr, v = macScreenPt(mac, scrW / 2, scrH / 2 + 1) - ctr
            img = focusBlur(img, c, along: u * (1 / max(1e-9, hypot(hypot(u.x, u.y), u.z))), v * (1 / max(1e-9, hypot(hypot(v.x, v.y), v.z))))
        } else {
            img = softBlur(img, c.dof * 26 * SS * min(1, abs(depth(ctr, c) - depth(c.at, c)) / (F / c.k) * 2.2))
        }
        layers.append((depth(ctr, c), img))
    }
    if let duo = m.duo {
        var img = duoLayer(duo, c)
        let ctr = duoWorld(duo)(V3(x: hinge, y: 1123, z: 0))
        if m.focus == "duo" {
            let w = duoWorld(duo)
            let o = w(V3(x: 0, y: 0, z: 0)), u = w(V3(x: 1, y: 0, z: 0)) - o, v = w(V3(x: 0, y: 1, z: 0)) - o
            let nu = hypot(hypot(u.x, u.y), u.z), nv = hypot(hypot(v.x, v.y), v.z)
            img = focusBlur(img, c, along: u * (1 / nu), v * (1 / nv))
        } else {
            img = softBlur(img, c.dof * 26 * SS * min(1, abs(depth(ctr, c) - depth(c.at, c)) / (F / c.k) * 2.2))
        }
        layers.append((depth(ctr, c), img))
    }
    var out = CIImage.empty()
    for (_, img) in layers.sorted(by: { $0.0 > $1.0 }) { out = img.composited(over: out) }
    if m.light >= 0 { out = sweep(out, m.light, strength: m.lightK) }
    return zoomBlur(out.cropped(to: frameRect), m.zoom)
}

// MARK: keyframes
// A camera move: keys at times, eased between with `ease` (0 = even, 1 = smoothest), as a Catmull-Rom path in each value.
struct Key { let t: Double; let c: Cam }
func K(_ t: Double, _ at: V3, _ k: Double, _ yaw: Double = 0, _ pitch: Double = 0, roll: Double = 0, ox: Double = 0, oy: Double = 0, dof: Double = 0) -> Key {
    Key(t: t, c: Cam(at: at, k: k, yaw: yaw, pitch: pitch, roll: roll, ox: ox, oy: oy, dof: dof))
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
               ox: lerp { $0.ox }, oy: lerp { $0.oy }, dof: lerp { $0.dof })
}
// How fast the camera is pulling in or out at t, in film px a frame at the frame's edge: the zoom blur's amount.
func zoomSpeed(_ keys: [Key], _ t: Double, ease: Double = 0.35) -> Double {
    let a = camAt(keys, t - 0.5 / Double(FPS), ease: ease).k, b = camAt(keys, t + 0.5 / Double(FPS), ease: ease).k
    return abs(log(b / a)) * Wd / 2
}

// MARK: the films
struct Caption { let t0, t1: Double; let text: String; var top = false }
struct Title { let t0, t1: Double; let text: String; let fill: Fill; let y: Double; let size: Double }
struct Shot { let t0, t1: Double; let fadeIn: Double; let moment: (Double) -> Moment }
var shots: [Shot] = []
var captions: [Caption] = []
var titles: [Title] = []
var endAt = 0.0, duration = 0.0, appName = ""
// dips: moments where the frame goes briefly to black (t, half-length)
var dips: [(Double, Double)] = []

// Where things stand: the Mac at the origin, its hinge along x; the Duo upright to its right, a little nearer the lens.
let mac0 = Mac(pos: V3(x: 0, y: 0, z: 0), scale: 1.0, yaw: 0, lid: 106)
let duoHome = V3(x: 3350, y: -1180, z: 700)
// A point of the Mac's screen in its page's px (the app's 1280x800 page; the recording is 3x), and the camera distance
// that shows `w` page px across the frame.
func MP(_ x: Double, _ y: Double) -> V3 { macScreenPt(mac0, 3 * x, 3 * y) }
func kPage(_ w: Double) -> Double { Wd / (3 * w) }
// The same for the Duo's screens, in Simulator px: `w` Simulator px across.
func kSim(_ w: Double, _ d: Duo) -> Double { Wd / (w * d.scale) }
// The wide view of both, and its key.
let wideAt = V3(x: 1250, y: -1150, z: 700)
func wide(_ t: Double, k: Double = 0.235, yaw: Double = -9, pitch: Double = -11, dof: Double = 0.2) -> Key { K(t, wideAt, k, yaw, pitch, dof: dof) }
// The Mac's screen showing a recorded scene from `from` (scene seconds) at film time t0.
func shows(_ scene: String, _ t: Double, _ t0: Double, _ from: Double) -> Mac { var m = mac0; m.screen = scene; m.at = from + (t - t0); return m }
func glide(_ t0: Double, _ t1: Double, fadeIn: Double = 0.3, _ keys: [Key], ease: Double = 0.35, _ make: @escaping (Double, Cam) -> Moment) -> Shot {
    Shot(t0: t0, t1: t1, fadeIn: fadeIn) { t in make(t, camAt(keys, t, ease: ease)) }
}

if film == "dt" {
    appName = "Deck Tutor"
    var d0 = Duo(pos: duoHome, scale: 0.9, yaw: -18, theta: 0, inner: "dt-reader-ink", cover: "dt-cover-sync")
    // 1. Search every slide: the search box, then what it finds, with its preview
    shots.append(glide(0, 5.0, fadeIn: 0, [K(0, MP(640, 260), kPage(1220), 3, 4, dof: 0.6), K(2.4, MP(640, 300), kPage(1060), 3, 4, dof: 0.7), K(5.0, MP(640, 455), kPage(860), 2, 2, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("home", t, 0, -0.8)) })
    // 2. It teaches the slide aloud: the bullets lit as they are said, the words beneath
    shots.append(glide(5.0, 11.4, [K(5.0, MP(640, 360), kPage(1060), -9, 5, dof: 0.8), K(11.4, MP(640, 400), kPage(1120), -3, 2, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("teach", t, 5.0, 1.0)) })
    // 3. Recall: the card, its answer, the grade and when it comes back
    shots.append(glide(11.4, 16.0, [K(11.4, MP(640, 250), kPage(740), 11, -6, dof: 0.9), K(16.0, MP(640, 290), kPage(800), 4, -3, dof: 0.9)]) { t, c in
        Moment(cam: c, mac: shows("recall", t, 11.4, 0.8)) })
    // 4. Ink on the figure: the figure with its pen and colours, then in on the yellow circle as it is drawn
    let k4 = [K(16.0, MP(640, 430), kPage(1220), 8, -5, dof: 0.8), K(17.3, MP(640, 425), kPage(1190), 7, -5, dof: 0.8),
              K(19.3, MP(640, 272), kPage(780), 3, -2, dof: 0.9), K(20.6, MP(640, 270), kPage(760), 2, -2, dof: 0.9)]
    shots.append(glide(16.0, 20.6, k4) { t, c in Moment(cam: c, mac: shows("zoom", t, 16.0, 1.2)) })
    // 5. Up and away from the ink to the whole Mac in the dark, a sweep of light across it; the Duo comes in beside it
    let k5 = [K(20.6, MP(640, 270), kPage(760), 2, -2, dof: 0.9), K(23.4, V3(x: 700, y: -1350, z: 300), 0.34, -6, -7, dof: 0.25),
              wide(25.6)]
    shots.append(Shot(t0: 20.6, t1: 25.6, fadeIn: 0) { t in
        let c = camAt(k5, t, ease: 0.9)
        var d = d0; let arrive = easeOutQuint((t - 23.2) / 2.4)
        d.pos = d.pos + V3(x: 1400 * (1 - arrive), y: 0, z: -600 * (1 - arrive)); d.yaw = d.yaw - 50 * (1 - arrive)
        return Moment(cam: c, mac: shows("zoom", t, 20.6, 5.8), duo: t > 23.0 ? d : nil, focus: "mac",
                      zoom: zoomSpeed(k5, t, ease: 0.9) * 0.4, light: (t - 22.6) / 2.8) })
    // 6. On the folded Duo: Sync now, the sync, and what came over
    let k6 = [K(25.6, duoCoverPt(d0, 700, 720), kSim(1500, d0), 9, 4, dof: 0.7), K(30.6, duoCoverPt(d0, 700, 800), kSim(1440, d0), 15, 2, dof: 0.7)]
    shots.append(glide(25.6, 30.6, fadeIn: 0, k6) { t, c in
        var d = d0
        d.cover = t < 27.6 ? "dt-cover-sync" : (t < 28.5 ? "dt-cover-syncing" : "dt-cover-synced")
        return Moment(cam: c, mac: shows("zoom", t, 0, 5.8), duo: d, focus: "duo") })
    // 7. On the Mac, the same sync from its side
    shots.append(glide(30.6, 32.4, fadeIn: 0, [K(30.6, MP(735, 300), kPage(640), -8, 4, dof: 0.8), K(32.4, MP(735, 330), kPage(660), -3, 2, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("dt-synced", t, 30.6, 0)) })
    // 8. The Duo opens on the same slide, the same ink; in on the figure
    let k8 = [K(32.4, duoInnerPt(d0, 1426, 1003), kSim(3600, d0), 6, 5, dof: 0.4), K(34.6, duoInnerPt(d0, 1500, 980), kSim(3300, d0), 10, 4, dof: 0.5),
              K(37.4, duoInnerPt(d0, 2075, 880), kSim(1480, d0), 15, 2, dof: 0.8)]
    shots.append(glide(32.4, 37.4, fadeIn: 0, k8) { t, c in
        var d = d0; d.theta = 180 * smoother((t - 32.7) / 1.6)
        return Moment(cam: c, mac: shows("zoom", t, 0, 5.8), duo: d, focus: "duo") })
    // 9. Today on the Duo: where to pick up, what was studied, and the Mac it synced with
    let k9 = [K(37.4, duoInnerPt(d0, 700, 1130), kSim(1780, d0), 9, 4, dof: 0.7), K(42.6, duoInnerPt(d0, 1426, 1110), kSim(3550, d0), 15, 2, dof: 0.5)]
    shots.append(glide(37.4, 42.6, k9) { t, c in
        var d = d0; d.theta = 180; d.inner = "dt-today"
        return Moment(cam: c, mac: shows("zoom", t, 0, 5.8), duo: d, focus: "duo") })
    // 10. Both again; the Duo folds to its cover, the lid comes down
    let k10 = [wide(42.6, k: 0.25, yaw: -11, pitch: -9), K(48.6, V3(x: 1500, y: -820, z: 1100), 0.205, -6, -16, dof: 0.2)]
    shots.append(glide(42.6, 48.6, fadeIn: 0.5, k10) { t, c in
        var d = d0; d.inner = "dt-today"; d.cover = "dt-cover-today"; d.theta = 180 * (1 - smoother((t - 44.2) / 1.3))
        var m = shows("zoom", t, 0, 5.8); m.lid = mix(106, 1.5, smoother((t - 45.4) / 1.9))
        return Moment(cam: c, mac: m, duo: d, focus: "duo", light: (t - 42.8) / 3.0, lightK: 0.12) })
    captions = [
        Caption(t0: 0.7, t1: 4.6, text: "Search every slide in your deck."),
        Caption(t0: 5.6, t1: 10.8, text: "It teaches each one, out loud.", top: true),
        Caption(t0: 11.9, t1: 15.6, text: "Recall brings it back when it's due."),
        Caption(t0: 16.5, t1: 20.2, text: "Mark up any figure in ink."),
        Caption(t0: 22.8, t1: 25.2, text: "Then take it with you."),
        Caption(t0: 26.2, t1: 30.4, text: "Your iPhone syncs with your Mac over Wi-Fi."),
        Caption(t0: 34.4, t1: 37.2, text: "The ink you drew is right there."),
        Caption(t0: 38.2, t1: 42.2, text: "Pick up exactly where you left off.", top: true),
    ]
    endAt = 48.8; duration = endAt + 5.2
}

if film == "omfs" {
    appName = "OMFS"
    var d0 = Duo(pos: duoHome, scale: 0.9, yaw: -18, theta: 180, inner: "om-open-sync", cover: "om-cover-today")
    // 1. Search every slide of every unit
    shots.append(glide(0, 5.0, fadeIn: 0, [K(0, MP(640, 260), kPage(1220), 3, 4, dof: 0.6), K(2.4, MP(640, 300), kPage(1060), 3, 4, dof: 0.7), K(5.0, MP(640, 480), kPage(880), 2, 2, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("home", t, 0, -0.6)) })
    // 2. It teaches the slide aloud, its figure beside it
    shots.append(glide(5.0, 11.0, [K(5.0, MP(640, 380), kPage(1180), -8, 4, dof: 0.7), K(11.0, MP(640, 410), kPage(1240), -3, 2, dof: 0.7)]) { t, c in
        Moment(cam: c, mac: shows("teach", t, 5.0, 1.6)) })
    // 3. Record a lecture: the sheet, its title typed
    shots.append(glide(11.0, 13.8, [K(11.0, MP(640, 300), kPage(780), 8, -4, dof: 0.8), K(13.8, MP(640, 315), kPage(820), 4, -3, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("record", t, 11.0, 1.1)) })
    // 4. Recording: the words typed as they are said, the slide changing beside them
    shots.append(glide(13.8, 20.4, [K(13.8, MP(660, 380), kPage(1180), -8, 5, dof: 0.7), K(16.4, MP(700, 370), kPage(1120), -7, 4, dof: 0.7), K(20.4, MP(900, 320), kPage(820), -3, 2, dof: 0.9)]) { t, c in
        Moment(cam: c, mac: shows("record", t, 13.8, 4.2)) })
    // 5. The lecture made into slides, then added to the lecture deck
    shots.append(glide(20.4, 25.6, [K(20.4, MP(640, 380), kPage(1220), 8, -4, dof: 0.7), K(25.6, MP(640, 400), kPage(1180), 3, -2, dof: 0.7)]) { t, c in
        Moment(cam: c, mac: shows("review", t, 20.4, 1.4)) })
    // 6. Up and away to the whole Mac; the open Duo comes in beside it
    let k6 = [K(25.6, MP(640, 400), kPage(1180), 3, -2, dof: 0.7), K(28.2, V3(x: 700, y: -1350, z: 300), 0.34, -6, -7, dof: 0.25), wide(30.4)]
    shots.append(Shot(t0: 25.6, t1: 30.4, fadeIn: 0) { t in
        let c = camAt(k6, t, ease: 0.9)
        var d = d0; let arrive = easeOutQuint((t - 27.8) / 2.4)
        d.pos = d.pos + V3(x: 1400 * (1 - arrive), y: 0, z: -600 * (1 - arrive)); d.yaw = d.yaw - 50 * (1 - arrive)
        return Moment(cam: c, mac: shows("review", t, 25.6, 6.6), duo: t > 27.6 ? d : nil, focus: "mac",
                      zoom: zoomSpeed(k6, t, ease: 0.9) * 0.4, light: (t - 27.2) / 2.8) })
    // 7. Sync on the Duo: the Mac it pairs with, what came over, and the recording copied
    let k7 = [K(30.4, duoInnerPt(d0, 1426, 800), kSim(2300, d0), 9, 4, dof: 0.6), K(33.6, duoInnerPt(d0, 1426, 820), kSim(2200, d0), 11, 3, dof: 0.6),
              K(35.4, duoInnerPt(d0, 1426, 1250), kSim(2300, d0), 13, 2, dof: 0.6), K(38.0, duoInnerPt(d0, 1426, 1300), kSim(2350, d0), 15, 1, dof: 0.6)]
    shots.append(glide(30.4, 38.0, fadeIn: 0, k7) { t, c in
        var d = d0
        d.inner = t < 32.2 ? "om-open-sync" : (t < 34.6 ? "om-open-synced" : "om-open-copied")
        return Moment(cam: c, mac: shows("review", t, 0, 6.6), duo: d, focus: "duo") })
    // 8. On the Mac, the same sync from its side
    shots.append(glide(38.0, 39.8, fadeIn: 0, [K(38.0, MP(735, 300), kPage(640), -8, 4, dof: 0.8), K(39.8, MP(735, 330), kPage(660), -3, 2, dof: 0.8)]) { t, c in
        Moment(cam: c, mac: shows("om-synced", t, 38.0, 0)) })
    // 9. The lecture on the Duo: in the list, opened, playing with its transcript
    let k9 = [K(39.8, duoInnerPt(d0, 1300, 700), kSim(2700, d0), 9, 4, dof: 0.6), K(41.6, duoInnerPt(d0, 1200, 820), kSim(2500, d0), 11, 3, dof: 0.6),
              K(46.8, duoInnerPt(d0, 900, 1150), kSim(1850, d0), 15, 2, dof: 0.7)]
    shots.append(glide(39.8, 46.8, k9) { t, c in
        var d = d0
        if t < 41.4 { d.inner = "om-lectures" } else if t < 43.4 { d.inner = "om-lecture" } else { d.inner = "om-lecture"; d.innerB = "om-lecture-play"; d.innerMix = smooth((t - 43.4) / 0.5) }
        if t < 41.8 && t >= 41.4 { d.inner = "om-lectures"; d.innerB = "om-lecture"; d.innerMix = smooth((t - 41.4) / 0.4) }
        return Moment(cam: c, mac: shows("review", t, 0, 6.6), duo: d, focus: "duo") })
    // 10. Both again; the Duo folds to its cover, the lid comes down
    let k10 = [wide(46.8, k: 0.25, yaw: -11, pitch: -9), K(52.8, V3(x: 1500, y: -820, z: 1100), 0.205, -6, -16, dof: 0.2)]
    shots.append(glide(46.8, 52.8, fadeIn: 0.5, k10) { t, c in
        var d = d0; d.inner = "om-lecture-play"; d.theta = 180 * (1 - smoother((t - 48.4) / 1.3))
        var m = shows("review", t, 0, 6.6); m.lid = mix(106, 1.5, smoother((t - 49.6) / 1.9))
        return Moment(cam: c, mac: m, duo: d, focus: "duo", light: (t - 47.0) / 3.0, lightK: 0.12) })
    captions = [
        Caption(t0: 0.7, t1: 4.6, text: "Search every slide of every unit."),
        Caption(t0: 5.6, t1: 10.6, text: "It teaches each one, out loud.", top: true),
        Caption(t0: 11.2, t1: 13.6, text: "Record a lecture on your Mac."),
        Caption(t0: 14.6, t1: 19.8, text: "Every word is typed as it's said."),
        Caption(t0: 21.0, t1: 25.0, text: "Then it turns the lecture into slides."),
        Caption(t0: 31.0, t1: 34.2, text: "Sync your iPhone over Wi-Fi."),
        Caption(t0: 34.8, t1: 37.8, text: "Every recording comes over, transcript and all."),
        Caption(t0: 41.0, t1: 46.4, text: "Play it back on your iPhone."),
    ]
    endAt = 53.0; duration = endAt + 5.2
}

// MARK: render
let noCaptions = ProcessInfo.processInfo.environment["STAGE_NO_CAPTIONS"] != nil
let capFont = font("FKGroteskTrial-Medium.otf", 54)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let scrim = CGGradient(colorsSpace: space, colors: [rgb(0x020304, 0.94), rgb(0x020304, 0.78), rgb(0x020304, 0)] as CFArray, locations: [0, 0.42, 1])!
func draw(_ ctx: CGContext, _ img: CIImage, alpha: Double) {
    let small = img.cropped(to: frameRect).applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: 1 / SS, kCIInputAspectRatioKey: 1])
    let cg = ci.createCGImage(small, from: full)!
    ctx.saveGState(); ctx.setAlpha(alpha); ctx.draw(cg, in: full); ctx.restoreGState()
}
func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    for (i, s) in shots.enumerated() {
        let next = i + 1 < shots.count ? shots[i + 1] : nil
        let start = s.t0 - s.fadeIn / 2, stop = next.map { $0.t0 + $0.fadeIn / 2 } ?? endAt + 0.3
        if t < start || t >= stop { continue }
        let a = s.fadeIn <= 0 ? 1 : smooth((t - start) / s.fadeIn)
        let fade = t > endAt - 0.4 ? 1 - smooth((t - (endAt - 0.4)) / 0.6) : 1
        if a <= 0 || fade <= 0 { continue }
        draw(ctx, picture(s.moment(min(max(t, s.t0), s.t1))), alpha: a * fade)
    }
    for cap in captions where t >= cap.t0 - 0.3 && t < cap.t1 + 0.3 && !noCaptions {
        let a = smooth((t - (cap.t0 - 0.3)) / 0.4) * (1 - smooth((t - (cap.t1 - 0.1)) / 0.4))
        ctx.saveGState(); ctx.setAlpha(a)
        ctx.drawLinearGradient(scrim, start: CGPoint(x: 0, y: cap.top ? Hd : 0), end: CGPoint(x: 0, y: cap.top ? Hd - 340 : 400), options: [])
        ctx.restoreGState()
    }
    for cap in captions where t >= cap.t0 && t < cap.t1 && !noCaptions {
        drawLine(ctx, Line(text: cap.text, font: capFont, fill: .white, y: cap.top ? 96 : 1108, delay: 0), age: t - cap.t0, out: (t - (cap.t1 - 0.35)) / 0.35)
    }
    for ti in titles where t >= ti.t0 && t < ti.t1 {
        drawLine(ctx, Line(text: ti.text, font: font("FKGroteskTrial-Medium.otf", ti.size), fill: ti.fill, y: ti.y, delay: 0), age: t - ti.t0, out: (t - (ti.t1 - 0.4)) / 0.4)
    }
    if t >= endAt {
        let age = t - endAt
        drawOrb(ctx, orbEnd.frame(0.35 + age), centerY: 455, sphere: 190 * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: smooth(age / 0.6))
        drawLine(ctx, Line(text: "archeus", font: word, fill: .sheen, y: 700, delay: 0.75), age: age, out: 0)
        drawLine(ctx, Line(text: appName + "  \u{00B7}  iPhone and Mac", font: sub, fill: .soft, y: 812, delay: 1.35), age: age, out: 0)
    }
    drawVignette(ctx)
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
