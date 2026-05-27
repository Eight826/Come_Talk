import GoogleSignIn
import UIKit

// AppDelegate.swift 載入時即初始化 Firebase，早於 GoogleUtilities swizzler 探測。
private let _firebaseLaunchHook: Void = {
    FirebaseBootstrap.configureIfNeeded()
}()

final class AppDelegate: NSObject, UIApplicationDelegate {
    override init() {
        super.init()
        // 盡早在 App 生命週期最前面完成 Firebase 初始化，避免 I-COR000003 警告。
        FirebaseBootstrap.configureIfNeeded()
    }

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        FirebaseBootstrap.configureIfNeeded()
        return true
    }

    func application(
        _ app: UIApplication,
        open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        GIDSignIn.sharedInstance.handle(url)
    }
}
