//
//  FileRowsTests.swift
//  SwiftFormatRuleStudioTests
//

import AppKit
@testable import SwiftFormatRuleStudio
import SwiftUI
import Testing
import ViewInspector

@Suite("FileRows")
@MainActor
struct FileRowsTests {
    private static let root = URL(fileURLWithPath: "/project")

    private static func file(_ name: String, in folder: URL = root) -> FileNode {
        FileNode(url: folder.appendingPathComponent(name), name: name, children: nil)
    }

    private static func folder(_ name: String, files: [String]) -> FileNode {
        let url = root.appendingPathComponent(name, isDirectory: true)
        return FileNode(url: url, name: name, children: files.map { file($0, in: url) })
    }

    @Test("Shows folders with their files, then the files beside them")
    func showsTree() throws {
        let nodes = [Self.folder("Sources", files: ["A.swift", "B.swift"]), Self.file("Package.swift")]
        let view = FileRows(nodes: nodes) { _ in .constant(true) }
        let names = try view.inspect().findAll(ViewType.Label.self).map { try $0.title().text().string() }
        #expect(names.sorted() == ["A.swift", "B.swift", "Package.swift", "Sources"])
        #expect(names.last == "Package.swift")
    }

    @Test("A folder opens and closes through its own path")
    func togglesFolder() throws {
        var open: Set<String> = []
        let view = FileRows(nodes: [Self.folder("Sources", files: ["A.swift"])]) { path in
            Binding(get: { open.contains(path) }, set: { if $0 { open.insert(path) } else { open.remove(path) } })
        }
        let group = try view.inspect().find(ViewType.DisclosureGroup.self)
        try group.expand()
        #expect(open == ["/project/Sources"])
        try group.collapse()
        #expect(open.isEmpty)
    }

    /// Rows that aren't exactly one view each made this take over 6 seconds; it takes about 0.1.
    /// The limit is far from both, and on the thread's own time, so a busy machine doesn't matter.
    @Test("A folder with thousands of files is shown without a long wait")
    func showsManyFiles() {
        let nodes = (0..<3_000).map { Self.file("File\($0).swift") }
        let list = List(selection: .constant(URL?.none)) {
            FileRows(nodes: nodes) { _ in .constant(false) }
        }
        .listStyle(.sidebar)
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 600),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }

        let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
        window.contentView = NSHostingView(rootView: list)
        window.layoutIfNeeded()
        let seconds = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1_000_000_000
        #expect(seconds < 2)
        #expect(Self.tableRowCount(in: window.contentView) == nodes.count)
    }

    /// How many rows the list's table has, so that the timing isn't of an empty list.
    private static func tableRowCount(in view: NSView?) -> Int? {
        guard let view else { return nil }
        if let table = view as? NSTableView { return table.numberOfRows }
        return view.subviews.lazy.compactMap { tableRowCount(in: $0) }.first
    }
}
