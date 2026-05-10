//
//  PurchaseManager.swift
//  和カメラ - StoreKit 2 を使ったサブスクリプション管理 (Phase 5)
//

import Foundation
import StoreKit

@MainActor
@Observable
final class PurchaseManager {

    /// App Store Connect 上の Product ID。
    /// v1.4: 500 円買い切り 1 本に統一。旧サブスク ID はグランドファザリング用に legacy として保持。
    enum ProductID: String, CaseIterable {
        case lifetime = "com.yostfandy.wacamera.pro.lifetime"
    }

    /// 旧 v1.x サブスク購読者を Pro として認め、買い直しを強制しないようにするための legacy ID。
    private static let legacyProductIDs: Set<String> = [
        "com.yostfandy.wacamera.pro.monthly",
        "com.yostfandy.wacamera.pro.yearly"
    ]

    private(set) var products: [Product] = []
    private(set) var purchaseInProgress: Bool = false
    private(set) var lastError: String?

    private var transactionListener: Task<Void, Never>?

    init() {
        transactionListener = listenForTransactions()
    }

    // MARK: - Loading

    func loadProducts() async {
        do {
            let ids = ProductID.allCases.map(\.rawValue)
            products = try await Product.products(for: ids).sorted(by: { $0.price < $1.price })
        } catch {
            lastError = error.localizedDescription
        }
    }

    // MARK: - Purchase

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        purchaseInProgress = true
        defer { purchaseInProgress = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.checkVerified(verification)
                await transaction.finish()
                await refreshSubscriptionState()
                return true
            case .userCancelled:
                return false
            case .pending:
                lastError = String(localized: "決済の確認待ちです")
                return false
            @unknown default:
                return false
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshSubscriptionState()
    }

    // MARK: - State

    /// 全エンタイトルメントから現在の Pro 状態を判定して反映する。
    func refreshSubscriptionState() async {
        var isPro = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                let pid = transaction.productID
                let isCurrent = (ProductID(rawValue: pid) != nil)
                let isLegacy = Self.legacyProductIDs.contains(pid)
                if isCurrent || isLegacy {
                    if let exp = transaction.expirationDate {
                        if exp > Date() { isPro = true }
                    } else {
                        // lifetime 等
                        isPro = true
                    }
                }
            }
        }
        #if DEBUG
        // 実機 Debug ビルドでは Pro 機能テストのため常に解放。
        isPro = true
        #endif
        SubscriptionState.shared.setEntitlement(isPro)
    }

    // MARK: - Listener

    private func listenForTransactions() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await self?.refreshSubscriptionState()
                }
            }
        }
    }

    private nonisolated static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): return value
        case .unverified(_, let error): throw error
        }
    }
}
