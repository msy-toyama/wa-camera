//
//  SocialShareService.swift
//  和カメラ - SNS 共有 (v1.1)
//
//  v1.1 仕様変更：Instagram / X / LINE のいずれを選んでも iOS 純正
//  UIActivityViewController（シェアシート）を表示する。
//  これにより Instagram の「リール / 投稿 / ストーリーズ / DM」、
//  X の各投稿種別、LINE のトーク・タイムラインなどをユーザーが選択できる。
//

import Foundation
import UIKit

@MainActor
enum SocialShareService {

    enum Service {
        case instagramStories
        case x
        case line
    }

    /// 後方互換のためのインストール判定。常に true を返し（純正シェアシートが
    /// インストール済みアプリだけを列挙する）、UI 側のボタン非活性化判断は不要にする。
    static func isInstalled(_ service: Service) -> Bool { true }

    /// 4 つの SNS ボタン（Instagram / X / LINE / その他）すべてが共通で呼ぶ。
    /// iOS 純正シェアシートを表示し、ユーザーに共有先・投稿種別を選ばせる。
    static func shareToInstagramStories(_ image: UIImage,
                                        from presenter: UIViewController?) {
        fallbackShare(image, from: presenter)
    }

    static func shareToX(_ image: UIImage, from presenter: UIViewController?) {
        fallbackShare(image, from: presenter)
    }

    static func shareToLINE(_ image: UIImage, from presenter: UIViewController?) {
        fallbackShare(image, from: presenter)
    }

    /// 純正 ShareSheet（UIActivityViewController）を提示する。
    static func fallbackShare(_ image: UIImage, from presenter: UIViewController?) {
        presentShareSheet(items: [image], from: presenter)
    }

    private static func presentShareSheet(items: [Any], from presenter: UIViewController?) {
        let av = UIActivityViewController(activityItems: items, applicationActivities: nil)
        let target = presenter ?? topMostViewController()
        guard let target else { return }
        // iPad popover 対応
        if let pop = av.popoverPresentationController {
            pop.sourceView = target.view
            pop.sourceRect = CGRect(x: target.view.bounds.midX,
                                    y: target.view.bounds.midY,
                                    width: 0, height: 0)
            pop.permittedArrowDirections = []
        }
        target.present(av, animated: true)
    }

    /// 現在画面に表示中の最前面ビューコントローラを返す。
    static func topMostViewController() -> UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        var top = root
        while let presented = top?.presentedViewController {
            top = presented
        }
        return top
    }
}
