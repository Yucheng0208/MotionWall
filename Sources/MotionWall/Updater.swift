import AppKit
import CryptoKit
import MotionWallCore

/// Finds, downloads and installs a new version. Works only when the user asks for it.
@MainActor
final class Updater: ObservableObject {
    enum Phase: Equatable { case idle, checking, current, downloading, ready(String), failed }
    private struct Problem: Error { var text: String }

    @Published private(set) var phase = Phase.idle
    /// The new app, checked and waiting beside the running one.
    private var staged: URL?

    var version: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–" }

    func check() async {
        guard phase != .checking, phase != .downloading else { return }
        phase = .checking
        do {
            let request = URLRequest(url: Release.latest, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            let (data, response) = try await URLSession.shared.data(for: request)
            try Self.requireSuccess(response)
            let release = try JSONDecoder().decode(Release.self, from: data)
            guard Release.isNewer(release.version, than: version) else {
                phase = .current
                return
            }
            guard let file = release.file("MotionWall.zip") else { throw Problem(text: "no file for macOS") }
            phase = .downloading
            let (zip, answer) = try await URLSession.shared.download(from: file.url)
            defer { try? FileManager.default.removeItem(at: zip) }
            try Self.requireSuccess(answer)
            let version = release.version
            let app = Bundle.main.bundleURL
            staged = try await Task.detached { try Self.stage(zip, sha256: file.sha256, version: version, beside: app) }.value
            phase = .ready(version)
        } catch {
            fail(error)
        }
    }

    /// Replaces the app and opens the new one as soon as this one has quit.
    func install() {
        guard case .ready = phase, let staged else { return }
        do {
            let app = Bundle.main.bundleURL
            _ = try FileManager.default.replaceItemAt(app, withItemAt: staged)
            try? FileManager.default.removeItem(at: staged.deletingLastPathComponent())
            let reopen = Process()
            reopen.executableURL = URL(fileURLWithPath: "/bin/sh")
            reopen.arguments = ["-c", "while kill -0 $0 2>/dev/null; do sleep 0.2; done; open \"$1\"",
                                String(ProcessInfo.processInfo.processIdentifier), app.path]
            try reopen.run()
            NSApplication.shared.terminate(nil)
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: Error) {
        NSLog("MotionWall update: %@", String(describing: error))
        phase = .failed
    }

    private nonisolated static func requireSuccess(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw Problem(text: "HTTP status \(status)") }
    }

    /// Unpacks the download on the app's own disk, and makes sure that it is the complete new version.
    private nonisolated static func stage(_ zip: URL, sha256: String, version: String, beside app: URL) throws -> URL {
        let digest = SHA256.hash(data: try Data(contentsOf: zip)).map { String(format: "%02x", $0) }.joined()
        guard digest == sha256 else { throw Problem(text: "the download is damaged") }
        let folder = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: app, create: true)
        do {
            try run("/usr/bin/ditto", ["-x", "-k", zip.path, folder.path])
            let new = folder.appendingPathComponent("MotionWall.app")
            try run("/usr/bin/codesign", ["--verify", "--strict", new.path])
            let info = NSDictionary(contentsOf: new.appendingPathComponent("Contents/Info.plist"))
            guard info?["CFBundleIdentifier"] as? String == Bundle.main.bundleIdentifier,
                  info?["CFBundleShortVersionString"] as? String == version else { throw Problem(text: "not the expected app") }
            return new
        } catch {
            try? FileManager.default.removeItem(at: folder)
            throw error
        }
    }

    private nonisolated static func run(_ tool: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Problem(text: "\(tool) failed: \(process.terminationStatus)") }
    }
}
