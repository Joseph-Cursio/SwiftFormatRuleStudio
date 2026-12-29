import Foundation
import Gherkin
import SwiftFormatRuleStudioCore

/// A project in a new folder of its own, which goes when the scenario is over. The app opens it as it does any other,
/// and SwiftFormat itself runs on it. Nothing outside the folder is written, but for the app's own temporary file.
@MainActor
final class ProjectOnDisk {
    /// The folder that holds the project's, so that a scenario can put a file above it.
    private let parent: URL
    let folder: URL

    /// A copy of `original`, with what is above its folder, in another place.
    private convenience init(copying original: ProjectOnDisk) throws {
        try self.init()
        try FileManager.default.removeItem(at: parent)
        try FileManager.default.copyItem(at: original.parent, to: parent)
    }

    init() throws {
        // SwiftFormat reports a file by its real path, and the temporary folder is behind a link.
        parent = URL(fileURLWithPath: NSTemporaryDirectory())
            .resolvingSymlinksInPath()
            .appendingPathComponent("StudioSpecs-\(UUID().uuidString)", isDirectory: true)
        folder = parent.appendingPathComponent("Project", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: parent)
    }

    /// The file at `path`, which is relative to the project's folder and stays in its parent.
    func url(of path: String) throws -> URL {
        let url = folder.appendingPathComponent(path).standardizedFileURL
        try expect(url.path.hasPrefix(parent.path + "/"), "The file \(path) is outside the scenario's own folder.")
        return url
    }

    func write(_ text: String, to path: String) throws {
        let url = try url(of: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    func read(_ path: String) throws -> String {
        let url = try url(of: path)
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            throw StepFailure("The project has no file \(path). It has \(try files().joined(separator: ", ")).")
        }
        return text
    }

    /// Every file in the project's folder, hidden ones too, by its path there, in order.
    func files() throws -> [String] {
        try FileManager.default.subpathsOfDirectory(atPath: folder.path)
            .filter { path in
                var isFolder: ObjCBool = false
                let exists = FileManager.default.fileExists(
                    atPath: folder.appendingPathComponent(path).path,
                    isDirectory: &isFolder
                )
                return !exists || !isFolder.boolValue
            }
            .sorted()
    }

    /// `path`, which SwiftFormat reported, as the project's files are named in a scenario.
    func relative(_ path: String) -> String {
        path.hasPrefix(folder.path + "/") ? String(path.dropFirst(folder.path.count + 1)) : path
    }

    /// Runs `swiftformat .` in the folder, as someone does in Terminal, with the SwiftFormat that is built into the
    /// app. Returns the files it changed, in order.
    ///
    /// The command is a new process each time. Here SwiftFormat remembers the settings it found in a folder, or that
    /// the app told it to ignore them, so it runs in a copy of the project that it hasn't seen, and what it wrote there
    /// is copied back.
    func runSwiftFormat() async throws -> [String] {
        let copy = try ProjectOnDisk(copying: self)
        // This is what the `swiftformat` command calls. The app's own type is used because it runs one at a time.
        _ = try await SwiftFormatInProcessActor(workingDirectory: copy.folder.path)
            .format(source: "", arguments: [".", "--cache", "ignore"])
        let before = try contents()
        let after = try copy.contents()
        let changed = after.keys.filter { after[$0] != before[$0] }.sorted()
        for path in changed {
            try after[path]?.write(to: url(of: path))
        }
        return changed
    }

    private func contents() throws -> [String: Data] {
        try Dictionary(uniqueKeysWithValues: files().map { path in
            (path, try Data(contentsOf: folder.appendingPathComponent(path)))
        })
    }
}
