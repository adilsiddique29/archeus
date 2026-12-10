// Renders the Residency film for iPhone Duo: the real app's Map, captured from the iOS Simulator on the iPhone Duo
// (cover screen folded, inner screen open), set into Apple's iPhone Duo device art and folded in perspective.
// It opens close on the map's northeast cluster, pulls back to the folded phone, unfolds to the whole country,
// pushes in, folds again, and ends on the wordmark. Same type, backdrop and orb as cut.swift and tour.swift.
// Usage: swiftc -O -swift-version 5 duo.swift -o duo
//        ./duo <assets dir> <fonts dir> <orb dir> | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <assets dir> holds bezel/mock-outer.png and mock-inner.png (the site's duo-outer/duo-inner art as PNG),
// bezel/mask0.png and mask1.png (the Simulator's own cover and inner screen shapes, from the iPhone Duo device type),
// screens/cover-map.png (1398x2034) and open-map.png (2853x2007) from the Simulator, and screens/map-hi.png:
// the app's own map SVG at 14x, rendered at the width the Simulator lays it out at (recorder/duo/maphi.cjs).
// <orb dir> holds orb-end/ (recorder/orb.cjs). Optional: "t0-t1" renders only that range, and a 5th takes every nth frame.
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import CoreImage

let args = CommandLine.arguments
let assets = args[1], fontsDir = args[2], srcDir = args[3]
let W = 1920, H = 1200, FPS = 30
let Wd = Double(W), Hd = Double(H)
let duration = 24.6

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


// MARK: the device
// Device space is the open phone's art (3093x2247 px): the hinge is the vertical line x = 1546; the cover half
// folds about it. Cover art (1574x2194) sits with its hinge edge (x = 36) on that line and its body 26 px lower.
let ci = CIContext(options: [.workingColorSpace: space, .outputColorSpace: space])
func ciImage(_ path: String) -> CIImage { CIImage(cgImage: loadImage(path)) }
func bake(_ img: CIImage) -> CIImage { CIImage(cgImage: ci.createCGImage(img, from: img.extent)!) }
// A screenshot into the art: CI is bottom-up, so `top` counts from the art's top edge.
func screenInto(_ art: CIImage, _ shot: CIImage, _ mask: CIImage, left: Double, top: Double) -> CIImage {
    let y = art.extent.height - top - shot.extent.height
    let m = mask.transformed(by: CGAffineTransform(scaleX: shot.extent.width / mask.extent.width, y: shot.extent.height / mask.extent.height))
        .applyingFilter("CIMorphologyMinimum", parameters: ["inputRadius": 1.5])
        .transformed(by: CGAffineTransform(translationX: left, y: y))
    return shot.transformed(by: CGAffineTransform(translationX: left, y: y))
        .applyingFilter("CIBlendWithAlphaMask", parameters: [kCIInputBackgroundImageKey: art, kCIInputMaskImageKey: m]).cropped(to: art.extent)
}
let coverShot = ciImage(assets + "/screens/cover-map.png"), openShot = ciImage(assets + "/screens/open-map.png")
let coverFace = bake(screenInto(ciImage(assets + "/bezel/mock-outer.png"), coverShot, ciImage(assets + "/bezel/mask0.png"), left: 88, top: 80))
let innerMask = ciImage(assets + "/bezel/mask1.png").oriented(.right)
let innerMask0 = innerMask.transformed(by: CGAffineTransform(translationX: -innerMask.extent.minX, y: -innerMask.extent.minY))
let inner = bake(screenInto(ciImage(assets + "/bezel/mock-inner.png"), openShot, innerMask0, left: 120, top: 120))
let hinge = 1546.0, innerH = inner.extent.height
let innerLeft = inner.cropped(to: CGRect(x: 0, y: 0, width: hinge, height: innerH))
let innerRight = inner.cropped(to: CGRect(x: hinge, y: 0, width: inner.extent.width - hinge, height: innerH))
    .transformed(by: CGAffineTransform(translationX: -hinge, y: 0))
let coverH = coverFace.extent.height, coverW = coverFace.extent.width
let coverHingeX = 36.0, coverDrop = 26.0, freeEdge = 1488.0

