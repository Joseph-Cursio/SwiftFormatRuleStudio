import Foundation

/// Settings for one test, kept in a temporary folder that is deleted when the test lets go of them.
///
/// A suite with a plain name is saved in the developer's own `~/Library/Preferences`, and its file stays there:
/// `removePersistentDomain(forName:)` only empties it. A suite whose name is a path is saved at that path.
nonisolated public final class TemporaryDefaults: UserDefaults {
    private let folder: URL

    public init() {
        folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("TemporaryDefaults-\(UUID().uuidString)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            preconditionFailure("No folder for a test's settings: \(error)")
        }
        // Only a name `UserDefaults` reserves, such as the app's own domain, gives nil.
        // swiftlint:disable:next force_unwrapping
        super.init(suiteName: folder.appendingPathComponent("settings").path)!
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }
}
