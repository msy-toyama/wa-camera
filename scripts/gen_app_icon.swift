#!/usr/bin/env swift
//
//  gen_app_icon.swift
//  和カメラ - AppIcon 生成（1024×1024 PNG, レンズ風）
//
//  使い方:
//    swift scripts/gen_app_icon.swift
//

import AppKit
import CoreGraphics
import Foundation

let size = CGSize(width: 1024, height: 1024)
let outURL = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("wa-camera/Assets.xcassets/AppIcon.appiconset/icon-1024.png")

let cs = CGColorSpaceCreateDeviceRGB()
guard let cg = CGContext(data: nil,
                         width: Int(size.width), height: Int(size.height),
                         bitsPerComponent: 8, bytesPerRow: 0,
                         space: cs,
                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
    fatalError("CGContext failed")
}

let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)

// 1. 朱→深朱の放射グラデ背景
let bgColors = [
    CGColor(red: 0.96, green: 0.40, blue: 0.22, alpha: 1.0),
    CGColor(red: 0.78, green: 0.18, blue: 0.10, alpha: 1.0)
] as CFArray
let bgGradient = CGGradient(colorsSpace: cs, colors: bgColors, locations: [0, 1])!
cg.drawRadialGradient(bgGradient,
                      startCenter: center, startRadius: 0,
                      endCenter: center, endRadius: size.width * 0.78,
                      options: [])

// 2. 外側白いリング（レンズの鏡銅）
let outerR = size.width * 0.40
cg.setFillColor(CGColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 1.0))
cg.fillEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR,
                          width: outerR * 2, height: outerR * 2))

// 3. 細い金茶色リング（鏡胴の縁取り）
cg.setStrokeColor(CGColor(red: 0.78, green: 0.55, blue: 0.20, alpha: 0.85))
cg.setLineWidth(size.width * 0.014)
cg.strokeEllipse(in: CGRect(x: center.x - outerR, y: center.y - outerR,
                            width: outerR * 2, height: outerR * 2))

// 4. 同心円レンズリング 3 重（外→内に深くなる黒）
let ringWidths: [CGFloat] = [0.36, 0.30, 0.24]
let ringAlphas: [CGFloat] = [0.40, 0.65, 0.90]
for (i, w) in ringWidths.enumerated() {
    let r = size.width * w
    cg.setFillColor(CGColor(red: 0.06, green: 0.06, blue: 0.07, alpha: ringAlphas[i]))
    cg.fillEllipse(in: CGRect(x: center.x - r, y: center.y - r,
                              width: r * 2, height: r * 2))
    cg.setStrokeColor(CGColor(red: 1.0, green: 0.95, blue: 0.85, alpha: 0.18))
    cg.setLineWidth(size.width * 0.005)
    cg.strokeEllipse(in: CGRect(x: center.x - r, y: center.y - r,
                                width: r * 2, height: r * 2))
}

// 5. 中心の瞳孔
let pupilR = size.width * 0.18
cg.setFillColor(CGColor(red: 0.02, green: 0.02, blue: 0.03, alpha: 1.0))
cg.fillEllipse(in: CGRect(x: center.x - pupilR, y: center.y - pupilR,
                          width: pupilR * 2, height: pupilR * 2))

// 6. レンズコーティング（左上の青白いハイライト）
let highlightR = size.width * 0.12
let highlightCenter = CGPoint(x: center.x - size.width * 0.06,
                               y: center.y + size.width * 0.06)
let hlColors = [
    CGColor(red: 0.55, green: 0.78, blue: 1.0, alpha: 0.65),
    CGColor(red: 0.55, green: 0.78, blue: 1.0, alpha: 0.0)
] as CFArray
let hlGradient = CGGradient(colorsSpace: cs, colors: hlColors, locations: [0, 1])!
cg.saveGState()
cg.addEllipse(in: CGRect(x: center.x - pupilR * 1.05,
                         y: center.y - pupilR * 1.05,
                         width: pupilR * 2.1, height: pupilR * 2.1))
cg.clip()
cg.drawRadialGradient(hlGradient,
                      startCenter: highlightCenter, startRadius: 0,
                      endCenter: highlightCenter, endRadius: highlightR,
                      options: [])
cg.restoreGState()

// 7. 白い光点
let dotR = size.width * 0.018
cg.setFillColor(CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.95))
cg.fillEllipse(in: CGRect(x: highlightCenter.x - dotR,
                          y: highlightCenter.y - dotR,
                          width: dotR * 2, height: dotR * 2))

// 8. PNG 書き出し
guard let cgImage = cg.makeImage() else { fatalError("makeImage failed") }
let rep = NSBitmapImageRep(cgImage: cgImage)
guard let png = rep.representation(using: .png, properties: [:]) else {
    fatalError("PNG repr failed")
}
try? FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(),
                                         withIntermediateDirectories: true)
try png.write(to: outURL)
print("✅ AppIcon (lens) generated: \(outURL.path)")
