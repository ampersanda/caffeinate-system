import Foundation
import Security

/// Downloads the latest disk image and swaps the app inside it over this one.
nonisolated enum Updater {
    enum Failure: LocalizedError {
        case command(String)
        case signature(OSStatus)
        case notNewer(String)

        var errorDescription: String? {
            switch self {
            case .command(let name): "\(name) failed"
            case .signature(let status): "The download isn't signed by the developer (\(status))"
            case .notNewer(let version): "The download is version \(version), which isn't newer"
            }
        }
    }

    private static let image = URL(string: "https://github.com/ampersanda/caffeinate-system/releases/latest/download/caffeinate-system.dmg")!
    private static let signer = """
        anchor apple generic and identifier "dev.ampersanda.caffeinate-system" \
        and certificate leaf[subject.OU] = "ZLF6GH7D4V"
        """

    @concurrent static func update(_ app: URL, from current: String) async throws {
        let fm = FileManager.default
        let folder = fm.temporaryDirectory.appending(path: UUID().uuidString)
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: folder) }

        let (download, response) = try await URLSession.shared.download(from: image)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let dmg = folder.appending(path: "update.dmg")
        try fm.moveItem(at: download, to: dmg)

        let volume = folder.appending(path: "volume")
        try run("/usr/bin/hdiutil", "attach", dmg.path, "-nobrowse", "-readonly", "-mountpoint", volume.path)
        defer { try? run("/usr/bin/hdiutil", "detach", volume.path, "-force") }

        let new = volume.appending(path: "caffeinate-system.app")
        try verify(new)
        let info = NSDictionary(contentsOf: new.appending(path: "Contents/Info.plist"))
        let version = info?["CFBundleShortVersionString"] as? String ?? "0"
        guard version.compare(current, options: .numeric) == .orderedDescending else { throw Failure.notNewer(version) }
        try Installer.replace(app, with: new)
    }

    /// An intact app, signed with our Developer ID, or nothing gets replaced.
    static func verify(_ app: URL) throws {
        var code: SecStaticCode?
        var requirement: SecRequirement?
        var status = SecStaticCodeCreateWithPath(app as CFURL, [], &code)
        if status == errSecSuccess { status = SecRequirementCreateWithString(signer as CFString, [], &requirement) }
        guard status == errSecSuccess, let code, let requirement else { throw Failure.signature(status) }
        let flags = SecCSFlags(rawValue: kSecCSCheckAllArchitectures | kSecCSCheckNestedCode | kSecCSStrictValidate)
        status = SecStaticCodeCheckValidity(code, flags, requirement)
        guard status == errSecSuccess else { throw Failure.signature(status) }
    }

    static func run(_ tool: String, _ arguments: String...) throws {
        let process = Process()
        process.executableURL = URL(filePath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Failure.command(URL(filePath: tool).lastPathComponent) }
    }
}
