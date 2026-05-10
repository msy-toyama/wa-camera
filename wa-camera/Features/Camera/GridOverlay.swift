//
//  GridOverlay.swift
//  和カメラ - 3x3 のガイドグリッド (Phase 4)
//

import SwiftUI

struct GridOverlay: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            let h = proxy.size.height
            Path { p in
                p.move(to: CGPoint(x: w / 3, y: 0));    p.addLine(to: CGPoint(x: w / 3, y: h))
                p.move(to: CGPoint(x: w * 2 / 3, y: 0)); p.addLine(to: CGPoint(x: w * 2 / 3, y: h))
                p.move(to: CGPoint(x: 0, y: h / 3));    p.addLine(to: CGPoint(x: w, y: h / 3))
                p.move(to: CGPoint(x: 0, y: h * 2 / 3)); p.addLine(to: CGPoint(x: w, y: h * 2 / 3))
            }
            .stroke(Color.white.opacity(0.35), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }
}
