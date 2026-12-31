import Foundation

/// The newest version on GitHub, as its releases API describes it.
public struct Release: Decodable, Equatable {
    public struct Asset: Decodable, Equatable {
        public var name: String
        public var url: URL
        public var digest: String?

        enum CodingKeys: String, CodingKey { case name, digest, url = "browser_download_url" }
    }

    public var tag: String
    public var assets: [Asset]

    enum CodingKeys: String, CodingKey { case assets, tag = "tag_name" }

    public static let latest = URL(string: "https://api.github.com/repos/Yucheng0208/MotionWall/releases/latest")!
    public static let page = URL(string: "https://github.com/Yucheng0208/MotionWall/releases/latest")!
    static let downloads = "https://github.com/Yucheng0208/MotionWall/releases/download/"

    public var version: String { tag.hasPrefix("v") ? String(tag.dropFirst()) : tag }

    /// Where to download a file and its SHA-256, or nil unless it is ours and can be checked.
    public func file(_ name: String) -> (url: URL, sha256: String)? {
        guard let asset = assets.first(where: { $0.name == name }), asset.url.absoluteString.hasPrefix(Self.downloads),
              let digest = asset.digest, digest.hasPrefix("sha256:"), digest.count == 71 else { return nil }
        return (asset.url, String(digest.dropFirst(7)))
    }

    /// Compares versions such as 0.10.0 and 0.9 number by number. Anything else is never newer.
    public static func isNewer(_ version: String, than current: String) -> Bool {
        func numbers(_ text: String) -> [Int]? {
            let parts = text.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
            return parts.contains(nil) ? nil : parts.compactMap { $0 }
        }
        guard let new = numbers(version), let old = numbers(current) else { return false }
        for i in 0..<max(new.count, old.count) {
            let a = i < new.count ? new[i] : 0, b = i < old.count ? old[i] : 0
            if a != b { return a > b }
        }
        return false
    }
}
