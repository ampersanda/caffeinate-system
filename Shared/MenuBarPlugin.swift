import Foundation

/// The seam between the UIKit app and the AppKit bundle. Compiled into both.
@objc(MenuBarPlugin) protocol MenuBarPlugin: NSObjectProtocol {
    func start(showAbout: @escaping () -> Void)

    /// Closes the window Catalyst is about to open. Destroying its scene session does nothing.
    func closeLaunchWindow()
}
