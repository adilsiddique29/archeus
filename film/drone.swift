// Renders the new shots of the Residency film for iPhone Duo, in the style of a product film: the camera flies low over
// the real app's screens, close enough to read every word, then pulls back to the whole open Duo and folds it shut.
// Two runs of the film come from here; the rest is the earlier film (duo.swift), joined to them by film/recorder/duo/drone.sh:
//   17.45-32.2 s  a program's page, Compare, Deadlines, Externships and the Rank list, each a low glide over the screen;
//   47.45-59.4 s  a glide over the Command center, a pull back to the whole open Duo, the fold, and the end card.
// The film runs 2.1 s (three beats) longer than before: everything from the glide over the Command center on is later.
// Sharpness: each screen is the app's own page rendered at 10x in Chrome with the film's made-up state
// (recorder/duo/hi.cjs), laid over the Simulator's screenshot where the Simulator draws the page, inside Apple's device
// art. The camera is a real one: it moves closer as it zooms in, so the close shots have the steep perspective of a lens
// near the glass, with a shallow depth of field about the point it looks at. Each frame is drawn at twice the film's
// size and scaled down with Lanczos.
// Usage: swiftc -O -swift-version 5 drone.swift -o drone
//        ./drone <assets dir> <fonts dir> <orb dir> <t0-t1> | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <assets dir>: bezel/mock-inner.png, mock-outer.png (the site's duo-inner/duo-outer art as PNG), mask0.png (cover) and
// mask1.png (inner, portrait) from the iPhone Duo device type's screen masks; cap/open-*.png (2853x2007, the Simulator,
// open) and cap/cover.png (1398x2034, folded); hi/*.png (the same pages at 10x, 5870x6690; the program page at 6x, 3522x4014, as Chrome cannot draw its tall sheet larger). <orb dir> holds orb-end/.
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import CoreImage

let args = CommandLine.arguments
let assets = args[1], fontsDir = args[2], srcDir = args[3]
let endAt = 54.6                 // the end card (52.5 s in the earlier film, three beats later)
let duration = endAt + 4.8
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)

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
    // Decoded once, here, and kept: otherwise Core Image decodes the 10x pages again for every frame.
    return CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)!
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
let orbEnd = Clip("orb-end", ext: "png", digits: 4, base: 0)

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
struct Line { let text: String; let font: CTFont; let fill: Fill; let y: Double; let delay: Double; var x: Double? = nil }   // x: left edge, else centred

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


// MARK: the device
// Device space is the open phone's art (3093x2247 px): the hinge is the vertical line x = 1546; the cover half folds
// about it. The inner screen starts at (120, 120) and is the Simulator's screenshot at 1 px per Simulator px; the cover
// art (1574x2194) sits with its hinge edge (x = 36) on that line and its body 26 px lower.
let SS = 2.0
let Ws = Wd * SS, Hs = Hd * SS
let ci = CIContext(options: [.workingColorSpace: space, .outputColorSpace: space, .cacheIntermediates: false])
func ciImage(_ path: String) -> CIImage { CIImage(cgImage: loadImage(path)) }
func bake(_ img: CIImage) -> CIImage { CIImage(cgImage: ci.createCGImage(img, from: img.extent)!) }

