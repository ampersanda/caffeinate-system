import AppKit

/// Status item and the `caffeinate` process. UIKit offers neither on the Mac.
final class MenuBar: NSObject, MenuBarPlugin, NSMenuDelegate {
    // lazy: the installer run shows no icon
    private lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem(title: "Caffeinate", action: #selector(toggle), keyEquivalent: "")
    /// "Caffeinated for 5 min", under the toggle while on.
    private let durationItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private var startedAt = Date.now
    private var showAbout: () -> Void = {}
    private var caffeinate: Process? {
        didSet { refresh() }
    }

    func start(showAbout: @escaping () -> Void) {
        if Installer.needed {
            Task { await Installer.run() }
            return
        }
        self.showAbout = showAbout

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(toggleItem)
        menu.addItem(durationItem)
        menu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        menu.addItem(withTitle: "About", action: #selector(about), keyEquivalent: "")
        menu.addItem(withTitle: "Quit", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        refresh()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let elapsed = max(0, Date.now.timeIntervalSince(startedAt))
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .short
        formatter.allowedUnits = elapsed < 60 ? [.second] : [.day, .hour, .minute]
        durationItem.title = "Caffeinated for \(formatter.string(from: elapsed) ?? "")"
    }

    func closeLaunchWindow() {
        NotificationCenter.default.addObserver(
            self, selector: #selector(launchWindowDidUpdate), name: NSWindow.didUpdateNotification, object: nil
        )
    }

    /// Posted before the window is first drawn, so it never flashes.
    @objc private func launchWindowDidUpdate(_ notification: Notification) {
        guard let window = notification.object as? NSWindow, window.level == .normal else { return }
        NotificationCenter.default.removeObserver(self, name: NSWindow.didUpdateNotification, object: nil)
        window.alphaValue = 0
        // Catalyst is still putting it on screen here. Close it right after.
        Task { window.close() }
    }

    @objc private func toggle() {
        if let caffeinate {
            self.caffeinate = nil
            caffeinate.terminate()
            return
        }

        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/caffeinate")
        // -w ends caffeinate with this app, even after a crash or force quit.
        process.arguments = ["-dis", "-w", String(ProcessInfo.processInfo.processIdentifier)]
        // Something else may kill it (`killall caffeinate`); show that as off.
        process.terminationHandler = { @Sendable [weak self] ended in
            let pid = ended.processIdentifier
            Task { @MainActor in
                guard let self, self.caffeinate?.processIdentifier == pid else { return }
                self.caffeinate = nil
            }
        }
        do {
            try process.run()
            startedAt = .now
            caffeinate = process
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            NSAlert(error: error).runModal()
        }
    }

    @objc private func checkForUpdates() {
        Task {
            let alert: NSAlert
            var download: URL?
            do {
                let current = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
                let latest = try await Release.latest()
                alert = NSAlert()
                if latest.isNewer(than: current) {
                    alert.messageText = "Version \(latest.version) is available"
                    alert.informativeText = "You have \(current)."
                    alert.addButton(withTitle: "Download")
                    alert.addButton(withTitle: "Later")
                    download = latest.page
                } else {
                    alert.messageText = "You are up to date"
                    alert.informativeText = "\(current) is the latest version."
                }
            } catch {
                alert = NSAlert(error: error)
            }
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn, let download {
                NSWorkspace.shared.open(download)
            }
        }
    }

    @objc private func about() {
        NSApp.activate(ignoringOtherApps: true)
        showAbout()
    }

    @objc private func quit() {
        caffeinate?.terminate()
        NSApp.terminate(nil)
    }

    private func refresh() {
        let isOn = caffeinate != nil
        toggleItem.state = isOn ? .on : .off
        durationItem.isHidden = !isOn
        statusItem.button?.image = NSImage(
            systemSymbolName: isOn ? "cup.and.saucer.fill" : "moon.zzz",
            accessibilityDescription: isOn ? "Caffeinate on" : "Caffeinate off"
        )
    }
}
