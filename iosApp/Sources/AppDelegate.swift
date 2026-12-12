import UIKit
import UserNotifications
import TomatoKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    static let host = IOSHost()
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        IOSHost.applyPendingRestore()
        UNUserNotificationCenter.current().delegate = self
        RootKt.bootstrap(platform: Self.host)
        return true
    }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([])
    }
}
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private let host = AppDelegate.host
    func sceneDidBecomeActive(_ scene: UIScene) {
        RootKt.refreshActivity()
        #if targetEnvironment(simulator)
        if #available(iOS 17.0, *) { IslandSmoke.run() }
        #endif
    }
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = RootKt.mainController(platform: host)
        self.window = window
        window.makeKeyAndVisible()
    }
}
