import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
let a = CommandLine.arguments
let doc = CGPDFDocument(URL(fileURLWithPath: a[1]) as CFURL)!, page = doc.page(at: 1)!
let box = page.getBoxRect(.mediaBox)
let w = Int(a[3])!, h = Int(a[4])!
print("pdf box", box)
let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
ctx.scaleBy(x: CGFloat(w) / box.width, y: CGFloat(h) / box.height)
ctx.translateBy(x: -box.minX, y: -box.minY)
ctx.drawPDFPage(page)
let img = ctx.makeImage()!
let dst = CGImageDestinationCreateWithURL(URL(fileURLWithPath: a[2]) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dst, img, nil); _ = CGImageDestinationFinalize(dst)
