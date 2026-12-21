import Foundation

/// The email "Report a Bug…" opens. Nothing is sent until the user sends it.
enum BugReport {
    static let address = "lucky@ampersanda.dev"

    static func url(version: String, build: String, isOn: Bool, startsAtLogin: Bool) -> URL {
        let system = ProcessInfo.processInfo.operatingSystemVersionString
        let body = """
            What happened, and what did you expect?


            ---
            App: caffeinate-system \(version) (\(build))
            macOS: \(system)
            Mac: \(model)
            Language: \(Locale.preferredLanguages.first ?? Locale.current.identifier)
            Caffeinated: \(isOn ? "yes" : "no")
            Start at Login: \(startsAtLogin ? "on" : "off")
            """
        var link = URLComponents()
        link.scheme = "mailto"
        link.path = address
        link.queryItems = [
            URLQueryItem(name: "subject", value: "Bug report caffeinate-system \(version) (\(build))"),
            URLQueryItem(name: "body", value: body.replacingOccurrences(of: "\n", with: "\r\n")),
        ]
        return link.url!
    }

    /// Like "Mac16,1".
    private static var model: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        guard size > 0 else { return "unknown" }
        var bytes = [UInt8](repeating: 0, count: size)
        sysctlbyname("hw.model", &bytes, &size, nil, 0)
        return String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
    }
}
