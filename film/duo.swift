// Renders the Residency film for iPhone Duo: the real app, captured from the iOS Simulator on the iPhone Duo (cover
// screen folded, inner screen open) with made-up data, set into Apple's iPhone Duo device art and folded in perspective.
// It opens close on the map's northeast cluster, pulls back to the folded phone, unfolds to the whole country, moves in
// on the programs on your list (ringed), narrows the map to your list, then steps through a program's page, Compare,
// Deadlines, Externships and the Rank list; asks Siri about the list (the app's own Siri panel, recorded on the
// Simulator); shows a request to Muse and one to Claude beside the phone, then the app's own Recent changes, where both
// landed with Undo (the requests are the ones the film's connector test made); folds closed and ends on the wordmark.
// Sharpness: each frame is drawn at twice the film's size and scaled down with Lanczos; every screen is pre-shrunk
// with Lanczos to about its size on screen before it is put in perspective; and the map is the app's own SVG, rendered
// at 8x (open) and 14x (folded) with nothing behind its shapes, and laid over the screenshot exactly where the Simulator
// draws it (fitted to the dots, within 0.2 px). Under it, the screenshot's own map is taken out and filled with the
// card's own colour around it (recorder/duo/cleanplate.swift), so the card keeps the app's tone with no box, and the
// dots, the rings and the state lines stay crisp however close the camera is.
// Usage: swiftc -O -swift-version 5 duo.swift -o duo
//        ./duo <assets dir> <fonts dir> <orb dir> | ffmpeg -f rawvideo -pix_fmt bgra -s 1920x1200 -r 30 -i - ...
// <assets dir>: bezel/mock-outer.png and mock-inner.png (the site's duo-outer/duo-inner art as PNG), bezel/mask0.png
// and mask1.png (the Simulator's cover and inner screen shapes, from the iPhone Duo device type); cap/: the Simulator
// screenshots (cover-map, cover-mylist at 1398x2034; open-*, o2-* at 2853x2007), the sharp maps hi-cover*.png and
// hi-open*.png from recorder/duo/maphi.cjs, and each map screenshot's clean plate (*-clean.png, cleanplate.swift);
// siri/f001-f180.png (the Siri panel recorded at 30 fps), as-settings2 and as-recent (Settings › Assistants, Recent
// changes), tile-muse and tile-claude (the app's own tiles, cut from as-settings2). <orb dir> holds orb-end/ (recorder/orb.cjs).
// Optional: "t0-t1" renders only that range, and a 5th argument takes every nth frame.
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import CoreImage

let args = CommandLine.arguments
let assets = args[1], fontsDir = args[2], srcDir = args[3]
let W = 1920, H = 1200, FPS = 30       // the film's own units; the picture is written outK times larger
let outK = Double(ProcessInfo.processInfo.environment["FILM_SCALE"] ?? "1.5")!, Wo = Int(1920 * outK), Ho = Int(1200 * outK)
let Wd = Double(W), Hd = Double(H)
let endAt = 52.5
let duration = endAt + 4.8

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
// about it. Cover art (1574x2194) sits with its hinge edge (x = 36) on that line and its body 26 px lower.
let SS = 2.0
let Ws = Wd * SS, Hs = Hd * SS
let ci = CIContext(options: [.workingColorSpace: space, .outputColorSpace: space, .cacheIntermediates: false])
func ciImage(_ path: String) -> CIImage { CIImage(cgImage: loadImage(path)) }
func bake(_ img: CIImage) -> CIImage { CIImage(cgImage: ci.createCGImage(img, from: img.extent)!) }
func cap(_ name: String) -> String { assets + "/cap/" + name + ".png" }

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

