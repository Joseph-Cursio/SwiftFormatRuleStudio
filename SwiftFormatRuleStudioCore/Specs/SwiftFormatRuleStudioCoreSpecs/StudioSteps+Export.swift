import Foundation
import Gherkin
import SwiftFormatRuleStudioCore

/// What a scenario has found about the exported report.
@MainActor
final class ExportState {
    /// The name of the project's folder, if a Given step gave it one.
    private var folderName: String?
    /// The text of the last exported file.
    private var text: String?

    nonisolated init() {
        // Every property has a starting value.
    }

    func nameFolder(_ name: String) {
        folderName = name
    }

    /// Exports `report` as the Export menu does. `folder` is the name of the real one, if there is one.
    func export(_ report: ImpactReport, as name: String, of folder: String?, on date: String) throws {
        try expect(folder == nil || folderName == nil, "The project is in a real folder, which has a name already.")
        guard let format = ImpactExportFormat.allCases.first(where: { $0.displayName == name }) else {
            let names = ImpactExportFormat.allCases.map(\.displayName).joined(separator: ", ")
            throw StepFailure("The Export menu has no \(name). It has \(names).")
        }
        // The menu is off for such a report, so no scenario can say what the file would hold.
        try expect(!report.isClean, "The audit found nothing, so the Export menu is off.")
        // Without a real folder, the audit's is /project.
        let workspaceName = folder ?? folderName ?? "project"
        text = ImpactReportExporter.export(report, as: format, workspaceName: workspaceName, timestamp: date)
    }

    /// The last exported file, or a failure if there is none.
    func exported() throws -> String {
        guard let text else {
            throw StepFailure("There is no exported file yet: \"When the report is exported\" comes before this.")
        }
        return text
    }

    /// What a reader sees of the last exported page: a line for each paragraph or heading, and one for each row of a
    /// table, with a bar between its cells.
    func exportedPage() throws -> String {
        let page = try XMLDocument(xmlString: exported(), options: .documentTidyHTML)
        guard let body = try page.nodes(forXPath: "/html/body").first else {
            throw StepFailure("The exported file isn't an HTML page.")
        }
        return Self.lines(of: body).joined(separator: "\n")
    }

    private static func lines(of node: XMLNode) -> [String] {
        let children = node.children ?? []
        if node.name == "tr" {
            return [children.filter { $0.kind == .element }.map(plainText).joined(separator: " | ")]
        }
        let partsOfALine: Set = ["a", "b", "br", "code", "em", "i", "span", "strong"]
        guard children.contains(where: { $0.kind == .element && !partsOfALine.contains($0.name ?? "") }) else {
            return [plainText(of: node)].filter { !$0.isEmpty }
        }
        return children.flatMap(lines)
    }

    private static func plainText(of node: XMLNode) -> String {
        (node.stringValue ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

/// The steps about the exported report.
extension StudioSteps {
    static func defineExportSteps(in registry: inout StepRegistry<StudioWorld>) throws {
        try registry.define("the project's folder is named {string}") { world, context in
            try await world.export.nameFolder(text(context))
        }
        try registry.define("the report is exported as {word}, dated {string}") { world, context in
            let values = texts(context)
            try await world.exportReport(as: values[0], on: values[1])
        }
        try registry.define("the exported file holds:") { world, context in
            let actual = try await world.export.exported()
            try expectText(actual, equals: context.docString().content, what: "The exported file")
        }
        try registry.define("the exported page reads:") { world, context in
            let actual = try await world.export.exportedPage()
            try expectText(actual, equals: context.docString().content, what: "The exported page")
        }
    }
}

extension StudioWorld {
    /// Exports the audit's report. The date is the text that the page gives.
    func exportReport(as format: String, on date: String) throws {
        let folder = try? projectOnDisk().folder.lastPathComponent
        try export.export(report(), as: format, of: folder, on: date)
    }
}