func screenInto(_ art: CIImage, _ shot: CIImage, _ mask: CIImage, left: Double, top: Double) -> CIImage {
    let y = art.extent.height - top - shot.extent.height
    let m = mask.transformed(by: CGAffineTransform(scaleX: shot.extent.width / mask.extent.width, y: shot.extent.height / mask.extent.height))
        .applyingFilter("CIMorphologyMinimum", parameters: ["inputRadius": 1.5])
        .applyingFilter("CIMaskToAlpha")          // the masks are grey (white is screen), with no alpha of their own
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

// A face of the phone with its screen in, and the sharp page laid over it: `hiRect` is where the page sits, in face px.
// The Simulator draws the page 840 px in from the screen's left edge (the app's sidebar is native), 1761x2007 px; the
// 10x render is the same page at 10/3 the size. `dy` is the page's measured offset in each screenshot.
struct Face { let art: CIImage; let hi: CIImage?; let hiRect: CGRect; let plain: CIImage }
func innerFace(_ shot: String, hi: String, dy: Double) -> Face {
    let plain = bake(screenInto(mockInner, ciImage(assets + "/cap/open-" + shot + ".png"), innerMask, left: 120, top: 120))
    let m = ciImage(assets + "/hi/" + hi + ".png")
    return Face(art: plain, hi: m, hiRect: CGRect(x: 120 + 840, y: 120 + dy, width: 1761, height: 2007), plain: plain)
}
let cover: Face = {
    let art = bake(screenInto(mockOuter, ciImage(assets + "/cap/cover.png"), coverMask, left: 88, top: 80))
    return Face(art: art, hi: nil, hiRect: .zero, plain: art)
}()
var faces: [String: Face] = [:]
func face(_ name: String) -> Face {
    if let f = faces[name] { return f }
    let spec: [String: (String, Double)] = ["program": ("program-p072", 3), "compare": ("view-compare", 2), "deadlines": ("view-deadlines", 1),
        "externships": ("view-externships", 1), "rank": ("view-rank", 1), "overview": ("overview", 0)]
    let (shot, dy) = spec[name]!
    let f = innerFace(shot, hi: name == "program" ? "program-p072" : name, dy: dy)
    if faces.count > 2 { faces.removeAll() }   // keep memory to the shots in play
    faces[name] = f
    return f
}

// MARK: the camera
// A camera `D = F / k` device px from the point it looks at (cx, cy), turned by yaw (about the vertical) and pitch (about
// the horizontal); F is the lens, in film px. Close in, D is short and the screen falls away steeply, as it does under a
// lens a hand's width from the glass. `dof` (0...1) sets how shallow the focus is.
struct V3 { var x, y, z: Double }
struct Cam { var cx, cy, k, yaw, pitch, ox, oy, dof: Double }
let F = 2300.0
func rot(_ v: V3, _ c: Cam) -> V3 {
    let a = c.yaw * .pi / 180, b = c.pitch * .pi / 180
    var x = v.x, y = v.y, z = v.z
    (x, z) = (x * cos(a) + z * sin(a), -x * sin(a) + z * cos(a))
    (y, z) = (y * cos(b) - z * sin(b), y * sin(b) + z * cos(b))
    return V3(x: x, y: y, z: z)
}
// Position (top-left origin) of a device point in the twice-size frame.
func project(_ p: V3, _ c: Cam) -> CGPoint {
    let r = rot(V3(x: p.x - c.cx, y: p.y - c.cy, z: p.z), c), D = F / c.k
    let s = F / max(D - r.z, 40)
    return CGPoint(x: SS * (Wd / 2 + c.ox + r.x * s), y: SS * (Hd / 2 + c.oy + r.y * s))
}
// A point on the folding half, `u` px from the hinge, `v` px down; theta 0 = closed over the right half, 180 = open.
func fold(_ u: Double, _ v: Double, _ theta: Double, back: Double = 0) -> V3 {
    let th = theta * .pi / 180
    return V3(x: hinge + u * cos(th) + back * sin(th), y: v, z: u * sin(th) - back * cos(th))
}
func area(_ q: [CGPoint]) -> Double {
    var s = 0.0
    for i in 0..<4 { let a = q[i], b = q[(i + 1) % 4]; s += Double(a.x * b.y - b.x * a.y) }
    return s / 2
}
// Shrink an image with Lanczos to a little over the size it will have on screen, so the perspective never minifies by
// much (a straight bilinear minify is what makes fine type shimmer).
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
func quad(_ r: CGRect, _ map: (Double, Double) -> V3, _ c: Cam) -> [CGPoint] {
    [map(r.minX, r.minY), map(r.maxX, r.minY), map(r.maxX, r.maxY), map(r.minX, r.maxY)].map { project($0, c) }
}
// A face and its sharp page, both carried by the same plane. Close in, only the part of the page near the frame is
// cut out before it is put in perspective, so the 10x page costs no more than it shows.
func faceLayer(_ f: Face, _ map: (Double, Double) -> V3, _ c: Cam, light: Double, alpha: Double) -> CIImage {
    let full = CGRect(x: 0, y: 0, width: f.art.extent.width, height: f.art.extent.height)
    var img = place(shade(f.art, light, alpha: alpha), quad(full, map, c))
    if let hi = f.hi {
        img = place(shade(hi, light, alpha: alpha), quad(f.hiRect, map, c)).composited(over: img)
    }
    return img.cropped(to: CGRect(x: 0, y: 0, width: Ws, height: Hs))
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

func device(_ c: Cam, theta: Double, inner: Face) -> CIImage {
    if theta >= 179.95 { return faceLayer(inner, { V3(x: $0, y: $1, z: 0) }, c, light: 1, alpha: 1) }
    let th = theta * .pi / 180
    let facing = rot(V3(x: -sin(th), y: 0, z: cos(th)), c).z    // the folding half's outer normal, toward the camera
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    var out = CIImage.empty()
    let plain = inner.plain
    if theta > 0.3 {
        let right = plain.cropped(to: CGRect(x: hinge, y: 0, width: innerW - hinge, height: innerH)).transformed(by: CGAffineTransform(translationX: -hinge, y: 0))
        let s = sin(th) * 0.6
        var img = right
        if s > 0.01 {
            img = shade(right, 1 - s).applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: shade(right, 1 - s * 0.35), kCIInputMaskImageKey: hingeShadow])
                .cropped(to: right.extent)
        }
        out = place(img, quad(CGRect(x: 0, y: 0, width: innerW - hinge, height: innerH), { V3(x: hinge + $0, y: $1, z: 0) }, c)).composited(over: out)
        if abs(facing) < 0.6 {
            let top = 58.0, bottom = 2188.0, d = 54.0
            let e = [fold(freeEdge, top, theta), fold(freeEdge, top, theta, back: d), fold(freeEdge, bottom, theta, back: d), fold(freeEdge, bottom, theta)].map { project($0, c) }
            out = place(edgeArt, e).composited(over: out)
        }
    } else {
        out = faceLayer(cover, { (x: Double, y: Double) in fold(x - coverHingeX, y + coverDrop, 0) }, c, light: light, alpha: 1)
        return out
    }
    let coverMap = { (x: Double, y: Double) in fold(x - coverHingeX, y + coverDrop, theta) }
    if area(quad(CGRect(x: 0, y: 0, width: coverW, height: coverH), coverMap, c)) > 0 {
        out = faceLayer(cover, coverMap, c, light: light, alpha: 1).composited(over: out)
    } else {
        let left = plain.cropped(to: CGRect(x: 0, y: 0, width: hinge, height: innerH))
        out = place(shade(left, light), quad(CGRect(x: 0, y: 0, width: hinge, height: innerH), { fold(hinge - $0, $1, theta) }, c)).composited(over: out)
    }
    return out.cropped(to: CGRect(x: 0, y: 0, width: Ws, height: Hs))
}

