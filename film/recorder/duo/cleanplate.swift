// Takes the map out of a Simulator screenshot and fills the gap from the card around it, so the sharp map (the app's
// own SVG, rendered at 8x or 14x by maphi.cjs) can be laid back over the card's true colour with no box around it.
// Usage: cleanplate <screenshot.png> <hi map.png> <hi scale: px per CSS px> <x> <y> <clip right x> <out.png> [sweep]
//   x, y: where the SVG starts in the screenshot (Simulator px, 3 per CSS px), as align.py fits it.
//   clip right x: screenshot pixels at or right of this are left alone (the cover's native rail).
// Every pixel the SVG draws on (grown by 6 px) is filled with the smooth local average of the card around it (a wide
// normalized blur), so the card keeps its own gradient and tone under the map. The SVG image must hold only the map's
// shapes: maphi.cjs makes the card and page behind it transparent.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let a = CommandLine.arguments
func load(_ p: String) -> CGImage { CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!, 0, nil)! }
let shot = load(a[1]), hi = load(a[2])
let hiScale = Double(a[3])!, ox = Double(a[4])!, oy = Double(a[5])!, clipX = Int(Double(a[6])!)
let w = shot.width, h = shot.height
let space = shot.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!
func raster(_ draw: (CGContext) -> Void) -> [UInt8] {
    var buf = [UInt8](repeating: 0, count: w * h * 4)
    buf.withUnsafeMutableBytes { p in
        let c = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high
        draw(c)
    }
    return buf
}
let px = raster { $0.draw(shot, in: CGRect(x: 0, y: 0, width: w, height: h)) }
let s = 3 / hiScale, mw = Double(hi.width) * s, mh = Double(hi.height) * s
let cov = raster { $0.draw(hi, in: CGRect(x: ox, y: Double(h) - oy - mh, width: mw, height: mh)) }

// The map mask: anything the SVG draws, grown by 6 px.
var m = [Bool](repeating: false, count: w * h)
for i in 0..<(w * h) where cov[i * 4 + 3] > 0 { m[i] = true }
// sweep (an optional last argument): also every bright pixel inside the SVG's box. A dot the app's layout put a few
// px from where the SVG render puts it would otherwise leave a crescent of the screenshot's dot beside the sharp one.
if a.count > 8, a[8] == "sweep" {
    let x0 = max(0, Int(ox)), x1 = min(w, Int(ox + mw)), y0 = max(0, Int(oy)), y1 = min(h, Int(oy + mh))
    for y in y0..<y1 { for x in x0..<x1 {
        let i = (y * w + x) * 4
        if max(px[i], px[i + 1], px[i + 2]) > 120 { m[y * w + x] = true }
    } }
}
for _ in 0..<6 {
    var g = m
    for y in 1..<(h - 1) { for x in 1..<(w - 1) where !m[y * w + x] {
        if m[y * w + x - 1] || m[y * w + x + 1] || m[(y - 1) * w + x] || m[(y + 1) * w + x] { g[y * w + x] = true }
    } }
    m = g
}
if clipX < w { for y in 0..<h { for x in clipX..<w { m[y * w + x] = false } } }

// Normalized blur at a quarter size: card colour and weight blurred together (three box passes, about a Gaussian),
// then colour / weight, so the fill is the smooth local average of the card around each gap.
let q = 8, qw = (w + q - 1) / q, qh = (h + q - 1) / q
var acc = [Double](repeating: 0, count: qw * qh * 4)
for y in 0..<h { for x in 0..<w where !m[y * w + x] {
    let j = ((y / q) * qw + x / q) * 4, i = (y * w + x) * 4
    acc[j] += Double(px[i]); acc[j + 1] += Double(px[i + 1]); acc[j + 2] += Double(px[i + 2]); acc[j + 3] += 1
} }
func boxPass(_ v: inout [Double], _ r: Int, horizontal: Bool) {
    let n = horizontal ? qw : qh, lines = horizontal ? qh : qw
    var out = v
    for l in 0..<lines {
        var sum = [0.0, 0.0, 0.0, 0.0]
        func at(_ k: Int) -> Int { horizontal ? (l * qw + k) * 4 : (k * qw + l) * 4 }
        for k in 0...min(r, n - 1) { for c in 0..<4 { sum[c] += v[at(k) + c] } }   // the window [-r, r] at k = 0
        for k in 0..<n {
            for c in 0..<4 { out[at(k) + c] = sum[c] }
            let add = k + r + 1, sub = k - r
            if add < n { for c in 0..<4 { sum[c] += v[at(add) + c] } }
            if sub >= 0 { for c in 0..<4 { sum[c] -= v[at(sub) + c] } }
        }
    }
    v = out
}
for _ in 0..<3 { boxPass(&acc, 48, horizontal: true); boxPass(&acc, 48, horizontal: false) }

var out = px
for y in 0..<h { for x in 0..<w where m[y * w + x] {
    // bilinear from the quarter-size field
    let fx = max(0, min(Double(qw - 1), (Double(x) + 0.5) / Double(q) - 0.5)), fy = max(0, min(Double(qh - 1), (Double(y) + 0.5) / Double(q) - 0.5))
    let x0 = Int(fx), y0 = Int(fy), x1 = min(qw - 1, x0 + 1), y1 = min(qh - 1, y0 + 1), tx = fx - Double(x0), ty = fy - Double(y0)
    var v = [0.0, 0.0, 0.0, 0.0]
    for c in 0..<4 {
        v[c] = (acc[(y0 * qw + x0) * 4 + c] * (1 - tx) + acc[(y0 * qw + x1) * 4 + c] * tx) * (1 - ty)
             + (acc[(y1 * qw + x0) * 4 + c] * (1 - tx) + acc[(y1 * qw + x1) * 4 + c] * tx) * ty
    }
    let i = (y * w + x) * 4
    if v[3] > 1e-6 { for c in 0..<3 { out[i + c] = UInt8(max(0, min(255, (v[c] / v[3]).rounded()))) } }
    out[i + 3] = 255
} }
let img = out.withUnsafeMutableBytes { p in
    CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.makeImage()!
}
let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[7]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(d, img, nil); CGImageDestinationFinalize(d)
var n = 0; for v in m where v { n += 1 }
print("filled \(n) px of \(w * h)")