// A face of the phone with its screen in, and the sharp map laid over it: `hiRect` is where the map sits, in face px.
struct Face { let art: CIImage; let hi: CIImage?; let hiRect: CGRect; var plain: CIImage? = nil }   // plain: the screen unpainted, for the fold
// Folded: the map's SVG starts (56.461, 734.478) Simulator px into the cover screen at 3 px per CSS px. It stops short
// of the native button rail (x 1195), which the Simulator draws over the map's right edge.
let coverMapRect = CGRect(x: 56.461, y: 734.478, width: 1195 - 56.461, height: 245.25 * 3)
func coverFace(_ shot: String, _ hi: String) -> Face {
    let art = bake(screenInto(mockOuter, ciImage(cap(shot + "-clean")), coverMask, left: 88, top: 80))
    let m = ciImage(cap(hi)), cut = (1195 - 56.461) / 3 * 14
    let crop = m.cropped(to: CGRect(x: 0, y: 0, width: cut, height: m.extent.height))
    return Face(art: art, hi: crop, hiRect: CGRect(x: 88 + coverMapRect.minX, y: 80 + coverMapRect.minY, width: cut * 3 / 14, height: m.extent.height * 3 / 14))
}
// Open (no bar above the page, the sidebar hidden): the SVG starts (100.006, 522.507) Simulator px into the inner
// screen, 800 CSS px wide, at 3 px per CSS px.
let openMapRect = CGRect(x: 100.006, y: 522.507, width: 800 * 3, height: 449 * 3)
func innerFace(_ shot: String, _ hi: String? = nil) -> Face {
    guard let hi = hi else { return Face(art: bake(screenInto(mockInner, ciImage(cap(shot)), innerMask, left: 120, top: 120)), hi: nil, hiRect: .zero) }
    let art = bake(screenInto(mockInner, ciImage(cap(shot + "-clean")), innerMask, left: 120, top: 120))
    let m = ciImage(cap(hi))
    return Face(art: art, hi: m, hiRect: CGRect(x: 120 + openMapRect.minX, y: 120 + openMapRect.minY, width: m.extent.width * 3 / 8, height: m.extent.height * 3 / 8),
                plain: bake(screenInto(mockInner, ciImage(cap(shot)), innerMask, left: 120, top: 120)))
}
let coverStart = coverFace("cover-map", "hi-cover"), coverEnd = coverFace("cover-mylist", "hi-cover-mylist")
let mapAll = innerFace("open-map-hidden", "hi-open"), mapMine = innerFace("open-map-mylist", "hi-open-mylist")
let program = innerFace("o2-program-p072"), compare = innerFace("o2-view-compare"), deadlines = innerFace("o2-view-deadlines")
let externships = innerFace("o2-view-externships"), rank = innerFace("o2-view-rank")
let assistants = innerFace("as-settings2"), recent = innerFace("as-recent")
// Siri: the recording runs at 30 fps; f020 is 0.6 s before the field opens, so the panel opens about 1.5 s in.
let siriAt = 31.8
var siriCache: (Int, Face)? = nil
func siriFace(_ t: Double) -> Face {
    let i = min(180, max(1, 20 + Int(((t - siriAt) * 30).rounded())))
    if let c = siriCache, c.0 == i { return c.1 }
    let f = innerFace(String(format: "siri/f%03d", i))
    siriCache = (i, f)
    return f
}

// The open screen over time: each change dips through the dark over 0.4 s, centred on its time, the old page out
// before the new one in, so no two pages' words show at once.
let innerSeq: [(Double, (Double) -> Face)] = [(0, { _ in mapAll }), (15.4, { _ in mapMine }), (17.8, { _ in program }), (20.6, { _ in compare }),
    (23.4, { _ in deadlines }), (26.2, { _ in externships }), (29.0, { _ in rank }), (siriAt, siriFace), (36.9, { _ in assistants }), (45.1, { _ in recent })]
