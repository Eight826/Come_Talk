import UIKit

// AppDelegate.swift 載入時即初始化 Firebase，早於 GoogleUtilities swizzler 探測。
private let _firebaseLaunchHook: Void = {
    FirebaseBootstrap.configureIfNeeded()
}()

final class AppDelegate: NSObject, UIApplicationDelegate {}
