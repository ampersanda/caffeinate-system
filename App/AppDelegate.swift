import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    private(set) var menuBar: (any MenuBarPlugin)?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        guard
            let url = Bundle.main.builtInPlugInsURL?.appending(path: "MenuBar.bundle"),
            let plugin = Bundle(url: url)?.principalClass as? NSObject.Type,
            let menuBar = plugin.init() as? any MenuBarPlugin
        else { fatalError("MenuBar.bundle is missing from the app") }

        menuBar.start { AboutSceneDelegate.show() }
        self.menuBar = menuBar
        return true
    }
}
