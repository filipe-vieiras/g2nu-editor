// Gera Resources/AppIcon-1024.png a partir da arte original: recorta o fundo fora
// da moldura arredondada e encaixa na grade de ícones do macOS (824 px em 1024).
// Uso: swiftc -O Tools/make_icon.swift -o /tmp/make_icon && /tmp/make_icon Resources/AppIcon-original.png Resources/AppIcon-1024.png
// Depois: Tools/make_icns.sh
import AppKit
let args = CommandLine.arguments
let src = NSImage(contentsOfFile: args[1])!
var r = NSRect(origin: .zero, size: src.size)
let cg = src.cgImage(forProposedRect: &r, context: nil, hints: nil)!
let W = 1024.0, body = 824.0, inset = (W - body) / 2
// Moldura medida na imagem original (coordenadas com origem no topo).
let frame = CGRect(x: 67.5, y: 68.5, width: 1110, height: 1122)
let radiusSrc = 268.0
let ctx = CGContext(data: nil, width: Int(W), height: Int(W), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let dest = CGRect(x: inset, y: inset, width: body, height: body)
let radius = radiusSrc * body / frame.width
let path = CGPath(roundedRect: dest, cornerWidth: radius, cornerHeight: radius, transform: nil)
// Sombra suave, como os ícones do macOS.
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: CGColor(gray: 0, alpha: 0.45))
ctx.addPath(path); ctx.setFillColor(CGColor(gray: 0.1, alpha: 1)); ctx.fillPath()
ctx.restoreGState()
// Imagem recortada pela moldura.
ctx.addPath(path); ctx.clip()
let sx = body / frame.width, sy = body / frame.height
let imgW = Double(cg.width) * sx, imgH = Double(cg.height) * sy
// CoreGraphics tem origem embaixo: converte o topo da moldura.
let originX = dest.minX - frame.minX * sx
let originY = dest.minY - (Double(cg.height) - frame.maxY) * sy
ctx.interpolationQuality = .high
ctx.draw(cg, in: CGRect(x: originX, y: originY, width: imgW, height: imgH))
let out = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! out.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[2]))