// MARK: depth of field
// Sharp in a band through the point the camera looks at, softer with distance from it along the direction the screen
// falls away from the lens: two linear ramps, the larger of them, as the blur mask.
func depthOfField(_ img: CIImage, _ c: Cam) -> CIImage {
    let a = c.yaw * .pi / 180, b = c.pitch * .pi / 180
    let g = (x: sin(a) * cos(b), y: -sin(b))
    let tilt = hypot(g.x, g.y)
    let radius = c.dof * 18 * SS * min(1, tilt / 0.35)
    if radius < 0.6 { return img }
    let p0 = project(V3(x: c.cx, y: c.cy, z: 0), c), p1 = project(V3(x: c.cx + g.x / tilt * 60, y: c.cy + g.y / tilt * 60, z: 0), c)
    var dx = Double(p1.x - p0.x), dy = -Double(p1.y - p0.y)
    let n = hypot(dx, dy); dx /= n; dy /= n
    let f = CGPoint(x: p0.x, y: CGFloat(Hs) - p0.y), band = 210 * SS, rampLen = 620 * SS
    func ramp(_ s: Double) -> CIImage {
        CIFilter(name: "CILinearGradient", parameters: [
            "inputPoint0": CIVector(x: f.x + CGFloat(s * dx * band), y: f.y + CGFloat(s * dy * band)),
            "inputPoint1": CIVector(x: f.x + CGFloat(s * dx * (band + rampLen)), y: f.y + CGFloat(s * dy * (band + rampLen))),
            "inputColor0": CIColor(red: 0, green: 0, blue: 0), "inputColor1": CIColor(red: 1, green: 1, blue: 1)])!.outputImage!
    }
    let frame = CGRect(x: 0, y: 0, width: Ws, height: Hs)
    let mask = ramp(1).applyingFilter("CIMaximumCompositing", parameters: [kCIInputBackgroundImageKey: ramp(-1)]).cropped(to: frame)
    return img.clampedToExtent().applyingFilter("CIMaskedVariableBlur", parameters: ["inputMask": mask, "inputRadius": radius]).cropped(to: img.extent)
}

