import Gherkin
import SwiftFormatRuleStudioCore

/// The steps about the audit of a project.
extension StudioSteps {
    static func defineAuditSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try defineAuditInput(in: &registry)
        try defineAuditChecks(in: &registry)
    }

    private static func defineAuditInput(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("SwiftFormat reports:") { world, context in
            try await world.reportLint(context.docString().content)
        }
        try registry.define("SwiftFormat sums up {string}") { world, context in
            try await world.summarizeLint(text(context))
        }
        try registry.define("SwiftFormat fails, saying {string}") { world, context in
            try await world.failLint(text(context))
        }
        try registry.define("the project is audited") { world, _ in
            try await world.audit()
        }
    }

    private static func defineAuditChecks(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("SwiftFormat was run with:") { world, context in
            guard let arguments = await world.lintArguments else {
                throw StepFailure(
                    "No stand-in was run: an audit of a project without a real folder comes before this."
                )
            }
            try expectEqual(rows: arguments.map { [$0] }, context.dataTable().rows, what: "The arguments")
        }
        try registry.define("{int} of {int} checked files would change") { world, context in
            let report = try await world.report()
            let actual = await [report.filesAffected, report.filesChecked]
            try expectEqual(actual, numbers(context), what: "The files that would change, and those checked")
        }
        try registry.define("there are {int} findings") { world, context in
            let actual = try await world.report().totalFindings
            try expectEqual([actual], numbers(context), what: "The number of findings")
        }
        try registry.define("the rules rank:") { world, context in
            let rows = try await world.ruleImpactRows()
            try expectTable(context, equals: rows, known: ["rule", "files", "findings"], what: "The rules")
        }
        try registry.define("{word} would change the files:") { world, context in
            let rows = try await world.fileImpactRows(of: text(context))
            try expectTable(context, equals: rows, known: ["file", "findings", "lines"], what: "The files")
        }
        try registry.define("the project is shown as already formatted") { world, _ in
            let findings = try await world.report().totalFindings
            let isClean = try await world.report().isClean
            try expect(isClean, "The report has \(findings) findings.")
        }
        try registry.define("the audit fails") { world, _ in
            let state = try await world.auditState()
            guard case .failed = state else {
                throw StepFailure("The audit didn't fail. Its state is \(state).")
            }
        }
        try registry.define("the audit fails, saying {string}") { world, context in
            let state = try await world.auditState()
            guard case .failed(let message) = state else {
                throw StepFailure("The audit didn't fail. Its state is \(state).")
            }
            try expectEqual(message, text(context), what: "The audit's message")
        }
    }
}

extension StudioWorld {
    /// A row for each rule with findings, in the report's order: its name, files and findings.
    func ruleImpactRows() throws -> [[String]] {
        try report().ruleImpacts.map { [$0.ruleID, String($0.fileCount), String($0.findingCount)] }
    }

    /// A row for each file `rule` would change, in the report's order: its path, findings and their lines.
    func fileImpactRows(of rule: String) throws -> [[String]] {
        guard let impact = try report().ruleImpacts.first(where: { $0.ruleID == rule }) else {
            throw StepFailure("The report has no findings for the rule \(rule).")
        }
        let project = try? projectOnDisk()
        return impact.files.map { file in
            [
                project?.relative(file.filePath) ?? file.filePath,
                String(file.findingCount),
                file.lines.map(String.init).joined(separator: ", "),
            ]
        }
    }
}
