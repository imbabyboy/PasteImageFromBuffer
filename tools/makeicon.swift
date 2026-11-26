// Рисует иконку приложения 1024×1024: swift makeicon.swift out.png
import AppKit

let S: CGFloat = 1024
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
func c(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: a)
}
func rr(_ r: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: rad, cornerHeight: rad, transform: nil) }
func grad(_ path: CGPath, _ top: CGColor, _ bottom: CGColor, _ r: CGRect) {
    ctx.saveGState(); ctx.addPath(path); ctx.clip()
    let g = CGGradient(colorsSpace: cs, colors: [top, bottom] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(g, start: CGPoint(x: r.midX, y: r.maxY), end: CGPoint(x: r.midX, y: r.minY), options: [])
    ctx.restoreGState()
}

// Подложка (сетка иконок macOS: 824 из 1024)
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: c(0x000000, 0.30))
ctx.addPath(rr(body, 185)); ctx.setFillColor(c(0x4F6BFF)); ctx.fillPath()
ctx.restoreGState()
grad(rr(body, 185), c(0x6FB6FF), c(0x4B3FD9), body)

// Планшет буфера обмена
let board = CGRect(x: 282, y: 185, width: 460, height: 580)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: c(0x10124A, 0.35))
ctx.addPath(rr(board, 64)); ctx.setFillColor(c(0xFFFFFF)); ctx.fillPath()
ctx.restoreGState()

// Картинка на планшете
let pic = CGRect(x: 332, y: 245, width: 360, height: 400)
let picPath = rr(pic, 34)
grad(picPath, c(0xCFE6FF), c(0xEAF3FF), pic)
ctx.saveGState(); ctx.addPath(picPath); ctx.clip()
let far = CGMutablePath()
far.move(to: CGPoint(x: 332, y: 245)); far.addLine(to: CGPoint(x: 332, y: 380))
far.addLine(to: CGPoint(x: 470, y: 520)); far.addLine(to: CGPoint(x: 600, y: 400))
far.addLine(to: CGPoint(x: 692, y: 470)); far.addLine(to: CGPoint(x: 692, y: 245)); far.closeSubpath()
grad(far, c(0x7FA8FF), c(0x5B6CF0), pic)
let near = CGMutablePath()
near.move(to: CGPoint(x: 332, y: 245)); near.addLine(to: CGPoint(x: 332, y: 300))
near.addLine(to: CGPoint(x: 430, y: 390)); near.addLine(to: CGPoint(x: 540, y: 300))
near.addLine(to: CGPoint(x: 610, y: 350)); near.addLine(to: CGPoint(x: 692, y: 290))
near.addLine(to: CGPoint(x: 692, y: 245)); near.closeSubpath()
grad(near, c(0x4C55E0), c(0x3A2FB8), pic)
ctx.restoreGState()
ctx.setFillColor(c(0xFFC53D)); ctx.fillEllipse(in: CGRect(x: 585, y: 520, width: 78, height: 78))

// Зажим
let clip = CGRect(x: 407, y: 710, width: 210, height: 100)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 14, color: c(0x10124A, 0.35))
ctx.addPath(rr(clip, 34)); ctx.setFillColor(c(0x26306E)); ctx.fillPath()
ctx.restoreGState()
ctx.setFillColor(c(0x6FB6FF)); ctx.fillEllipse(in: CGRect(x: 494, y: 772, width: 36, height: 36))

let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
