//
//  PaywallView.swift
//  和カメラ - Pro 課金画面 (Phase 5)
//

import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var purchase = PurchaseManager()
    @State private var subscription = SubscriptionState.shared
    @State private var selectedID: String?
    @State private var isWorking = false

    var body: some View {
        ZStack {
            WaTextureBackground(tone: .sumi)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ScrollView {
                    VStack(alignment: .leading, spacing: WaSpacing.l) {
                        hero
                        benefits
                        productList
                        footer
                    }
                    .padding(.horizontal, WaSpacing.l)
                    .padding(.bottom, WaSpacing.xl)
                }
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await purchase.loadProducts()
            if selectedID == nil {
                selectedID = purchase.products.first(where: { $0.id.contains("lifetime") })?.id
                    ?? purchase.products.first?.id
            }
        }
    }

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WaColor.washi)
                    .frame(width: 40, height: 40)
            }
            Spacer()
            Button("復元") {
                Task { await purchase.restore() }
            }
            .font(WaTypography.body(13))
            .foregroundStyle(WaColor.kinari)
        }
        .padding(.horizontal, WaSpacing.m)
        .padding(.top, WaSpacing.s)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: WaSpacing.s) {
            HStack(spacing: 8) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(WaColor.kincha)
                Text("paywall.brand")
                    .font(WaTypography.title(28))
                    .foregroundStyle(WaColor.washi)
                    .tracking(6)
            }
            Text("paywall.headline")
                .font(WaTypography.title(18))
                .foregroundStyle(WaColor.washi)
                .lineSpacing(4)
            Text("paywall.subheadline")
                .font(WaTypography.body(13))
                .foregroundStyle(WaColor.kinari.opacity(0.85))
                .lineSpacing(4)
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WaColor.matcha)
                Text("paywall.onetime.badge")
                    .font(WaTypography.bodyBold(12))
                    .foregroundStyle(WaColor.washi)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                Capsule().fill(Color.black.opacity(0.35))
            )
            .padding(.top, 4)
        }
        .padding(.top, WaSpacing.l)
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: WaSpacing.s) {
            benefit("photo.stack.fill", "paywall.benefit.presets")
            benefit("camera.filters", "paywall.benefit.advanced")
            benefit("textformat", "paywall.benefit.datestamp")
            benefit("rectangle.portrait.on.rectangle.portrait", "paywall.benefit.frames")
            benefit("sparkles", "paywall.benefit.export")
            benefit("hand.raised.slash.fill", "paywall.benefit.noads")
        }
        .padding(WaSpacing.m)
        .background(
            RoundedRectangle(cornerRadius: WaCorner.l, style: .continuous)
                .fill(Color.black.opacity(0.35))
        )
    }

    private func benefit(_ symbol: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: WaSpacing.s) {
            Image(systemName: symbol)
                .font(.system(size: 16))
                .foregroundStyle(WaColor.kincha)
                .frame(width: 24)
            Text(text)
                .font(WaTypography.body(13))
                .foregroundStyle(WaColor.washi)
            Spacer()
        }
    }

    private var productList: some View {
        VStack(spacing: WaSpacing.s) {
            ForEach(purchase.products) { product in
                productRow(product)
            }
            if purchase.products.isEmpty {
                if let err = purchase.lastError {
                    VStack(spacing: WaSpacing.s) {
                        Text("商品情報を取得できませんでした")
                            .font(WaTypography.body(13))
                            .foregroundStyle(WaColor.washi)
                        Text(err)
                            .font(WaTypography.caption(11))
                            .foregroundStyle(WaColor.nezumi)
                            .multilineTextAlignment(.center)
                        Button {
                            Task { await purchase.loadProducts() }
                        } label: {
                            Text("再試行")
                                .font(WaTypography.bodyBold(13))
                                .foregroundStyle(WaColor.washi)
                                .padding(.horizontal, WaSpacing.l)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule().fill(WaColor.shu.opacity(0.7))
                                )
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, WaSpacing.m)
                } else {
                    ProgressView().tint(WaColor.kinari).padding(.vertical, WaSpacing.m)
                }
            }
            Button {
                guard let id = selectedID,
                      let product = purchase.products.first(where: { $0.id == id }) else { return }
                Task {
                    isWorking = true
                    _ = await purchase.purchase(product)
                    isWorking = false
                    if subscription.isPro { dismiss() }
                }
            } label: {
                Group {
                    if isWorking {
                        ProgressView().tint(WaColor.washi)
                    } else {
                        Text("paywall.cta")
                            .font(WaTypography.bodyBold(15))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 52)
            }
            .buttonStyle(WaPrimaryButtonStyle())
            .disabled(selectedID == nil || isWorking)
        }
    }

    private func productRow(_ product: Product) -> some View {
        let selected = product.id == selectedID
        return Button {
            WaHaptics.selection()
            selectedID = product.id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(product.displayName)
                        .font(WaTypography.bodyBold(14))
                        .foregroundStyle(WaColor.washi)
                    Text(product.description)
                        .font(WaTypography.caption(11))
                        .foregroundStyle(WaColor.kinari.opacity(0.7))
                }
                Spacer()
                Text(product.displayPrice)
                    .font(WaTypography.mono(14))
                    .foregroundStyle(WaColor.washi)
            }
            .padding(WaSpacing.m)
            .background(
                RoundedRectangle(cornerRadius: WaCorner.m, style: .continuous)
                    .fill(selected ? WaColor.shu.opacity(0.18) : Color.black.opacity(0.3))
            )
            .overlay(
                RoundedRectangle(cornerRadius: WaCorner.m, style: .continuous)
                    .stroke(selected ? WaColor.shu : WaColor.washi.opacity(0.18),
                            lineWidth: selected ? 1.5 : 0.5)
            )
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("paywall.footer.line1")
            Text("paywall.footer.line2")
        }
        .font(WaTypography.caption(10))
        .foregroundStyle(WaColor.nezumi)
        .padding(.top, WaSpacing.s)
    }
}