func innerAt(_ t: Double) -> [(Face, Double)] {
    let i = innerSeq.lastIndex(where: { $0.0 - 0.2 <= t }) ?? 0
    if i == 0 { return [(innerSeq[0].1(t), 1)] }
    let T = innerSeq[i].0
    if t < T { return [(innerSeq[i - 1].1(t), max(0.001, 1 - smooth((t - (T - 0.2)) / 0.2)))] }
    return [(innerSeq[i].1(t), max(0.001, smooth((t - T) / 0.2)))]
}
func coverAt(_ t: Double) -> Face { t < 20 ? coverStart : coverEnd }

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
// Position (top-left origin) of a device point in the twice-size frame.
func project(_ p: V3, _ c: Cam) -> CGPoint {
    let r = rotate(p, c), t = rotate(V3(x: c.cx, y: c.cy, z: 0), c)
    let s = (Dp - t.z) / (Dp - r.z)
    return CGPoint(x: SS * (Wd / 2 + c.ox + c.k * (r.x - t.x) * s), y: SS * (Hd / 2 + c.oy + c.k * (r.y - t.y) * s))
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
// much (a straight bilinear minify is what makes fine type and thin lines shimmer).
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
// A face and its sharp map, both carried by the same plane.
func faceLayer(_ f: Face, _ map: (Double, Double) -> V3, _ c: Cam, light: Double, alpha: Double) -> CIImage {
    let full = CGRect(x: 0, y: 0, width: f.art.extent.width, height: f.art.extent.height)
    var img = place(shade(f.art, light, alpha: alpha), quad(full, map, c))
    if let hi = f.hi { img = place(shade(hi, light, alpha: alpha), quad(f.hiRect, map, c)).composited(over: img) }
    return img
}
// The titanium edge of the folding half, seen as it passes side-on.
let edgeArt: CIImage = {
    let g = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 64, y: 0),
        "inputColor0": CIColor(red: 0.12, green: 0.14, blue: 0.19), "inputColor1": CIColor(red: 0.47, green: 0.55, blue: 0.68)])!.outputImage!
    let h = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 64, y: 0), "inputPoint1": CIVector(x: 128, y: 0),
        "inputColor0": CIColor(red: 0.47, green: 0.55, blue: 0.68), "inputColor1": CIColor(red: 0.08, green: 0.1, blue: 0.14)])!.outputImage!
    return bake(h.cropped(to: CGRect(x: 64, y: 0, width: 64, height: 512)).composited(over: g.cropped(to: CGRect(x: 0, y: 0, width: 64, height: 512))))
}()
let hingeShadow = CIFilter(name: "CILinearGradient", parameters: ["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 900, y: 0),
    "inputColor0": CIColor(red: 1, green: 1, blue: 1), "inputColor1": CIColor(red: 0, green: 0, blue: 0)])!.outputImage!

func device(_ c: Cam, theta: Double, t: Double) -> CIImage {
    let th = theta * .pi / 180
    // The folding half's outer normal, after the phone's own turn: how squarely it faces the camera.
    let facing = rotate(V3(x: center.x - sin(th), y: center.y, z: cos(th)), c).z
    let light = 0.42 + 0.58 * pow(abs(facing), 0.8)
    if theta >= 179.95 {
        // Open flat: the inner face is one plane, so its sharp map rides on it whole.
        var out = CIImage.empty()
        for (f, a) in innerAt(t) { out = faceLayer(f, { V3(x: $0, y: $1, z: 0) }, c, light: 1, alpha: a).composited(over: out) }
        return out
    }
    var out = CIImage.empty()
    let top = innerAt(t).last!.0, inner = top.plain ?? top.art
    if theta > 0.3 {
        // The right half of the inner screen, shadowed near the hinge while the cover half stands over it.
        let right = inner.cropped(to: CGRect(x: hinge, y: 0, width: innerW - hinge, height: innerH)).transformed(by: CGAffineTransform(translationX: -hinge, y: 0))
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
    }
    // The folding half: its cover face while it faces the camera, then the left half of the inner screen.
    let coverMap = { (x: Double, y: Double) in fold(x - coverHingeX, y + coverDrop, theta) }
    if area(quad(CGRect(x: 0, y: 0, width: coverW, height: coverH), coverMap, c)) > 0 {
        out = faceLayer(coverAt(t), coverMap, c, light: light, alpha: 1).composited(over: out)
    } else {
        let left = inner.cropped(to: CGRect(x: 0, y: 0, width: hinge, height: innerH))
        out = place(shade(left, light), quad(CGRect(x: 0, y: 0, width: hinge, height: innerH), { fold(hinge - $0, $1, theta) }, c)).composited(over: out)
    }
    return out
}

