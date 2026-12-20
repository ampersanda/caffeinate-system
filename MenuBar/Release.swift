import Foundation

/// The newest GitHub release. Tags are `v1.2.3`.
struct Release: Decodable {
    let version: String

    /// Built here rather than read from the response, so only our own page can open.
    static let page = URL(string: "https://github.com/ampersanda/caffeinate-system/releases/latest")!

    private enum CodingKeys: String, CodingKey {
        case version = "tag_name"
    }

    init(from decoder: any Decoder) throws {
        let tag = try decoder.container(keyedBy: CodingKeys.self).decode(String.self, forKey: .version)
        version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }

    func isNewer(than current: String) -> Bool {
        version.compare(current, options: .numeric) == .orderedDescending
    }

    static func latest() async throws -> Release {
        let url = URL(string: "https://api.github.com/repos/ampersanda/caffeinate-system/releases/latest")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(Release.self, from: data)
    }
}