// MARK: shots
// Glides over the screens, in Simulator px of the open screen (the device art adds 120). Each runs at an even pace from
// `a` to `b`, eased only a little at the ends, and dissolves into the next over 0.4 s about its cut.
struct Glide { let t0, t1: Double; let face: String; let a: Cam; let b: Cam }
func G(_ x: Double, _ y: Double, _ k: Double, _ yaw: Double, _ pitch: Double, dof: Double = 1) -> Cam {
    Cam(cx: x + 120, cy: y + 120, k: k, yaw: yaw, pitch: pitch, ox: 0, oy: 0, dof: dof)
}
let glides = [
    // A program's page: along its training, year by year.
    Glide(t0: 17.45, t1: 20.6, face: "program", a: G(1080, 820, 1.95, -22, 24), b: G(2020, 900, 2.05, -12, 21)),
    // Compare: across the three programs' columns.
    Glide(t0: 20.6, t1: 23.4, face: "compare", a: G(1330, 560, 2.2, 20, 26), b: G(2150, 640, 2.35, 10, 22)),
    // Deadlines: down the list, the days counting down at the right.
    Glide(t0: 23.4, t1: 26.2, face: "deadlines", a: G(1500, 700, 2.0, -20, 28), b: G(1760, 1480, 2.15, -14, 24)),
    // Externships: from the plan's one clash down to Columbia's.
    Glide(t0: 26.2, t1: 29.0, face: "externships", a: G(1250, 430, 2.2, 18, 24), b: G(1520, 1000, 2.3, 10, 20)),
    // The Rank list: down from first to fifth.
    Glide(t0: 29.0, t1: 32.2, face: "rank", a: G(1560, 380, 2.2, -18, 28), b: G(1680, 1010, 2.35, -10, 24)),
]
func glideCam(_ g: Glide, _ t: Double) -> Cam {
    let s = clamp((t - (g.t0 - 0.2)) / (g.t1 - g.t0 + 0.4)), e = mix(s, smooth(s), 0.25)
    let k = exp(mix(log(g.a.k), log(g.b.k), e))
    return Cam(cx: mix(g.a.cx, g.b.cx, e), cy: mix(g.a.cy, g.b.cy, e), k: k, yaw: mix(g.a.yaw, g.b.yaw, e),
               pitch: mix(g.a.pitch, g.b.pitch, e), ox: 0, oy: 0, dof: 1)
}

// The ending: low over the Command center, then a pull back to the whole open phone, the fold, and a hold.
struct Key { let t: Double; let c: Cam }
func K(_ t: Double, _ cx: Double, _ cy: Double, _ k: Double, _ yaw: Double, _ pitch: Double, oy: Double = 0, dof: Double = 0) -> Key {
    Key(t: t, c: Cam(cx: cx, cy: cy, k: k, yaw: yaw, pitch: pitch, ox: 0, oy: oy, dof: dof))
}
let glideEnd = 50.95, pullEnd = 52.25, foldEnd = 53.65
let endKeys = [
    K(47.25, 960 + 120, 860 + 120, 2.2, -24, 24, dof: 1),        // across your programs: Emory, then Tufts
    K(glideEnd, 2060 + 120, 930 + 120, 2.45, -12, 20, dof: 1),
    K(pullEnd, 1546, 1123, 0.4, -3, 1, oy: -55),
    K(foldEnd, 2300, 1123, 0.43, -15, 4, oy: -78),
    K(endAt, 2300, 1123, 0.45, -9, 2, oy: -78),
]
func endCam(_ t: Double) -> Cam {
    guard let i = endKeys.lastIndex(where: { $0.t <= t }), i + 1 < endKeys.count else { return (t < endKeys[0].t ? endKeys.first! : endKeys.last!).c }
    let a = endKeys[i].c, b = endKeys[i + 1].c, u = (t - endKeys[i].t) / (endKeys[i + 1].t - endKeys[i].t)
    // The glide runs at an even pace and hands its speed to the pull back, which then settles; the fold eases both ways.
    let s: Double
    switch i {
    case 0: s = mix(u, smooth(u), 0.2) * 0.96 + 0.04 * u
    case 1: s = 1 - pow(1 - clamp(u), 3) * (1 - 0.0 * u)   // leaves at speed, lands softly
    default: s = smoother(u)
    }
    let k = exp(mix(log(a.k), log(b.k), s))
    let w = abs(1 / b.k - 1 / a.k) < 1e-6 ? s : (1 / k - 1 / a.k) / (1 / b.k - 1 / a.k)
    return Cam(cx: mix(a.cx, b.cx, w), cy: mix(a.cy, b.cy, w), k: k, yaw: mix(a.yaw, b.yaw, s), pitch: mix(a.pitch, b.pitch, s),
               ox: mix(a.ox, b.ox, s), oy: mix(a.oy, b.oy, s), dof: mix(a.dof, b.dof, smooth(u * 1.6)))
}
func hingeAngle(_ t: Double) -> Double { 180 * (1 - smoother((t - pullEnd) / (foldEnd - pullEnd))) }

