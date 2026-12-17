// Lays live.cjs's see-through frames on the Duo's own screen: plate <capture.png> <587|867> <frames dir> <out prefix> <backdrop.png>
// The capture (a Simulator screenshot, 2853x2007) keeps its status bar, sidebar and buttons; where the page goes, its
// backdrop is drawn again from the two clear strips beside the page (3x: 852 and 2560 px), which run top to bottom.
import AppKit
let a = CommandLine.arguments, W = 2853, H = 2007
let wide = a[2] == "867", pageX = wide ? 0 : 840, pageW = wide ? 2601 : 1761
func load(_ p: String) -> CGImage { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: p)))!.cgImage! }
let sp = CGColorSpace(name: CGColorSpace.sRGB)!
func context() -> CGContext { CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: sp, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! }
let pc = context(); pc.draw(load(a[1]), in: CGRect(x: 0, y: 0, width: W, height: H))
let px = pc.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
let bc = context(); bc.draw(load(a[5]), in: CGRect(x: 0, y: 0, width: W, height: H))      // a capture whose strips are clear
let bx = bc.data!.bindMemory(to: UInt8.self, capacity: W * H * 4)
var L = [[Double]](), R = [[Double]]()
for y in 0..<H { func avg(_ x0: Int) -> [Double] { (0..<3).map { c in (0..<12).reduce(0.0) { $0 + Double(bx[(y * W + x0 + $1) * 4 + c]) } / 12 } }
    L.append(avg(850)); R.append(avg(2556)) }
func soft(_ v: [[Double]]) -> [[Double]] { (0..<H).map { y in (0..<3).map { c in var s = 0.0, n = 0.0
    for k in stride(from: max(0, y - 40), through: min(H - 1, y + 40), by: 4) { s += v[k][c]; n += 1 }; return s / n } } }
let l = soft(L), r = soft(R)
var seed: UInt64 = 9
for y in 0..<H { for x in pageX..<(pageX + pageW) { let t = min(1, max(0, Double(x - 856) / 1704))
    for c in 0..<3 { seed = seed &* 6364136223846793005 &+ 1442695040888963407                      // a trace of noise: no banding
        px[(y * W + x) * 4 + c] = UInt8(min(255, max(0, l[y][c] + (r[y][c] - l[y][c]) * t + Double(seed >> 40 & 255) / 255))) } } }
let plate = pc.makeImage()!
let files = try! FileManager.default.contentsOfDirectory(atPath: a[3]).filter { $0.hasSuffix(".png") }.sorted()
for (i, f) in files.enumerated() { autoreleasepool {
    let c = context(); c.draw(plate, in: CGRect(x: 0, y: 0, width: W, height: H))
    let im = load(a[3] + "/" + f); c.draw(im, in: CGRect(x: pageX, y: H - im.height, width: im.width, height: im.height))
    let d = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.95])!
    try! d.write(to: URL(fileURLWithPath: a[4] + String(format: "-%03d.jpg", i))) } }
print(a[4], files.count)
