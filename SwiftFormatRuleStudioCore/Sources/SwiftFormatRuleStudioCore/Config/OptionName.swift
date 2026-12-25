//
//  OptionName.swift
//  SwiftFormatRuleStudio
//

/// The names of options, as SwiftFormat reads them.
///
/// Its options had names without hyphens once, such as `--stripunusedargs` for
/// `--strip-unused-args`, and it still accepts those. It also ignores case.
nonisolated enum OptionName {
    /// The options with a hyphen in their name that SwiftFormat 0.62.1 takes in a `.swiftformat`
    /// file. A test checks the list against the linked version's.
    static let hyphenated: Set<String> = [
        "allow-partial-wrapping", "anonymous-for-each", "asset-literals", "async-capturing",
        "before-marks", "binary-grouping", "blank-line-after-switch-case", "call-site-paren",
        "category-mark", "class-threshold", "closing-paren", "closure-void", "complex-attributes",
        "complex-attrs", "computed-var-attributes", "computed-var-attrs", "cond-assignment",
        "conditional-assignment", "conflict-markers", "date-format", "decimal-grouping",
        "default-test-suite-attributes", "doc-comments", "else-position", "empty-braces",
        "enum-namespaces", "enum-threshold", "equatable-macro", "exponent-case",
        "exponent-grouping", "extension-acl", "extension-length", "extension-mark",
        "extension-threshold", "file-macro", "fraction-grouping", "func-attributes",
        "generic-types", "group-blank-lines", "grouped-extension", "guard-else",
        "guard-like-if-statements", "hex-grouping", "hex-literal-case", "hex-literals",
        "import-grouping", "indent-blank-lines", "indent-case", "indent-strings", "inferred-types",
        "init-coder-nil", "inlined-for-each", "insert-lines", "language-mode", "line-after-marks",
        "line-between-guards", "lint-only", "list-wrap-threshold", "mark-categories",
        "mark-class-threshold", "mark-enum-threshold", "mark-extension-threshold",
        "mark-extensions", "mark-struct-threshold", "mark-types", "markdown-files", "max-width",
        "min-version", "modifier-order", "never-trailing", "nil-init", "no-space-operators",
        "no-wrap-operators", "non-complex-attributes", "non-complex-attrs", "octal-grouping",
        "one-line-for-each", "operator-func", "organization-mode", "organize-types", "pattern-let",
        "prefer-synthesized-init-for-internal-structs", "preserve-acronyms", "preserve-decls",
        "preserved-property-types", "preserved-symbols", "property-types", "redundant-async",
        "redundant-throws", "redundant-type", "remove-lines", "self-required", "short-optionals",
        "single-line-for-each", "smart-tabs", "some-any", "sort-swiftui-properties",
        "sort-swiftui-props", "sorted-patterns", "specifier-order", "stored-var-attributes",
        "stored-var-attrs", "strip-unused-args", "struct-threshold", "suite-name-format",
        "swift-version", "tab-width", "test-case-access-control", "test-case-name-format",
        "throw-capturing", "trailing-closures", "trailing-commas", "trim-whitespace",
        "type-attributes", "type-blank-lines", "type-body-marks", "type-delimiter", "type-mark",
        "type-marks", "type-order", "url-macro", "var-attributes", "visibility-marks",
        "visibility-order", "void-type", "wrap-arguments", "wrap-collections", "wrap-conditions",
        "wrap-effects", "wrap-elements", "wrap-enum-cases", "wrap-parameters", "wrap-return-type",
        "wrap-string-interpolation", "wrap-ternary", "wrap-type-aliases", "xcode-indentation",
        "xctest-symbols", "yoda-swap",
    ]

    private static let currentByOlderName = Dictionary(
        uniqueKeysWithValues: hyphenated.map { ($0.filter { $0 != "-" }, $0) }
    )

    /// The name SwiftFormat has now for the option that a file calls `name`, both without the `--`.
    ///
    /// It follows SwiftFormat's `preprocessArguments`, which doesn't know a name that has only some
    /// of its hyphens. One it doesn't know is only put in lower case.
    static func current(for name: String) -> String {
        let lowercased = name.lowercased()
        return currentByOlderName[lowercased] ?? lowercased
    }
}
