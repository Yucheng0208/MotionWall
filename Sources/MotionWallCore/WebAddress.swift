import Foundation

public enum WebAddress {
    /// Accepts what people type: "example.com" becomes https. Only http and https are allowed.
    public static func parse(_ text: String) -> URL? {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !text.contains(where: \.isWhitespace) else { return nil }
        // "localhost:3000" has a colon but no scheme.
        let full = text.contains("://") ? text : "https://" + text
        guard let parts = URLComponents(string: full), let scheme = parts.scheme?.lowercased(),
              scheme == "https" || scheme == "http", let host = parts.host, !host.isEmpty else { return nil }
        return parts.url
    }

    public static func isPage(_ file: URL) -> Bool {
        file.isFileURL && ["html", "htm"].contains(file.pathExtension.lowercased())
    }

    public static func title(_ address: URL) -> String {
        address.isFileURL ? address.deletingPathExtension().lastPathComponent : address.host ?? address.absoluteString
    }
}
