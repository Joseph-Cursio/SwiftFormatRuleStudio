import Foundation
import Gherkin
import SwiftFormatRuleStudioCore

/// The SwiftFormat that is built into the app, but its search for the rules that changed something can be made to wait.
/// So a scenario can change the code before SwiftFormat has finished, without depending on how long anything takes.
private actor PausableSwiftFormat: SwiftFormatCLIProtocol {
    private let cli: SwiftFormatInProcessActor
    private var pausesNextSearch = false
    /// Goes on with the search that waits.
    private var pausedSearch: CheckedContinuation<Void, Never>?
    /// Tells the step that waits for it whether a search is waiting.
    private var pauseObserver: CheckedContinuation<Bool, Never>?
    private var isOver = false

    init(cli: SwiftFormatInProcessActor) {
        self.cli = cli
    }

    func pauseNextSearch() {
        pausesNextSearch = true
    }

    /// Whether a search is waiting, once that is known: `false` if the formatting is over and there was none.
    func searchIsPaused() async -> Bool {
        if pausedSearch != nil || isOver {
            return pausedSearch != nil
        }
        return await withCheckedContinuation { pauseObserver = $0 }
    }

    func formattingIsOver() {
        isOver = true
        pauseObserver?.resume(returning: false)
        pauseObserver = nil
    }

    func goOn() {
        pausedSearch?.resume()
        pausedSearch = nil
    }

    func format(source: String, arguments: [String]) async throws -> String {
        if pausesNextSearch, arguments.contains("--lint") {
            pausesNextSearch = false
            await withCheckedContinuation { continuation in
                pausedSearch = continuation
                pauseObserver?.resume(returning: true)
                pauseObserver = nil
            }
        }
        return try await cli.format(source: source, arguments: arguments)
    }

    func detectPath() async throws -> URL {
        await cli.detectPath()
    }

    func version() async throws -> String {
        try await cli.version()
    }

    func rulesOutput() async throws -> String {
        try await cli.rulesOutput()
    }

    func ruleInfoOutput(ruleName: String) async throws -> String {
        try await cli.ruleInfoOutput(ruleName: ruleName)
    }

    func allRuleInfoOutput() async throws -> String {
        try await cli.allRuleInfoOutput()
    }

    func optionsOutput() async throws -> String {
        try await cli.optionsOutput()
    }

    func lint(path: String, arguments: [String]) async throws -> LintRun {
        try await cli.lint(path: path, arguments: arguments)
    }
}

/// What a scenario has found about the live preview.
@MainActor
final class PreviewState {
    /// The preview, and the SwiftFormat that it runs.
    @MainActor
    private struct Tab {
        let model: LivePreviewModel
        let cli: PausableSwiftFormat

        init() {
            // The app doesn't run in the project's folder. The disk's top folder is above every project, so if the app
            // passed on an exclude such as **/Generated, it would match here.
            cli = PausableSwiftFormat(cli: SwiftFormatInProcessActor(workingDirectory: "/"))
            model = LivePreviewModel(cli: cli)
            model.producesChangeList = true
        }
    }

    /// The Preview tab, once it shows something.
    private var openTab: Tab?

    nonisolated init() {
        // Every property has a starting value.
    }

    /// Shows `source` as the Preview tab does, with the settings `arguments`. `path` is that of a project's file, and
    /// nil for code that someone pasted.
    func show(_ source: String, path: String?, arguments: [String]) async {
        let tab = openTab ?? Tab()
        openTab = tab
        tab.model.stdinPath = path
        tab.model.source = source
        tab.model.extraArguments = arguments
        await tab.model.formatNow()
    }

    /// Formats the shown code again, and pastes `source` while SwiftFormat still looks for the rules that changed it.
    func showBeforeTheLastIsFinished(_ source: String, arguments: [String]) async throws {
        let tab = try shown()
        await tab.cli.pauseNextSearch()
        let last = Task {
            await tab.model.formatNow()
            await tab.cli.formattingIsOver()
        }
        guard await tab.cli.searchIsPaused() else {
            throw StepFailure("SwiftFormat didn't look for the rules that changed the code before.")
        }
        await show(source, path: nil, arguments: arguments)
        await tab.cli.goOn()
        await last.value
    }

    /// The preview, formatted again if the settings are no longer those it was made with, as the tab does by itself.
    func current(arguments: [String]) async throws -> LivePreviewModel {
        let model = try shown().model
        if model.extraArguments != arguments {
            model.extraArguments = arguments
            await model.formatNow()
        }
        return model
    }

    private func shown() throws -> Tab {
        guard let openTab else {
            throw StepFailure("The Preview tab shows no code yet: a When step comes before this.")
        }
        return openTab
    }
}

