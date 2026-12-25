#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate-icon.swift <output-iconset-dir>\n", stderr)
    exit(1)
}

let iconsetURL = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16), ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32), ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128), ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256), ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512), ("icon_512x512@2x.png", 1024)
]

func renderIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { fatalError("CGContext failed") }

    let pad = s * 0.095
    let rect = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let r = rect.width * 0.225
    let bgPath = CGPath(roundedRect: rect, cornerWidth: r, cornerHeight: r, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.015), blur: s * 0.035, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.45))
    ctx.addPath(bgPath)
    ctx.setFillColor(CGColor(red: 0.043, green: 0.055, blue: 0.082, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    let bgColors = [
        CGColor(red: 0.082, green: 0.125, blue: 0.145, alpha: 1),
        CGColor(red: 0.032, green: 0.048, blue: 0.066, alpha: 1)
    ] as CFArray
    if let g = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 1]) {
        ctx.drawLinearGradient(g, start: CGPoint(x: s * 0.5, y: rect.maxY), end: CGPoint(x: s * 0.5, y: rect.minY), options: [])
    }

    let center = CGPoint(x: s * 0.5, y: s * 0.5)
    let glowColors = [
        CGColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 0.30),
        CGColor(red: 0, green: 0.898, blue: 1, alpha: 0.0)
    ] as CFArray
    if let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0, 1]) {
        ctx.drawRadialGradient(glow, startCenter: center, startRadius: 0, endCenter: center, endRadius: rect.width * 0.50, options: [])
    }

    // Shield silhouette + inward compression chevron
    let shield = CGMutablePath()
    let topY = rect.minY + rect.height * 0.80
    let midY = rect.minY + rect.height * 0.44
    let botY = rect.minY + rect.height * 0.16
    let leftX = rect.minX + rect.width * 0.22
    let rightX = rect.maxX - rect.width * 0.22
    shield.move(to: CGPoint(x: rect.midX, y: topY))
    shield.addLine(to: CGPoint(x: rightX, y: topY - rect.height * 0.10))
    shield.addLine(to: CGPoint(x: rightX, y: midY))
    shield.addQuadCurve(to: CGPoint(x: rect.midX, y: botY), control: CGPoint(x: rightX, y: botY + rect.height * 0.08))
    shield.addQuadCurve(to: CGPoint(x: leftX, y: midY), control: CGPoint(x: leftX, y: botY + rect.height * 0.08))
    shield.addLine(to: CGPoint(x: leftX, y: topY - rect.height * 0.10))
    shield.closeSubpath()

    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: s * 0.05, color: CGColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 0.75))
    ctx.addPath(shield)
    ctx.setFillColor(CGColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 0.18))
    ctx.fillPath()
    ctx.addPath(shield)
    ctx.setStrokeColor(CGColor(red: 0.063, green: 0.725, blue: 0.506, alpha: 1))
    ctx.setLineWidth(max(1.5, rect.width * 0.05))
    ctx.setLineJoin(.round)
    ctx.strokePath()
    ctx.restoreGState()

    // Crisp checkmark inside shield
    ctx.saveGState()
    ctx.setStrokeColor(CGColor(red: 0.0, green: 0.898, blue: 1.0, alpha: 1))
    ctx.setLineWidth(max(1.6, rect.width * 0.06))
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.move(to: CGPoint(x: rect.minX + rect.width * 0.37, y: rect.minY + rect.height * 0.49))
    ctx.addLine(to: CGPoint(x: rect.minX + rect.width * 0.47, y: rect.minY + rect.height * 0.39))
    ctx.addLine(to: CGPoint(x: rect.minX + rect.width * 0.65, y: rect.minY + rect.height * 0.59))
    ctx.strokePath()
    ctx.restoreGState()

    ctx.addPath(bgPath)
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.14))
    ctx.strokePath()
    ctx.restoreGState()

    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

for (name, pixels) in specs {
    try renderIcon(size: pixels).write(to: iconsetURL.appendingPathComponent(name))
}