// The macro: the map's own SVG at 14 px per CSS px sits over the cover screen, 3 px per CSS px there, at the offset
// the Simulator draws it (fitted to all 114 dots, within 0.11 px). Under it, the screenshot's map is softened so
// only the sharp map reads. It fades out as the camera pulls back past 2.2x, where the screenshot alone is sharp.
let hiMap = ciImage(assets + "/screens/map-hi.png")
let mapOrigin = (x: 88 + 56.466, y: 80 + 734.483), hiScale = 3.0 / 14.0
let hiPlaced = hiMap.transformed(by: CGAffineTransform(scaleX: hiScale, y: hiScale))
    .transformed(by: CGAffineTransform(translationX: mapOrigin.x, y: coverH - mapOrigin.y - hiMap.extent.height * hiScale))
    .cropped(to: CGRect(x: 0, y: 0, width: 88 + 1192, height: coverH))   // stop short of the native button rail
let mapRect = CGRect(x: 88 + 50, y: coverH - (80 + 1478), width: 1150, height: 1478 - 730)
let softMap = bake(coverFace.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: ["inputRadius": 9]).cropped(to: mapRect))
func coverWithMacro(_ mix: Double) -> CIImage {
    if mix <= 0.001 { return coverFace }
    let a = CIVector(x: 0, y: 0, z: 0, w: CGFloat(mix))
    let fade: (CIImage) -> CIImage = { $0.applyingFilter("CIColorMatrix", parameters: ["inputAVector": a]) }
    return fade(hiPlaced).composited(over: fade(softMap).composited(over: coverFace))
}

struct V3 { var x, y, z: Double }
struct Cam { var cx, cy, k, yaw, pitch, ox, oy: Double }
let Dp = 11000.0, center = V3(x: hinge, y: 1123, z: 0)
func rotate(_ p: V3, _ c: Cam) -> V3 {
    let a = c.yaw * .pi / 180, b = c.pitch * .pi / 180
    var x = p.x - center.x, y = p.y - center.y, z = p.z
    (x, z) = (x * cos(a) + z * sin(a), -x * sin(a) + z * cos(a))
    (y, z) = (y * cos(b) - z * sin(b), y * sin(b) + z * cos(b))
    return V3(x: x + center.x, y: y + center.y, z: z)
}
// Film position (top-left origin) of a device point.
func project(_ p: V3, _ c: Cam) -> CGPoint {
    let r = rotate(p, c), t = rotate(V3(x: c.cx, y: c.cy, z: 0), c)
    let s = (Dp - t.z) / (Dp - r.z)
    return CGPoint(x: Wd / 2 + c.ox + c.k * (r.x - t.x) * s, y: Hd / 2 + c.oy + c.k * (r.y - t.y) * s)
}
// A point on the folding half, `u` px from the hinge, `v` px down; theta 0 = closed over the right half, 180 = open.
func fold(_ u: Double, _ v: Double, _ theta: Double, back: Double = 0) -> V3 {
    let th = theta * .pi / 180
    return V3(x: hinge + u * cos(th) + back * sin(th), y: v, z: u * sin(th) - back * cos(th))
}
func place(_ img: CIImage, _ q: [CGPoint]) -> CIImage {
    let v = q.map { CIVector(x: $0.x, y: Hd - $0.y) }
    return img.applyingFilter("CIPerspectiveTransform", parameters: ["inputTopLeft": v[0], "inputTopRight": v[1], "inputBottomRight": v[2], "inputBottomLeft": v[3]])
}
func area(_ q: [CGPoint]) -> Double {
    var s = 0.0
    for i in 0..<4 { let a = q[i], b = q[(i + 1) % 4]; s += Double(a.x * b.y - b.x * a.y) }
    return s / 2
}
func shade(_ img: CIImage, _ f: Double) -> CIImage {
    let g = CGFloat(f)
    return img.applyingFilter("CIColorMatrix", parameters: ["inputRVector": CIVector(x: g, y: 0, z: 0, w: 0),
        "inputGVector": CIVector(x: 0, y: g, z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: g, w: 0)])
}
// The titanium edge of the folding half, seen as it passes side-on.
let edgeArt: CIImage = {
    let g = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 64, y: 0),
        "inputColor0": CIColor(red: 0.12, green: 0.14, blue: 0.19), "inputColor1": CIColor(red: 0.47, green: 0.55, blue: 0.68)])!.outputImage!
    let h = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 64, y: 0), "inputPoint1": CIVector(x: 128, y: 0),
        "inputColor0": CIColor(red: 0.47, green: 0.55, blue: 0.68), "inputColor1": CIColor(red: 0.08, green: 0.1, blue: 0.14)])!.outputImage!
    return bake(h.cropped(to: CGRect(x: 64, y: 0, width: 64, height: 512)).composited(over: g.cropped(to: CGRect(x: 0, y: 0, width: 64, height: 512))))
}()

