//
//  UIApplication+RootViewController.swift
//  Come_Talk
//

import UIKit

extension UIApplication {
    var topViewController: UIViewController? {
        guard let root = connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .rootViewController else {
            return nil
        }
        return Self.topViewController(from: root)
    }

    private static func topViewController(from base: UIViewController) -> UIViewController {
        if let navigation = base as? UINavigationController,
           let visible = navigation.visibleViewController {
            return topViewController(from: visible)
        }
        if let tab = base as? UITabBarController,
           let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        if let presented = base.presentedViewController {
            return topViewController(from: presented)
        }
        return base
    }
}
