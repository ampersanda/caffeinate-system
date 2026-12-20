import AppKit

/// The direct download is a disk image that says "Double-click the icon below"
/// (scripts/dmg.py): opened from there, the app puts itself in Applications
/// over the old copy, opens that one and quits.
enum Installer {
    private static let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "the app"

    /// Only from a read-only volume: the disk image, or the read-only place
    /// macOS runs a downloaded app from (app translocation).
    static var needed: Bool {
        (try? Bundle.main.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == true
    }

    static func run() async {
        quitOthers()
        // the second for an account that may not write to /Applications
        let folders = [URL(fileURLWithPath: "/Applications"),
                       FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")]
        guard let app = folders.lazy.compactMap(install).first else { return failed() }
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true  // not this one, brought forward
        do {
            _ = try await NSWorkspace.shared.openApplication(at: app, configuration: config)
            NSApp.terminate(nil)
        } catch {
            failed()
        }
    }

    /// Copied beside the old one first, then swapped in, so a copy that fails
    /// leaves the old one working.
    private static func install(in folder: URL) -> URL? {
        let fm = FileManager.default
        let app = folder.appendingPathComponent(Bundle.main.bundleURL.lastPathComponent)
        let new = folder.appendingPathComponent(".\(UUID().uuidString).app")
        defer { try? fm.removeItem(at: new) }
        do {
            try fm.createDirectory(at: folder, withIntermediateDirectories: true)
            // without the download's quarantine: macOS has checked this app
            // already, and would run the copy from a read-only place again
            let ditto = try Process.run(URL(fileURLWithPath: "/usr/bin/ditto"), arguments: ["--noqtn", Bundle.main.bundlePath, new.path])
            ditto.waitUntilExit()
            guard ditto.terminationStatus == 0 else { return nil }
            if fm.fileExists(atPath: app.path) {
                _ = try fm.replaceItemAt(app, withItemAt: new, options: .usingNewMetadataOnly)
            } else {
                try fm.moveItem(at: new, to: app)
            }
            return app
        } catch {
            NSLog("install in %@: %@", folder.path, "\(error)")
            return nil
        }
    }

    /// The old version, waiting in the menu bar.
    private static func quitOthers() {
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0 != .current }
        others.forEach { $0.terminate() }
        let end = Date() + 5
        while others.contains(where: { !$0.isTerminated }), Date() < end {
            RunLoop.current.run(until: Date() + 0.05)
        }
        others.filter { !$0.isTerminated }.forEach { $0.forceTerminate() }
    }

    private static func failed() {
        let a = NSAlert()
        a.messageText = "Couldn't install \(name)"
        a.informativeText = "Drag \(name) from the disk image into your Applications folder, then open the copy there"
        NSApp.activate(ignoringOtherApps: true)
        a.runModal()
        NSApp.terminate(nil)
    }
}
