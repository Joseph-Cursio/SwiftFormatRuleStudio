//
//  RuleImpactRowTests.swift
//  SwiftFormatRuleStudioTests
//

import AppKit
@testable import SwiftFormatRuleStudio
import SwiftFormatRuleStudioCore
import SwiftUI
import Testing

@Suite("RuleImpactRow")
@MainActor
struct RuleImpactRowTests {
    /// What the rows on screen asked for.
    private final class Log {
        /// Files whose row was built, noted when the row asks for its expansion.
        var built: Set<String> = []
        /// Diffs asked for, as "rule path".
        var loads: [String] = []
    }

    private static let folder = "/project"

    private static func path(_ index: Int) -> String {
        "\(folder)/File\(index).swift"
    }

    /// A rule affecting files 0..<fileCount, so two rules affect the same files.
    private static func impact(_ ruleID: String, fileCount: Int) -> RuleImpact {
        let files = (0..<fileCount).map { FileImpact(filePath: path($0), findingCount: 1, lines: [1]) }
        return RuleImpact(ruleID: ruleID, fileCount: fileCount, findingCount: fileCount, files: files)
    }

    private static func row(
        _ impact: RuleImpact,
        log: Log,
        isExpanded: Bool = true,
        expandedFiles: Set<String> = [],
        diff: @escaping () async -> [PreviewDiffLine] = { [] }
    ) -> RuleImpactRow {
        RuleImpactRow(
            impact: impact,
            maxFileCount: impact.fileCount,
            rule: nil,
            optionLines: [],
            scanRoot: URL(fileURLWithPath: folder),
            isExpanded: .constant(isExpanded),
            fileExpansion: { path in
                log.built.insert(path)
                return .constant(expandedFiles.contains(path))
            },
            loadDiff: { ruleID, path in
                log.loads.append("\(ruleID) \(path)")
                return await diff()
            }
        )
    }

    /// Lays `rows` out in a window 600 points high, in a scroll view and lazy stack like those of
    /// the Impact and Tune tabs, and scrolls to the rule `target` as Back does.
    private static func host(_ rows: [RuleImpactRow], scrollingTo target: String? = nil) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows, id: \.impact.ruleID) { row in
                        row.padding(.vertical, 4)
                    }
                }
            }
            .task { if let target { proxy.scrollTo(target, anchor: .top) } }
        })
        window.layoutIfNeeded()
        return window
    }

    private static func wait(until condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + .seconds(10)
        while !condition(), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    /// Building every row froze the app for seconds with thousands of files.
    @Test("Expanding a rule builds only the file rows near the ones in view")
    func buildsVisibleRows() {
        let log = Log()
        let window = Self.host([Self.row(Self.impact("indent", fileCount: 1_000), log: log)])
        defer { window.close() }
        #expect(log.built.contains(Self.path(0)))
        #expect(log.built.count < 200)
    }

    /// The file rows stand next to the rule's `DisclosureGroup`, so it doesn't hide them itself.
    @Test("A collapsed rule builds no file rows")
    func collapsedRuleHidesFiles() {
        let log = Log()
        let window = Self.host([Self.row(Self.impact("indent", fileCount: 10), log: log, isExpanded: false)])
        defer { window.close() }
        #expect(log.built.isEmpty)
    }

    @Test("An expanded file shown among many loads its own diff")
    func loadsExpandedFile() async throws {
        let log = Log()
        let impact = Self.impact("indent", fileCount: 1_000)
        let window = Self.host([Self.row(impact, log: log, expandedFiles: [Self.path(1)])])
        defer { window.close() }
        try await Self.wait { !log.loads.isEmpty }
        #expect(log.loads == ["indent \(Self.path(1))"])
    }

    /// With rows known by their path alone, the first rule's rows appeared under the second.
    @Test("Going back to a rule shows its own files, not those of the rule above")
    func showsOwnFilesAfterScrolling() async throws {
        let (first, second) = (Log(), Log())
        let window = Self.host(
            [
                Self.row(Self.impact("indent", fileCount: 300), log: first),
                Self.row(Self.impact("semicolons", fileCount: 30), log: second, expandedFiles: [Self.path(1)]),
            ],
            scrollingTo: "semicolons"
        )
        defer { window.close() }
        try await Self.wait { !second.loads.isEmpty }
        #expect(second.loads == ["semicolons \(Self.path(1))"])
    }

    @Test("A file scrolled away and back while its diff loads still shows the diff")
    func showsDiffAfterScrollingAwayWhileLoading() async throws {
        let log = Log()
        var heldLoads: [CheckedContinuation<Void, Never>] = []
        var cancelledLoads = 0
        let row = Self.row(
            Self.impact("indent", fileCount: 1_000),
            log: log,
            expandedFiles: [Self.path(1)]
        ) {
            // Like the built-in SwiftFormat, goes on to the end when cancelled.
            await withCheckedContinuation { heldLoads.append($0) }
            if Task.isCancelled { cancelledLoads += 1 }
            return PreviewDiffLine.lines(from: UnifiedDiffEngine.computeDiff(before: "a\n", after: "b\n"))
        }
        let window = Self.host([row])
        defer { window.close() }
        try await Self.wait { !heldLoads.isEmpty }

        let list = try #require(Self.scrollViews(in: window.contentView).first)
        Self.scroll(list, to: 2_000)
        // The rows are 31 points high, so this one is now in view.
        try await Self.wait { log.built.contains(Self.path(65)) }
        #expect(log.built.contains(Self.path(65)))
        try await Task.sleep(for: .milliseconds(200))
        Self.scroll(list, to: 0)
        try await Task.sleep(for: .milliseconds(200))
        #expect(Self.scrollViews(in: list.documentView).isEmpty)
        heldLoads.forEach { $0.resume() }
        // The diff scrolls sideways, in a scroll view of its own.
        try await Self.wait { !Self.scrollViews(in: list.documentView).isEmpty }
        #expect(!Self.scrollViews(in: list.documentView).isEmpty)
        #expect(cancelledLoads == 0)
    }

    private static func scroll(_ list: NSScrollView, to offset: CGFloat) {
        list.contentView.scroll(to: NSPoint(x: 0, y: offset))
        list.reflectScrolledClipView(list.contentView)
    }

    private static func scrollViews(in view: NSView?) -> [NSScrollView] {
        guard let view else { return [] }
        if let scrollView = view as? NSScrollView { return [scrollView] }
        return view.subviews.flatMap { scrollViews(in: $0) }
    }
}
