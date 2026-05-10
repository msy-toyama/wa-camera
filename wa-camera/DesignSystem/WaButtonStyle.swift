//
//  WaButtonStyle.swift
//  和カメラ - ボタンスタイル
//

import SwiftUI

/// 朱地のプライマリボタン
struct WaPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(WaTypography.bodyBold(15))
            .foregroundStyle(WaColor.washi)
            .padding(.horizontal, WaSpacing.l)
            .padding(.vertical, WaSpacing.s)
            .frame(minHeight: 48)
            .background(
                RoundedRectangle(cornerRadius: WaCorner.m, style: .continuous)
                    .fill(configuration.isPressed ? WaColor.shuLight : WaColor.shu)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 透明背景のゴーストボタン
struct WaGhostButtonStyle: ButtonStyle {
    var tint: Color = WaColor.washi
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(WaTypography.body(14))
            .foregroundStyle(tint.opacity(configuration.isPressed ? 0.6 : 1.0))
            .padding(.horizontal, WaSpacing.s)
            .padding(.vertical, WaSpacing.xs)
            .contentShape(Rectangle())
    }
}

/// カメラ画面の上部に並ぶ円形アイコンボタン
struct WaCircleIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(WaColor.washi)
            .frame(width: 40, height: 40)
            .background(
                Circle()
                    .fill(Color.black.opacity(configuration.isPressed ? 0.55 : 0.35))
            )
            .overlay(
                Circle().stroke(WaColor.washi.opacity(0.18), lineWidth: 0.5)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
