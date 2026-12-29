import Foundation
import Gherkin
import SwiftFormatRuleStudioCore

/// What a scenario has done to its project's folder that would keep the folder from being deleted afterwards.
@MainActor
final class SavingState {
    /// The project whose folder or file is locked. It is kept until it is unlocked here, as it deletes its folder.
    private var lockedProject: ProjectOnDisk?

    nonisolated init() {
        // Every property has a starting value.
    }

    deinit {
        if let folder = lockedProject?.folder {
            Self.unlock(folder)
        }
    }

    /// Makes `folder` and the files in it writable, as a failed save can leave a locked copy.
    nonisolated private static func unlock(_ folder: URL) {
        let manager = FileManager.default
        try? manager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
        for name in (try? manager.contentsOfDirectory(atPath: folder.path)) ?? [] {
            try? manager.setAttributes([.immutable: false], ofItemAtPath: folder.appendingPathComponent(name).path)
        }
    }

    /// Takes away the right to write in the project's folder.
    func lockFolder(of project: ProjectOnDisk) throws {
        lockedProject = project
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: project.folder.path)
        try expect(
            !FileManager.default.isWritableFile(atPath: project.folder.path),
            "The folder can still be written to, as the tests run as a user who can write everywhere."
        )
    }

    /// Gives back the right to write in the project's folder.
    func unlockFolder() throws {
        guard let lockedProject else {
            throw StepFailure("The project's folder can be written to already.")
        }
        Self.unlock(lockedProject.folder)
    }

    /// Locks the file at `path`, as Locked does in Finder's Get Info window.
    func lockFile(_ path: String, of project: ProjectOnDisk) throws {
        lockedProject = project
        _ = try project.read(path)
        try FileManager.default.setAttributes([.immutable: true], ofItemAtPath: project.url(of: path).path)
    }
}

/// The steps about saving the file and the presets.
extension StudioSteps {
    static func defineSavingSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineSavingSetup(in: &registry)
        try defineSavingChecks(in: &registry)
        try defineSavingFailureChecks(in: &registry)
    }

    private static func defineSavingSetup(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("a project with the file {string}, with Windows line endings:") { world, context in
            let content = try windowsLineEndings(context.docString().content + "\n")
            try await world.writeProjectFile(content, to: text(context))
        }
        try registry.define("the file {string} is a symbolic link to {string}") { world, context in
            let texts = texts(context)
            try await world.projectOnDisk().link(texts[0], to: texts[1])
        }
        try registry.define("the file {string} is locked") { world, context in
            try await world.saving.lockFile(text(context), of: world.projectOnDisk())
        }
        try registry.define("the project's folder can't be written to") { world, _ in
            try await world.saving.lockFolder(of: world.projectOnDisk())
        }
        try registry.define("the project's folder can be written to again") { world, _ in
            try await world.saving.unlockFolder()
        }
        try registry.define(
            "the option {string} is set to {string} and saved, then to {string} and saved, in the same second"
        ) { world, context in
            let texts = texts(context)
            try await world.saveInOneSecond(option: texts[0], values: Array(texts.dropFirst()))
        }
    }

    private static func defineSavingChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the file {string}, with Windows line endings, holds:") { world, context in
            let path = try text(context)
            let actual = try await world.projectOnDisk().read(path)
            let expected = try windowsLineEndings(context.docString().content + "\n")
            try expectText(actual, equals: expected, what: "The file \(path)")
        }
        try registry.define("the file {string} has the lines:") { world, context in
            let path = try text(context)
            var actual = try await world.projectOnDisk().read(path)
            if actual.hasSuffix("\n") { actual.removeLast() }
            try expectText(actual, equals: context.docString().content, what: "The lines of the file \(path)")
        }
        try registry.define("the last line of the file {string} has no line break after it") { world, context in
            let path = try text(context)
            let actual = try await world.projectOnDisk().read(path)
            try expect(!actual.isEmpty, "The file \(path) is empty.")
            try expect(!actual.hasSuffix("\n"), "The file \(path) ends with a line break.")
        }
        try registry.define("a backup of the file holds:") { world, context in
            let expected = try context.docString().content + "\n"
            let backups = try await world.projectOnDisk().backups()
            try expect(!backups.isEmpty, "There is no backup.")
            try expect(
                backups.values.contains(expected),
                "No backup holds that. They hold:\n\(backups.values.sorted().joined(separator: "---\n"))"
            )
        }
        try registry.define("the project's files, with * for what differs each time, are {string}") { world, context in
            let actual = try await world.projectOnDisk().files().map(withoutTimesAndIdentifiers).sorted()
            try expectEqual(actual, names(text(context)), what: "The project's files")
        }
    }

    private static func defineSavingFailureChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the save fails, with a message that names the file {string}") { world, context in
            guard let message = try await world.opened().lastError else {
                throw StepFailure("The save didn't fail.")
            }
            // The system words the message, in the user's language, so only the name in it is looked at.
            let named = message.matches(of: /\.swiftformat(?:\.[0-9A-Za-z-]+)*/).map { String($0.output) }
            try expectEqual(
                named.map(withoutTimesAndIdentifiers),
                [text(context)],
                what: "The files named in \"\(message)\""
            )
        }
        try registry.define("no error is shown") { world, _ in
            let error = try await world.opened().lastError
            try expect(error == nil, "The app shows \"\(error ?? "")\".")
        }
    }

    /// The name of a file that a save makes, with `*` for the time in a backup's and for the identifier in a
    /// temporary one's. Any other name is left as it is.
    private static func withoutTimesAndIdentifiers(_ name: String) -> String {
        if name.wholeMatch(of: /\.swiftformat\.\d+\.backup/) != nil { return ".swiftformat.*.backup" }
        if name.wholeMatch(of: /\.swiftformat\.[0-9A-F-]{36}\.tmp/) != nil { return ".swiftformat.*.tmp" }
        return name
    }
}

extension ProjectOnDisk {
    /// Makes the file at `path` a symbolic link to `target`, a path from the project's folder.
    func link(_ path: String, to target: String) throws {
        _ = try read(target)
        try FileManager.default.createSymbolicLink(atPath: url(of: path).path, withDestinationPath: target)
    }

    /// What each backup beside the `.swiftformat` file holds, by its name.
    func backups() throws -> [String: String] {
        let names = try files().filter { $0.hasPrefix(".swiftformat.") && $0.hasSuffix(".backup") }
        return try Dictionary(uniqueKeysWithValues: names.map { ($0, try read($0)) })
    }
}

extension StudioWorld {
    /// Sets the option to each of `values` and saves after each, with all the saves in one second of the clock. They
    /// take a few milliseconds. If a new second starts meanwhile, everything is put back and done again.
    func saveInOneSecond(option key: String, values: [String]) throws {
        let project = try projectOnDisk()
        let model = try open()
        try expect(!model.isDirty, "There are unsaved changes, which would be lost if the saves are done again.")
        let original = try project.read(".swiftformat")
        let earlier = try project.backups()
        for _ in 1...10 {
            let start = Int(Date.now.timeIntervalSince1970)
            for value in values {
                model.setOption(key: key, value: value)
                try expect(model.save(), "The save failed: \(model.lastError ?? "").")
            }
            if Int(Date.now.timeIntervalSince1970) == start { return }
            for name in try project.backups().keys where earlier[name] == nil {
                try FileManager.default.removeItem(at: project.url(of: name))
            }
            try project.write(original, to: ".swiftformat")
            model.load(from: try project.url(of: ".swiftformat"))
        }
        throw StepFailure("The saves never ended up in the same second.")
    }
}
