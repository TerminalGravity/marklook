import Foundation

/// Optional settings read from `~/.config/marklook/config.json`:
/// `{"jiraBaseURL": "https://example.atlassian.net", "people": {"<accountId>": "Name"}}`
public struct Config: Decodable {
    public var jiraBaseURL: String?
    public var people: [String: String]

    public init(jiraBaseURL: String? = nil, people: [String: String] = [:]) {
        self.jiraBaseURL = jiraBaseURL
        self.people = people
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        jiraBaseURL = try c.decodeIfPresent(String.self, forKey: .jiraBaseURL)
        people = try c.decodeIfPresent([String: String].self, forKey: .people) ?? [:]
    }

    private enum CodingKeys: String, CodingKey { case jiraBaseURL, people }

    /// The real home folder. A sandboxed extension's `homeDirectoryForCurrentUser` is its container.
    public static var userHome: URL {
        if let pw = getpwuid(getuid()), let dir = pw.pointee.pw_dir {
            return URL(fileURLWithPath: String(cString: dir))
        }
        return FileManager.default.homeDirectoryForCurrentUser
    }

    public static var fileURL: URL {
        userHome.appendingPathComponent(".config/marklook/config.json")
    }

    public static func load() -> Config {
        guard let data = try? Data(contentsOf: fileURL),
              let config = try? JSONDecoder().decode(Config.self, from: data)
        else { return Config() }
        return config
    }
}
