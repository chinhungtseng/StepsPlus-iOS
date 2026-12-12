import UIKit

@MainActor
final class GaitFitAppDelegate: NSObject, UIApplicationDelegate {
    nonisolated deinit {}

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: nil,
            sessionRole: connectingSceneSession.role
        )
        configuration.delegateClass = GaitFitSceneDelegate.self
        return configuration
    }
}

@MainActor
final class GaitFitSceneDelegate: NSObject, UIWindowSceneDelegate {
    nonisolated deinit {}

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        if let shortcutItem = connectionOptions.shortcutItem {
            QuickActionRouter.shared.handle(shortcutItem: shortcutItem)
        }
    }

    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let handled = QuickActionRouter.shared.handle(shortcutItem: shortcutItem)
        completionHandler(handled)
    }
}