func device(_ c: Cam, theta: Double, macro: Double) -> CIImage {
    var out = CIImage.empty()
    let th = theta * .pi / 180
    // The folding half's outer normal, after the phone's own turn: how squarely it faces the camera.
    let n0 = rotate(V3(x: center.x - sin(th), y: center.y, z: cos(th)), c), facing = n0.z
    if theta > 0.3 {
        // The right half of the inner screen, shadowed near the hinge while the cover half stands over it.
        let q = [V3(x: hinge, y: 0, z: 0), V3(x: hinge + innerRight.extent.width, y: 0, z: 0),
                 V3(x: hinge + innerRight.extent.width, y: innerH, z: 0), V3(x: hinge, y: innerH, z: 0)].map { project($0, c) }
        let s = sin(th) * 0.6
        var img = innerRight
        if s > 0.01 {
            let mask = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 900, y: 0),
                "inputColor0": CIColor(red: 1, green: 1, blue: 1), "inputColor1": CIColor(red: 0, green: 0, blue: 0)])!.outputImage!
            img = shade(innerRight, 1 - s).applyingFilter("CIBlendWithMask", parameters: [kCIInputBackgroundImageKey: shade(innerRight, 1 - s * 0.35), kCIInputMaskImageKey: mask])
                .cropped(to: innerRight.extent)
        }
        out = place(img, q).composited(over: out)
        if abs(facing) < 0.6 {
            let top = 58.0, bottom = 2188.0, t = 54.0
            let e = [fold(freeEdge, top, theta), fold(freeEdge, top, theta, back: t), fold(freeEdge, bottom, theta, back: t), fold(freeEdge, bottom, theta)].map { project($0, c) }
            out = place(edgeArt, e).composited(over: out)
        }
    }
    // The folding half: its cover face while it faces the camera, then the left half of the inner screen.
    let cq = [fold(-coverHingeX, coverDrop, theta), fold(coverW - coverHingeX, coverDrop, theta),
              fold(coverW - coverHingeX, coverH + coverDrop, theta), fold(-coverHingeX, coverH + coverDrop, theta)].map { project($0, c) }
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    if area(cq) > 0 {
        out = place(shade(coverWithMacro(macro), light), cq).composited(over: out)
    } else {
        let lq = [fold(hinge, 0, theta), fold(0, 0, theta), fold(0, innerH, theta), fold(hinge, innerH, theta)].map { project($0, c) }
        out = place(shade(innerLeft, light), lq).composited(over: out)
    }
    return out
}