// MARK: camera keys (device px; k = film px per device px; yaw and pitch in degrees; oy shifts the framing)
struct Key { let t: Double; let c: Cam }
func K(_ t: Double, _ cx: Double, _ cy: Double, _ k: Double, _ yaw: Double = 0, _ pitch: Double = 0, _ oy: Double = 0) -> Key {
    Key(t: t, c: Cam(cx: cx, cy: cy, k: k, yaw: yaw, pitch: pitch, ox: 0, oy: oy))
}
// The northeast cluster: on the cover, Simulator px (1100, 990) + screen (88, 80) + cover offset (1510, 26);
// on the open screen, Simulator px (1988, 1143) + screen (120, 120).
let keys = [
    K(0.0, 2698, 1096, 4.0), K(1.2, 2688, 1094, 3.75),
    K(5.4, 2290, 1123, 0.40, -16, 5, -70), K(7.8, 2290, 1123, 0.41, -11, 3, -70),       // the folded phone
    K(9.6, 1546, 1123, 0.42, -4, 1, -70), K(11.9, 1546, 1123, 0.43, 0, 0, -70),           // unfolded
    K(13.5, 2280, 1215, 0.9), K(14.3, 2284, 1218, 0.95),                                  // into your list
    K(15.4, 1546, 1123, 0.42, 0, 0, -70),
    K(17.8, 1546, 1123, 0.42, 0, 0, -70), K(20.6, 1590, 1123, 0.43, -3, 1, -70), K(23.4, 1510, 1123, 0.43, 3, 0, -70),
    K(26.2, 1590, 1123, 0.435, -3, 1, -70), K(29.0, 1520, 1123, 0.43, 2, 0, -70), K(31.8, 1546, 1123, 0.42, 0, 0, -70),
    K(33.3, 1546, 1123, 0.43, 0, 0, -70), K(34.5, 2010, 1290, 0.62), K(36.6, 2020, 1295, 0.645),   // Siri: in on its answer
    K(37.6, 2640, 1123, 0.33, 0, 0, -40), K(44.6, 2600, 1123, 0.34, 0, 0, -40),         // Muse and Claude: the phone to the left
    K(45.7, 1880, 980, 0.6), K(47.0, 1890, 982, 0.615),                                   // Recent changes
    K(47.9, 1546, 1123, 0.42, 0, 0, -70),
    K(49.7, 2290, 1123, 0.42, -12, 3, -70), K(52.5, 2290, 1123, 0.43, -6, 2, -70),       // folded again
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
func hingeAngle(_ t: Double) -> Double { 180 * smoother((t - 7.6) / 1.8) * (1 - smoother((t - 47.9) / 1.8)) }   // open flat on the downbeat at 9.4 s

// MARK: type
struct Caption { let t0, t1: Double; let text: String }
let noCaptions = ProcessInfo.processInfo.environment["DUO_NO_CAPTIONS"] != nil
let capFont = font("FKGroteskTrial-Medium.otf", 54)
let word = font("FKGroteskTrial-Medium.otf", 148), sub = font("FKGroteskTrial-Regular.otf", 38)
let captions = [
    Caption(t0: 4.6, t1: 7.7, text: "114 programs. One map."),
    Caption(t0: 9.9, t1: 12.0, text: "Your list, circled."),
    Caption(t0: 15.5, t1: 17.7, text: "Narrow it to your list."),
    Caption(t0: 18.0, t1: 20.5, text: "Every program, in depth."),
    Caption(t0: 20.8, t1: 23.3, text: "Compare them side by side."),
    Caption(t0: 23.6, t1: 26.1, text: "Every deadline, counting down."),
    Caption(t0: 26.4, t1: 28.9, text: "Externships, clashes caught."),
    Caption(t0: 29.2, t1: 31.7, text: "Rank them by fit."),
    Caption(t0: 31.95, t1: 34.2, text: "Ask Siri about your list."),
    Caption(t0: 45.6, t1: 47.7, text: "Every change listed, each with Undo."),
    Caption(t0: 50.1, t1: 52.3, text: "Folded or open."),
]

// Muse and Claude, beside the phone: the app's own tile, the assistant's name, what was asked (the very changes the
// film's connector test made through each one's sign-in) and what happens to it, as the app's Settings explain.
struct Ask { let t0, t1: Double; let tile: CGImage; let name: String; let quote: [String]; let then: String }
let askName = font("FKGroteskTrial-Medium.otf", 40), askQuote = font("FKGroteskTrial-Medium.otf", 54), askThen = font("FKGroteskTrial-Regular.otf", 30)
let asks = [
    Ask(t0: 37.4, t1: 41.3, tile: loadImage(cap("tile-muse")), name: "Muse",
        quote: ["\u{201C}Add a note to Tufts:", "ask about the OR", "schedule on interview day.\u{201D}"], then: "Muse queues it. Residency applies it."),
    Ask(t0: 41.6, t1: 44.9, tile: loadImage(cap("tile-claude")), name: "Claude & Duet",
        quote: ["\u{201C}Add a to-do for my", "Michigan externship:", "book housing by June 15.\u{201D}"], then: "Claude queues it. Residency applies it."),
]
let askX = 1150.0
func drawAsk(_ ctx: CGContext, _ a: Ask, _ t: Double) {
    guard t >= a.t0 && t < a.t1 else { return }
    let age = t - a.t0, out = (t - (a.t1 - 0.4)) / 0.4, leave = smooth(out)
    let s = 76.0, y = 352.0, rise = 24 * (1 - easeOutQuint(age / 0.9))
    let r = CGRect(x: askX, y: Hd - y - s / 2 - rise + 16 * leave, width: s, height: s)
    ctx.saveGState()
    ctx.setAlpha(smooth(age / 0.5) * (1 - leave))
    ctx.addPath(CGPath(roundedRect: r, cornerWidth: s * 0.235, cornerHeight: s * 0.235, transform: nil)); ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(a.tile, in: r)
    ctx.restoreGState()
    drawLine(ctx, Line(text: a.name, font: askName, fill: .white, y: y, delay: 0.1, x: askX + s + 24), age: age, out: out)
    for (k, q) in a.quote.enumerated() {
        drawLine(ctx, Line(text: q, font: askQuote, fill: .white, y: 500 + Double(k) * 70, delay: 0.45 + Double(k) * 0.22, x: askX), age: age, out: out)
    }
    drawLine(ctx, Line(text: a.then, font: askThen, fill: .soft, y: 500 + Double(a.quote.count) * 70 + 30, delay: 1.5, x: askX), age: age, out: out)
}

func render(_ ctx: CGContext, _ t: Double) {
    drawBackdrop(ctx)
    let fade = 1 - smooth((t - (endAt - 0.3)) / 0.6)
    if fade > 0 {
        let c = camera(t)
        let img = device(c, theta: hingeAngle(t), t: t)
        let small = img.cropped(to: CGRect(x: 0, y: 0, width: Ws, height: Hs))
            .applyingFilter("CILanczosScaleTransform", parameters: [kCIInputScaleKey: outK / SS, kCIInputAspectRatioKey: 1])
        let cg = ci.createCGImage(small, from: CGRect(x: 0, y: 0, width: Wo, height: Ho))!
        ctx.saveGState(); ctx.setAlpha(fade); ctx.draw(cg, in: full); ctx.restoreGState()
    }
    // DUO_NO_CAPTIONS=1 leaves the captions out, for films that carry their own words (journey.swift narrates over these shots).
    for cap in captions where t >= cap.t0 && t < cap.t1 && !noCaptions {
        drawLine(ctx, Line(text: cap.text, font: capFont, fill: .white, y: 1108, delay: 0), age: t - cap.t0, out: (t - (cap.t1 - 0.35)) / 0.35)
    }
    for a in asks { drawAsk(ctx, a, t) }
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
