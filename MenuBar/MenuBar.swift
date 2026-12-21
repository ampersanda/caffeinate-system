import AppKit
import ServiceManagement

/// Status item and the `caffeinate` process. UIKit offers neither on the Mac.
final class MenuBar: NSObject, MenuBarPlugin, NSMenuDelegate {
    // lazy: the installer run shows no icon
    private lazy var statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let toggleItem = NSMenuItem(title: "Caffeinate", action: #selector(toggle), keyEquivalent: "")
    /// "Caffeinated for 5 min", under the toggle while on.
    private let durationItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleLogin), keyEquivalent: "")
    private let updateItem = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
    private var startedAt = Date.now
    private var isUpdated = false
    private static let lastVersion = "lastVersion"
    private static let startOff = "--off"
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
        menu.addItem(loginItem)
        menu.addItem(updateItem)
        menu.addItem(withTitle: "Leave a Tip", action: #selector(tip), keyEquivalent: "")
        menu.addItem(withTitle: "Report a Bug…", action: #selector(reportBug), keyEquivalent: "")
        menu.addItem(withTitle: "About", action: #selector(about), keyEquivalent: "")
        menu.addItem(withTitle: "Quit", action: #selector(quit), keyEquivalent: "q")
        for item in menu.items { item.target = self }
        statusItem.menu = menu
        refresh()
        // on at launch, unless an update that found the switch off reopened the app
        if !CommandLine.arguments.contains(Self.startOff) { toggle() }
        noteVersion()
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Start at Login is turned on at the first launch only, so turning it off
    /// lasts. A later launch with a newer version says so.
    private func noteVersion() {
        let last = UserDefaults.standard.string(forKey: Self.lastVersion)
        UserDefaults.standard.set(version, forKey: Self.lastVersion)
        guard let last else {
            do { try SMAppService.mainApp.register() } catch { NSLog("start at login: %@", "\(error)") }
            return
        }
        isUpdated = version.compare(last, options: .numeric) == .orderedDescending
    }

    private func showUpdated() {
        let alert = NSAlert()
        alert.messageText = "caffeinate-system is updated"
        alert.informativeText = "You now have version \(version)"
        show(alert)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        // read each time: System Settings can change this too
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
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
        Task {
            window.close()
            // not earlier: an alert open while this window appears is closed with it
            if isUpdated { showUpdated() }
        }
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

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            // turned off in System Settings, and only that can turn it on again
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try service.register()
            }
        } catch {
            show(NSAlert(error: error))
        }
    }

    @objc private func checkForUpdates() {
        Task {
            let current = version
            let alert = NSAlert()
            do {
                let latest = try await Release.latest()
                guard latest.isNewer(than: current) else {
                    alert.messageText = "You are up to date"
                    alert.informativeText = "\(current) is the latest version"
                    show(alert)
                    return
                }
                alert.messageText = "Version \(latest.version) is available"
                alert.informativeText = "You have \(current). The app reopens after updating."
                alert.addButton(withTitle: "Update")
                alert.addButton(withTitle: "Later")
                if show(alert) == .alertFirstButtonReturn { await update(from: current) }
            } catch {
                show(NSAlert(error: error))
            }
        }
    }

    private func update(from current: String) async {
        updateItem.title = "Updating…"
        updateItem.action = nil  // greys the item out
        defer {
            updateItem.title = "Check for Updates…"
            updateItem.action = #selector(checkForUpdates)
        }
        do {
            let app = Bundle.main.bundleURL
            try await Updater.update(app, from: current)
            let config = NSWorkspace.OpenConfiguration()
            config.createsNewApplicationInstance = true  // not this one, brought forward
            config.arguments = caffeinate == nil ? [Self.startOff] : []
            _ = try await NSWorkspace.shared.openApplication(at: app, configuration: config)
            quit()
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't update"
            alert.informativeText = error.localizedDescription
            alert.addButton(withTitle: "Open Download Page")
            alert.addButton(withTitle: "Cancel")
            if show(alert) == .alertFirstButtonReturn { NSWorkspace.shared.open(Release.page) }
        }
    }

    @discardableResult private func show(_ alert: NSAlert) -> NSApplication.ModalResponse {
        NSApp.activate(ignoringOtherApps: true)
        return alert.runModal()
    }

    @objc private func tip() {
        NSWorkspace.shared.open(URL(string: "https://caffeinate.ampersanda.dev/#tip")!)
    }

    @objc private func reportBug() {
        let url = BugReport.url(
            version: version,
            build: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0",
            isOn: caffeinate != nil,
            startsAtLogin: SMAppService.mainApp.status == .enabled
        )
        if NSWorkspace.shared.urlForApplication(toOpen: url) != nil {
            NSWorkspace.shared.open(url)
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(BugReport.address, forType: .string)
        let alert = NSAlert()
        alert.messageText = "No mail app found"
        alert.informativeText = "The address \(BugReport.address) is copied"
        show(alert)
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