// MARK: camera keys (device px; k = film px per device px; yaw and pitch in degrees; ox, oy shift the framing)
struct Key { let t: Double; let c: Cam }
func K(_ t: Double, _ cx: Double, _ cy: Double, _ k: Double, _ yaw: Double = 0, _ pitch: Double = 0, _ oy: Double = 0) -> Key {
    Key(t: t, c: Cam(cx: cx, cy: cy, k: k, yaw: yaw, pitch: pitch, ox: 0, oy: oy))
}
// NE cluster on the cover screen: Simulator px (1100, 990) + screen (88, 80) + cover offset (1510, 26).
let keys = [
    K(0.0, 2698, 1096, 4.0), K(1.2, 2688, 1094, 3.75),
    K(5.4, 2290, 1123, 0.40, -16, 5, -70), K(7.8, 2290, 1123, 0.41, -11, 3, -70),       // the folded phone
    K(9.6, 1546, 1123, 0.48, -4, 1, -8), K(10.8, 1546, 1123, 0.49, 0, 0, -8),             // unfolded
    K(12.9, 2104, 1286, 1.15), K(14.1, 2110, 1290, 1.21),                                 // into the northeast
    K(15.0, 1546, 1123, 0.50, -3, 1, -8), K(16.8, 2290, 1123, 0.42, -12, 3, -70), K(19.8, 2290, 1123, 0.43, -6, 2, -70),
]
func camera(_ t: Double) -> Cam {
    guard let i = keys.lastIndex(where: { $0.t <= t }), i + 1 < keys.count else { return (t < keys[0].t ? keys.first! : keys.last!).c }
    let a = keys[i].c, b = keys[i + 1].c, s = smoother((t - keys[i].t) / (keys[i + 1].t - keys[i].t))
    let k = exp(mix(log(a.k), log(b.k), s))
    // Move the centre in step with the zoom, so the view travels evenly while it scales.
    let w = abs(1 / b.k - 1 / a.k) < 1e-6 ? s : (1 / k - 1 / a.k) / (1 / b.k - 1 / a.k)
    return Cam(cx: mix(a.cx, b.cx, w), cy: mix(a.cy, b.cy, w), k: k, yaw: mix(a.yaw, b.yaw, s), pitch: mix(a.pitch, b.pitch, s),
               ox: mix(a.ox, b.ox, s), oy: mix(a.oy, b.oy, s))
}
func hingeAngle(_ t: Double) -> Double { 180 * smoother((t - 7.8) / 1.8) * (1 - smoother((t - 15.0) / 1.8)) }

// MARK: type
struct Caption { let t0, t1: Double; let lines: [Line] }
let capFont = font("FKGroteskTrial-Medium.otf", 54)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let captions = [
    Caption(t0: 4.6, t1: 7.7, lines: [Line(text: "114 programs. One map.", font: capFont, fill: .white, y: 1108, delay: 0)]),
    Caption(t0: 17.2, t1: 19.6, lines: [Line(text: "Folded or open.", font: capFont, fill: .white, y: 1108, delay: 0)]),
]
let endAt = 19.8

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    let fade = 1 - smooth((t - 19.5) / 0.6)
    if fade > 0 {
        let c = camera(t)
        var img = device(c, theta: hingeAngle(t), macro: smooth((c.k - 1.3) / 0.9))
        let focus = 18 * (1 - smooth(t / 1.0))   // a rack focus onto the dots as the film opens
        if focus > 0.2 { img = img.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: ["inputRadius": focus]) }
        let cg = ci.createCGImage(img, from: full)!
        ctx.saveGState(); ctx.setAlpha(fade); ctx.draw(cg, in: full); ctx.restoreGState()
    }
    for cap in captions where t >= cap.t0 && t < cap.t1 {
        for l in cap.lines { drawLine(ctx, l, age: t - cap.t0, out: (t - (cap.t1 - 0.35)) / 0.35) }
    }
    if t >= endAt {
        let age = t - endAt
        drawOrb(ctx, orbEnd.frame(0.35 + age), centerY: 455, sphere: 190 * mix(0.86, 1, easeOutQuint(age / 1.2)), alpha: smooth(age / 0.6))
        drawLine(ctx, Line(text: "archeus", font: word, fill: .sheen, y: 700, delay: 0.75), age: age, out: 0)
        drawLine(ctx, Line(text: "Residency  \u{00B7}  iPhone and Mac", font: sub, fill: .soft, y: 812, delay: 1.35), age: age, out: 0)
    }
    drawVignette(ctx)
    let fin = smooth(t / 0.5) * (1 - smooth((t - (duration - 0.9)) / 0.8))
    if fin < 1 { ctx.setFillColor(rgb(0x000000, 1 - fin)); ctx.fill(full) }
}

// MARK: write raw BGRA frames to stdout
var first = 0, last = Int(duration * Double(FPS))
if args.count > 4 { let p = args[4].split(separator: "-").map { Double($0)! }; first = Int(p[0] * Double(FPS)); last = Int(p[1] * Double(FPS)) }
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
