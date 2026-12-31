//
//  ConfigModel.swift
//  SwiftFormatRuleStudio
//

import Foundation
import LintStudioCore
import Observation

/// Observable model for editing a `.swiftformat` file (M4): load, edit options
/// and rule overrides, preview the diff, and save atomically with a backup.
///
/// In Core so the load/edit/diff/save logic is unit-testable; the Options panel
/// is a thin binding.
@MainActor
@Observable
public final class ConfigModel {
    /// The `.swiftformat` file being edited, if one is loaded.
    public private(set) var configPath: URL?
    /// The text last loaded from / saved to disk — the diff baseline.
    public private(set) var originalText: String = ""
    /// The working (possibly edited) config.
    public private(set) var config = SwiftFormatConfig()
    /// The most recent error message, if a load/save failed.
    public private(set) var lastError: String?

    /// The config as it was last loaded, saved or replaced by a preset, before any edits. An
    /// edited option takes its comment and quotes from here.
    @ObservationIgnored private var baseline = SwiftFormatConfig()

    private let reader: any SourceFileReading

    /// Creates an empty config model backed by the given file reader.
    public init(reader: any SourceFileReading = FileSystemSourceReader()) {
        self.reader = reader
    }

    // MARK: - Load / save

    /// Loads the config at `url`. A missing/unreadable file yields an empty
    /// config rooted at `url` (so a first save creates it).
    public func load(from url: URL?) {
        configPath = url
        if let url, let text = try? reader.readSource(at: url.path) {
            originalText = text
            config = SwiftFormatConfig.parse(text)
        } else {
            originalText = ""
            config = SwiftFormatConfig()
        }
        baseline = config
        lastError = nil
    }

    /// Atomically writes the config (creating a timestamped `.backup`), and
    /// resets the diff baseline. If the file is a symbolic link, the file it leads to is
    /// written. Returns `false` and sets `lastError` on failure.
    @discardableResult
    public func save() -> Bool {
        guard let configPath else {
            lastError = "No config file location is set."
            return false
        }
        do {
            let text = config.serialized()
            try SafeFileWriter.write(text, to: configPath, createBackup: true)
            originalText = text
            baseline = config
            lastError = nil
            return true
        } catch {
            lastError = Self.message(for: error)
            return false
        }
    }

    /// The system's message for a failed save. `SafeFileWriter` writes to a temporary file first,
    /// and an error about that one names it, which the user has never seen. The message then names
    /// the file that it was to become.
    private static func message(for error: any Error) -> String {
        let systemError = error as NSError
        guard let path = systemError.userInfo[NSFilePathErrorKey] as? String,
              let suffix = path.firstMatch(of: /\.[0-9A-F-]{36}\.tmp$/) else {
            return systemError.localizedDescription
        }
        var userInfo = systemError.userInfo
        userInfo[NSFilePathErrorKey] = String(path[..<suffix.range.lowerBound])
        userInfo[NSURLErrorKey] = nil
        return NSError(domain: systemError.domain, code: systemError.code, userInfo: userInfo).localizedDescription
    }

    /// Discards edits, reverting to the last loaded/saved text.
    public func revert() {
        config = SwiftFormatConfig.parse(originalText)
        baseline = config
        lastError = nil
    }

    /// Replaces the working config with a starter preset (not yet saved). The file keeps its kind
    /// of line endings.
    public func apply(_ preset: SwiftFormatPreset) {
        let lineEnding = config.lineEnding
        config = SwiftFormatConfig.parse(preset.configText)
        config.lineEnding = lineEnding
        baseline = config
    }

    // MARK: - Derived state

    /// Whether the working config differs from the on-disk baseline.
    public var isDirty: Bool {
        config.serialized() != originalText
    }

    /// Whether there's a file location and unsaved changes to write.
    public var canSave: Bool {
        configPath != nil && isDirty
    }

    /// The edited config serialized to `.swiftformat` text — the "after" that
    /// would be written on save.
    public var editedText: String {
        config.serialized()
    }

    /// The pending change as a before/after diff for preview. It leaves out Windows line endings,
    /// as the diff engine would take each for two line breaks.
    public var diff: [PreviewDiffLine] {
        PreviewDiffLine.lines(from: UnifiedDiffEngine.computeDiff(
            before: originalText.replacingOccurrences(of: "\r\n", with: "\n"),
            after: editedText.replacingOccurrences(of: "\r\n", with: "\n")
        ))
    }

    /// CLI arguments representing the current (edited) config, for live preview.
    public var commandLineArguments: [String] {
        config.commandLineArguments
    }

    /// The current config's lines that aren't passed on, as SwiftFormat would read them as
    /// options for its command line.
    public var commandLineOnlyLines: [String] {
        config.commandLineOnlyLines
    }

    /// The current config's lines that aren't passed on, as SwiftFormat would run `git` for them.
    public var gitHeaderLines: [String] {
        config.gitHeaderLines
    }

    /// The first line of each section of the current config that the app ignores, as it has a
    /// `--filter` and so is only for some of the files.
    public var ignoredSections: [String] {
        config.ignoredSections
    }

    // MARK: - Editing

    /// Sets a `.swiftformat` option value.
    public func setOption(key: String, value: String) {
        config.setOption(key: key, value: value, baseline: baseline)
    }

    /// Removes a `.swiftformat` option override.
    public func removeOption(key: String) {
        config.removeOption(key: key)
    }

    /// Sets an option from text typed into its field, keeping the config minimal:
    /// empty text, or the option's default, removes the override instead of
    /// writing it. Spaces around the text are dropped, unless the value already has some there,
    /// which the file then has in quotes.
    public func enterOption(_ option: FormatOption, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty || trimmed == option.defaultValue {
            removeOption(key: option.key)
        } else {
            let current = config.options[option.key] ?? ""
            let leading = current.hasPrefix(" ") ? String(text.prefix { $0 == " " }) : ""
            let trailing = current.hasSuffix(" ") ? String(text.reversed().prefix { $0 == " " }) : ""
            setOption(key: option.key, value: leading + trimmed + trailing)
        }
    }

    /// Sets a rule's desired enabled state, keeping the config minimal: when the
    /// desired state equals the rule's default, the override is cleared instead
    /// of written. That isn't enough if the state comes from `all` in one part of the
    /// file and a list in a later part. With `all` alone, the state shown is wrong:
    /// https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/33
    public func setRuleEnabled(_ name: String, enabled: Bool, isOnByDefault: Bool) {
        if enabled == isOnByDefault {
            config.clearRuleOverride(name)
            if isRuleEnabled(name, isOnByDefault: isOnByDefault) == enabled { return }
        }
        if enabled {
            config.enableRule(name)
        } else {
            config.disableRule(name)
        }
    }

    /// The effective enabled state of a rule given its default and any override.
    public func isRuleEnabled(_ name: String, isOnByDefault: Bool) -> Bool {
        if config.hasRule(name, in: .disable) { return false }
        if config.hasRule(name, in: .enable) { return true }
        return isOnByDefault
    }
}