// MARK: type
struct Caption { let t0, t1: Double; let text: String }
// DUO_NO_CAPTIONS=1 leaves the captions out, for the journey film (journey.swift), which narrates over these shots.
let noCaptions = ProcessInfo.processInfo.environment["DUO_NO_CAPTIONS"] != nil
let capFont = font("FKGroteskTrial-Medium.otf", 54)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let captions = [
    Caption(t0: 18.0, t1: 20.5, text: "Every program, in depth."),
    Caption(t0: 20.8, t1: 23.3, text: "Compare them side by side."),
    Caption(t0: 23.6, t1: 26.1, text: "Every deadline, counting down."),
    Caption(t0: 26.4, t1: 28.9, text: "Externships, clashes caught."),
    Caption(t0: 29.2, t1: 31.7, text: "Rank them by fit."),
    Caption(t0: 52.95, t1: 54.45, text: "Folded or open."),
]
// Under a caption on a close shot, the screen darkens toward the bottom of the frame, so the words read on any page.
let scrim = CGGradient(colorsSpace: space, colors: [rgb(0x020304, 0.97), rgb(0x020304, 0.9), rgb(0x020304, 0)] as CFArray, locations: [0, 0.5, 1])!

func draw(_ ctx: CGContext, _ img: CIImage, alpha: Double) {
    let small = img.cropped(to: CGRect(x: 0, y: 0, width: Ws, height: Hs))
        .applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: 1 / SS, kCIInputAspectRatioKey: 1])
    let cg = ci.createCGImage(small, from: full)!
    ctx.saveGState(); ctx.setAlpha(alpha); ctx.draw(cg, in: full); ctx.restoreGState()
}
func shot(_ c: Cam, theta: Double, _ f: Face) -> CIImage { depthOfField(device(c, theta: theta, inner: f), c) }

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    if t < 40 {
        // The glides, each dipping through the dark into the next about its cut: never two screens at once.
        for (i, g) in glides.enumerated() where t >= g.t0 - 0.25 && t < g.t1 + 0.25 {
            let aIn = i == 0 ? 1 : smooth((t - g.t0) / 0.25)
            let aOut = i + 1 < glides.count ? 1 - smooth((t - (glides[i + 1].t0 - 0.25)) / 0.25) : 1
            let a = aIn * aOut
            if a <= 0 { continue }
            draw(ctx, shot(glideCam(g, t), theta: 180, face(g.face)), alpha: a)
        }
    } else {
        let fade = 1 - smooth((t - (endAt - 0.3)) / 0.6)
        if fade > 0 { draw(ctx, shot(endCam(t), theta: hingeAngle(t), face("overview")), alpha: fade) }
    }
    let close = t < 40 || t < glideEnd + 0.6
    for cap in captions where t >= cap.t0 - 0.3 && t < cap.t1 + 0.3 && close && !noCaptions {
        let a = smooth((t - (cap.t0 - 0.3)) / 0.4) * (1 - smooth((t - (cap.t1 - 0.1)) / 0.4))
        ctx.saveGState(); ctx.setAlpha(a)
        ctx.drawLinearGradient(scrim, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: 460), options: [])
        ctx.restoreGState()
    }
    for cap in captions where t >= cap.t0 && t < cap.t1 && !noCaptions {
        drawLine(ctx, Line(text: cap.text, font: capFont, fill: .white, y: 1108, delay: 0), age: t - cap.t0, out: (t - (cap.t1 - 0.35)) / 0.35)
    }
    if t >= endAt {
        let age = t - endAt
        drawOrb(ctx, orbEnd.frame(0.35 + age), centerY: 455, sphere: 190 * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: smooth(age / 0.6))
        drawLine(ctx, Line(text: "archeus", font: word, fill: .sheen, y: 700, delay: 0.75), age: age, out: 0)
        drawLine(ctx, Line(text: "Residency  \u{00B7}  iPhone and Mac", font: sub, fill: .soft, y: 812, delay: 1.35), age: age, out: 0)
    }
    drawVignette(ctx)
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