/// The steps about the live preview.
extension StudioSteps {
    static func definePreviewSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try definePreviewActions(in: &registry)
        try definePreviewChecks(in: &registry)
    }

    private static func definePreviewActions(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("this code is pasted into the Preview tab:") { world, context in
            try await world.previewPastedCode(context.docString().content + "\n")
        }
        try registry.define("this code, without a last line break, is pasted into the Preview tab:") { world, context in
            try await world.previewPastedCode(context.docString().content)
        }
        try registry.define("this code, with Windows line endings, is pasted into the Preview tab:") { world, context in
            let text = try context.docString().content + "\n"
            await world.previewPastedCode(text.replacing("\n", with: "\r\n"))
        }
        try registry.define("this code is pasted before SwiftFormat has finished with the last:") { world, context in
            let text = try context.docString().content + "\n"
            try await world.preview.showBeforeTheLastIsFinished(text, arguments: world.previewArguments())
        }
        try registry.define("the file {string} is opened in the Preview tab") { world, context in
            try await world.previewProjectFile(text(context))
        }
    }

    private static func definePreviewChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the formatted output is:") { world, context in
            let actual = try await world.formattedPreview().formattedSource
            try expectText(actual, equals: context.docString().content + "\n", what: "The formatted output")
        }
        try registry.define("the preview's diff is:") { world, context in
            let actual = try await world.formattedPreview().diffText
            try expectText(actual, equals: context.docString().content, what: "The preview's diff")
        }
        try registry.define("the preview says that the code is already formatted") { world, _ in
            let preview = try await world.formattedPreview()
            let diff = await preview.diffText
            try await expect(!preview.hasChanges, "The preview has changes:\n\(diff)")
        }
        try registry.define("the rules triggered are:") { world, context in
            let rows = try await world.currentPreview().triggeredRows
            try expectTable(context, equals: rows, known: ["line", "rule"], what: "The rules triggered")
        }
        try registry.define("no rules are triggered") { world, _ in
            let rows = try await world.currentPreview().triggeredRows
            try expectEqual(rows: rows, [], what: "The rules triggered")
        }
        try registry.define("the preview shows an error that mentions {string}") { world, context in
            let state = try await world.currentPreview().state
            guard case .failed(let message) = state else {
                throw StepFailure("The preview shows no error. Its state is \(state).")
            }
            let place = try text(context)
            try expect(message.contains(place), "The error doesn't mention \"\(place)\":\n\(message)")
        }
        try registry.define("the preview has no diff and no formatted output") { world, _ in
            let preview = try await world.currentPreview()
            let diff = await preview.diffText
            try expect(diff.isEmpty, "The preview has a diff:\n\(diff)")
            let output = await preview.formattedSource
            try expect(output.isEmpty, "The preview has formatted output:\n\(output)")
        }
    }
}

extension StudioWorld {
    /// The arguments for the settings that are open in the app, with the edits that aren't saved, or none if a scenario
    /// has said nothing about a file.
    func previewArguments() -> [String] {
        (try? open())?.commandLineArguments ?? []
    }

    func previewPastedCode(_ source: String) async {
        await preview.show(source, path: nil, arguments: previewArguments())
    }

    func previewProjectFile(_ path: String) async throws {
        let project = try projectOnDisk()
        let source = try project.read(path)
        await preview.show(source, path: try project.url(of: path).path, arguments: previewArguments())
    }

    func currentPreview() async throws -> LivePreviewModel {
        try await preview.current(arguments: previewArguments())
    }

    /// The preview, or a failure with its error if SwiftFormat couldn't format the code.
    func formattedPreview() async throws -> LivePreviewModel {
        let model = try await currentPreview()
        guard model.state == .formatted else {
            throw StepFailure("The preview has no result. Its state is \(model.state).")
        }
        return model
    }
}

extension LivePreviewModel {
    /// A row for each time a rule changed something, in the order shown: the line and the rule.
    var triggeredRows: [[String]] {
        changes.map { [String($0.line), $0.ruleID] }
    }

    /// The diff as the app shows it, each line after its sign and a space, or two spaces if it is unchanged. A line
    /// with no text is only its sign. The code's last line break makes an empty line, which is left out if it is
    /// unchanged.
    var diffText: String {
        var shown = diff[...]
        if let last = shown.last, last.change == .unchanged, last.text.isEmpty {
            shown.removeLast()
        }
        let rows = shown.map { line in
            let sign = switch line.change {
            case .added: "+"
            case .removed: "-"
            case .unchanged: " "
            }
            if line.text.isEmpty {
                return sign.trimmingCharacters(in: .whitespaces)
            }
            return "\(sign) \(line.text)"
        }
        return rows.joined(separator: "\n")
    }
}
