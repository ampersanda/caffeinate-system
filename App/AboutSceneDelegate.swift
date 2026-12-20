import UIKit

final class AboutSceneDelegate: UIResponder, UIWindowSceneDelegate {
    private static let activityType = "dev.ampersanda.caffeinate-system.about"

    var window: UIWindow?

    static func show() {
        let open = UIApplication.shared.connectedScenes.first { ($0.delegate as? Self)?.window != nil }
        UIApplication.shared.requestSceneSessionActivation(
            open?.session,
            userActivity: NSUserActivity(activityType: activityType),
            options: nil
        )
    }

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }

        // Catalyst opens a window at launch (or restores one). Only About may have one.
        guard options.userActivities.contains(where: { $0.activityType == Self.activityType }) else {
            (UIApplication.shared.delegate as? AppDelegate)?.menuBar?.closeLaunchWindow()
            return
        }

        let size = CGSize(width: 320, height: 360)
        scene.title = "About"
        scene.sizeRestrictions?.minimumSize = size
        scene.sizeRestrictions?.maximumSize = size

        let window = UIWindow(windowScene: scene)
        window.rootViewController = AboutViewController()
        window.makeKeyAndVisible()
        self.window = window
    }
}
