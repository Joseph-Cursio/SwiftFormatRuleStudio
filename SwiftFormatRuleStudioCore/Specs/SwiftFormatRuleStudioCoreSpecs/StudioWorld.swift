import Foundation
import Gherkin
import SwiftFormatRuleStudioCore
import SwiftFormatRuleStudioCoreTestSupport

/// A disk that holds one `.swiftformat` file, in memory, which a scenario can rewrite while the app has it open.
@MainActor
private final class FileOnDisk: SourceFileReading {
    /// What the file holds, or nil when it is missing or can't be read.
    var text: String?

    init(text: String?) {
        self.text = text
    }

    func readSource(at _: String) throws -> String {
        guard let text else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        return text
    }
}

/// What one scenario has set up and found. Each scenario gets its own, and nothing in it is shared. It is on the main
/// actor because most of Core is, so a step calls it with `await`. STEPS.md says which scenarios run SwiftFormat, and
/// which have a project in a real folder.
@MainActor
final class StudioWorld {
    // MARK: - The .swiftformat file

    /// Where the scenario's `.swiftformat` file is said to be.
    private static let configPath = URL(fileURLWithPath: "/project/.swiftformat")

    /// The file as a Given step said it is.
    private var file: FileOnDisk?
    /// The file, open in the app.
    private var openModel: ConfigModel?

    // MARK: - The project's folder

    private var project: ProjectOnDisk?
    private var filesSwiftFormatChanged: [String]?

    // MARK: - What SwiftFormat printed

    private(set) var ruleEntries: [ParsedRuleEntry]?
    private(set) var ruleInfo: ParsedRuleInfo?
    private(set) var ruleDescriptions: [String: String]?
    private(set) var options: [FormatOption]?

    // MARK: - The audit

    private var lintReport: String?
    private var lintSummary = ""
    private var lintFailure: String?
    private var auditedModel: ImpactModel?
    /// What the audit ran SwiftFormat with, after the project's path.
    private(set) var lintArguments: [String]?

    // MARK: - The areas with a state of their own

    let saving = SavingState()
    let preview = PreviewState()
    let finding = FindingState()
    let tune = TuneState()
    let export = ExportState()

    nonisolated init() {
        // Every property has a starting value.
    }

    // MARK: - Using the file

    /// The file on disk holds `text`, or can't be read if it is nil. A scenario says so once.
    func writeFile(_ text: String?) throws {
        try expect(file == nil, "The scenario has already said what the .swiftformat file is.")
        file = FileOnDisk(text: text)
    }

    /// Another program changes the file to `text` while the app has it open.
    func rewriteFile(_ text: String) throws {
        _ = try opened()
        file?.text = text
    }

    /// What the file on disk holds now, or nothing when it is missing.
    func textOnDisk() -> String {
        file?.text ?? ""
    }

    /// Opens the file as the app does, unless it is open already.
    @discardableResult
    func open() throws -> ConfigModel {
        if let openModel { return openModel }
        if let project {
            let model = ConfigModel()
            model.load(from: try project.url(of: ".swiftformat"))
            openModel = model
            return model
        }
        guard let file else {
            throw StepFailure("No .swiftformat file yet: a Given step comes before this.")
        }
        let model = ConfigModel(reader: file)
        model.load(from: Self.configPath)
        openModel = model
        return model
    }

    /// The open file, or a failure if no When step has opened it.
    func opened() throws -> ConfigModel {
        guard let openModel else {
            throw StepFailure("The .swiftformat file isn't open yet: a When step comes before this.")
        }
        return openModel
    }

    // MARK: - Using the project's folder

    /// Puts a file in the project's folder, which is made for the first one.
    func writeProjectFile(_ text: String, to path: String) throws {
        try expect(file == nil, "The scenario has a .swiftformat file that isn't on the disk.")
        let onDisk = try project ?? ProjectOnDisk()
        project = onDisk
        try onDisk.write(text, to: path)
    }

    func projectOnDisk() throws -> ProjectOnDisk {
        guard let project else {
            throw StepFailure("There is no project yet: \"Given a project with the file\" comes before this.")
        }
        return project
    }

    func runSwiftFormat() async throws {
        filesSwiftFormatChanged = try await projectOnDisk().runSwiftFormat()
    }

    /// The files the last `swiftformat .` changed, or a failure if it hasn't run.
    func reformattedFiles() throws -> [String] {
        guard let filesSwiftFormatChanged else {
            throw StepFailure("SwiftFormat hasn't run yet: a When step comes before this.")
        }
        return filesSwiftFormatChanged
    }

    // MARK: - Reading what SwiftFormat printed

    func readRules(_ output: String) {
        ruleEntries = RuleListParser.parse(output)
    }

    func readRuleInfo(_ output: String) {
        ruleInfo = RuleInfoParser.parse(output)
    }

    func readDescriptions(_ output: String, of rules: [String]) {
        ruleDescriptions = RuleInfoParser.descriptions(from: output, knownRuleNames: Set(rules))
    }

    func readOptions(_ output: String) {
        options = OptionsParser.parse(output)
    }

    /// `value`, or a failure saying that nothing SwiftFormat printed gave it.
    func require<Value>(_ value: Value?, from command: String) throws -> Value {
        guard let value else {
            throw StepFailure("Nothing was read yet: \"Given \(command) prints\" comes before this.")
        }
        return value
    }

    // MARK: - Auditing

    func reportLint(_ json: String) {
        lintReport = json
    }

    func summarizeLint(_ summary: String) {
        lintSummary = summary
    }

    func failLint(_ message: String) {
        lintFailure = message
    }

    /// Runs the audit as the app does, with the open file's options: on the project's folder if there is one, or else
    /// on what the Given steps say SwiftFormat printed.
    func audit() async throws {
        if let project {
            try expect(
                lintReport == nil && lintFailure == nil && lintSummary.isEmpty,
                "SwiftFormat itself runs on a project in a real folder, so no step can say what it prints."
            )
            let model = ImpactModel(cli: BuiltInSwiftFormat())
            model.extraArguments = try open().commandLineArguments
            await model.runScan(path: project.folder)
            auditedModel = model
            return
        }
        try expect(
            lintReport != nil || lintFailure != nil,
            "Nothing to audit yet: a Given step says what SwiftFormat reports."
        )
        let cli = MockSwiftFormatCLI(
            failWith: lintFailure.map { .executionFailed(message: $0) },
            lintOutput: lintReport ?? "",
            lintSummary: lintSummary
        )
        let model = ImpactModel(cli: cli, configIsolation: .disabled)
        model.extraArguments = openModel?.commandLineArguments ?? []
        await model.runScan(path: URL(fileURLWithPath: "/project"))
        auditedModel = model
        lintArguments = await cli.lastLintArguments
    }

    /// The audit's state, or a failure if it hasn't run.
    func auditState() throws -> ImpactModel.ScanState {
        guard let auditedModel else {
            throw StepFailure("There is no audit yet: \"When the project is audited\" comes before this.")
        }
        return auditedModel.state
    }

    /// The audit's report, or a failure if it hasn't run or has none.
    func report() throws -> ImpactReport {
        let state = try auditState()
        guard let report = auditedModel?.report else {
            throw StepFailure("The audit has no report. Its state is \(state).")
        }
        return report
    }
}
