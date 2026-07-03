#!/usr/bin/env swift
import AppKit
import CoreGraphics

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    guard let ctx = NSGraphicsContext.current?.cgContext else {
        image.unlockFocus()
        return image
    }

    // --- Background: squircle with dark gradient ---
    let bgRadius = size * 0.225
    let bgPath = CGPath(roundedRect: CGRect(x: 0, y: 0, width: size, height: size),
                        cornerWidth: bgRadius, cornerHeight: bgRadius, transform: nil)
    ctx.addPath(bgPath)
    ctx.clip()

    let bgColors = [CGColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1),
                    CGColor(red: 0.18, green: 0.18, blue: 0.22, alpha: 1)] as CFArray
    let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                             colors: bgColors, locations: [0, 1])!
    ctx.drawLinearGradient(bgGrad,
                            start: CGPoint(x: size * 0.5, y: size),
                            end: CGPoint(x: size * 0.5, y: 0),
                            options: [])

    // --- Housing ---
    let housingW = size * 0.42
    let housingH = size * 0.70
    let housingX = (size - housingW) / 2
    let housingY = (size - housingH) / 2
    let housingRadius = housingW * 0.32

    // Shadow for housing
    ctx.setShadow(offset: CGSize(width: 0, height: -size * 0.02),
                  blur: size * 0.06,
                  color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.6))

    let housingPath = CGPath(roundedRect: CGRect(x: housingX, y: housingY,
                                                  width: housingW, height: housingH),
                              cornerWidth: housingRadius, cornerHeight: housingRadius,
                              transform: nil)
    ctx.addPath(housingPath)

    let housingColors = [CGColor(red: 0.20, green: 0.20, blue: 0.22, alpha: 1),
                          CGColor(red: 0.28, green: 0.28, blue: 0.32, alpha: 1)] as CFArray
    let housingGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: housingColors, locations: [0, 1])!
    ctx.saveGState()
    ctx.addPath(housingPath)
    ctx.clip()
    ctx.drawLinearGradient(housingGrad,
                            start: CGPoint(x: housingX, y: housingY + housingH),
                            end: CGPoint(x: housingX, y: housingY),
                            options: [])
    ctx.restoreGState()

    // Housing border
    ctx.setShadow(offset: .zero, blur: 0, color: nil)
    ctx.addPath(housingPath)
    ctx.setStrokeColor(CGColor(red: 0.45, green: 0.45, blue: 0.50, alpha: 0.3))
    ctx.setLineWidth(size * 0.008)
    ctx.strokePath()

    // --- Lamps ---
    let lampRadius = housingW * 0.30
    let lampDiameter = lampRadius * 2
    let centerX = size / 2

    // vertical spacing: distribute 3 lamps evenly inside housing
    let totalLampsH = lampDiameter * 3 + lampRadius * 0.8 * 2
    let lampsStartY = housingY + (housingH - totalLampsH) / 2

    let lampConfigs: [(r: CGFloat, g: CGFloat, b: CGFloat)] = [
        (0.95, 0.18, 0.16), // red   — top
        (1.00, 0.60, 0.00), // orange — middle
        (0.16, 0.82, 0.35), // green — bottom
    ]

    for (i, c) in lampConfigs.enumerated() {
        let slotH = lampDiameter + lampRadius * 0.8
        // top lamp = index 0 → highest Y (top of image = larger Y in AppKit)
        let lampCY = lampsStartY + slotH * CGFloat(2 - i) + lampRadius
        let lampCX = centerX

        let lampRect = CGRect(x: lampCX - lampRadius,
                               y: lampCY - lampRadius,
                               width: lampDiameter, height: lampDiameter)

        // Glow
        let glowColor = CGColor(red: c.r, green: c.g, blue: c.b, alpha: 0.55)
        ctx.setShadow(offset: .zero, blur: lampRadius * 1.1, color: glowColor)

        // Lamp fill
        ctx.setFillColor(CGColor(red: c.r, green: c.g, blue: c.b, alpha: 1))
        ctx.fillEllipse(in: lampRect)
        ctx.setShadow(offset: .zero, blur: 0, color: nil)

        // Specular highlight
        let hlRadius = lampRadius * 0.35
        let hlRect = CGRect(x: lampCX - hlRadius * 0.9,
                             y: lampCY + lampRadius * 0.18,
                             width: hlRadius * 1.4, height: hlRadius * 0.8)
        ctx.saveGState()
        ctx.addEllipse(in: lampRect)
        ctx.clip()
        let hlColors = [CGColor(red: 1, green: 1, blue: 1, alpha: 0.55),
                         CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)] as CFArray
        let hlGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                 colors: hlColors, locations: [0, 1])!
        ctx.drawLinearGradient(hlGrad,
                                start: CGPoint(x: lampCX, y: lampCY + lampRadius * 0.65),
                                end: CGPoint(x: lampCX, y: lampCY),
                                options: [])
        ctx.restoreGState()
    }

    image.unlockFocus()
    return image
}

func savePNG(_ image: NSImage, to path: String) {
    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode \(path)\n", stderr)
        return
    }
    do {
        try png.write(to: URL(fileURLWithPath: path))
        print("Saved \(path)")
    } catch {
        fputs("Write error \(path): \(error)\n", stderr)
    }
}

// macOS requires these sizes (points → actual pixel sizes for @1x and @2x)
let specs: [(name: String, points: Int, scale: Int)] = [
    ("icon_16x16",     16,  1),
    ("icon_16x16@2x",  16,  2),
    ("icon_32x32",     32,  1),
    ("icon_32x32@2x",  32,  2),
    ("icon_128x128",   128, 1),
    ("icon_128x128@2x",128, 2),
    ("icon_256x256",   256, 1),
    ("icon_256x256@2x",256, 2),
    ("icon_512x512",   512, 1),
    ("icon_512x512@2x",512, 2),
]

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

for spec in specs {
    let px = spec.points * spec.scale
    let img = drawIcon(size: CGFloat(px))
    let path = "\(outDir)/\(spec.name).png"
    savePNG(img, to: path)
}
