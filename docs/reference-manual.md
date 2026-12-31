# SwiftFormatRuleStudio — Reference Manual

A complete reference for SwiftFormatRuleStudio: its requirements, the tabs and
their controls, rule categories and filters, the option model, built-in presets,
the `.swiftformat` file it reads and writes, export formats, and the underlying
`swiftformat` commands it runs.

For prose explanations see the [User's Guide](users-guide.md); for a guided
walkthrough see the [Tutorial](tutorial.md).

---

## 1. Requirements

| Requirement | Detail |
|---|---|
| Platform | macOS 14 (Sonoma) or later |
| External tool | `swiftformat` on `PATH` (`brew install swiftformat`) |
| Network | None — the app runs entirely locally |

The app does not bundle SwiftFormat. It detects the binary at launch by checking
the common Homebrew (Apple-silicon and Intel) and system install locations. The
detected version and rule count are shown in the status bar.

---

## 2. Tabs

| Tab | Purpose | Needs a project folder? |
|---|---|---|
| Rules | Browse, search, and read rules; toggle a rule in the active config | No (toggling writes to the config opened in the Config tab) |
| Live Preview | Reformat code in memory and view a colored diff | No |
| Config | Edit, preview, and save a project's `.swiftformat` | Yes |
| Audit | Rank rules by how much they'd change a project | Yes |

All tabs share one loaded catalog and one active configuration. Editing the
configuration in **Config** updates **Live Preview** and the next **Audit** run.

---

## 3. Rule browser (Rules tab)

### Filters

| Control | Values | Effect |
|---|---|---|
| Search field | free text | Filters rules by name |
| Availability | All · Default · Opt-in | Filters by default enablement |
| Category | All categories, or one category | Filters by app-assigned category |

`Default` shows rules SwiftFormat applies unless told otherwise. `Opt-in` shows
rules SwiftFormat marks `(disabled)` — off until explicitly enabled. Rules it marks
`(deprecated)` are off too, and only the Config tab lists them.

### Row markers

| Marker | Meaning |
|---|---|
| Dashed-circle icon | Opt-in rule (off by default) |
| "deprecated" label | Rule is deprecated in this SwiftFormat version (off by default) |

### Detail pane

| Element | Source |
|---|---|
| Title + badges | Rule name; `Category`, `Opt-in`, `Deprecated` badges |
| Enabled in config | Toggle that adds/removes the rule in the active config |
| Description | SwiftFormat's `--ruleinfo` summary |
| Related options | Options that tune the rule |
| Example | Before/after diff from `--ruleinfo` (red = removed, green = added) |

---

## 4. Rule categories

SwiftFormat does not expose categories natively; the app assigns each rule to one
of the buckets below for sectioning and filtering.

| Category | Covers |
|---|---|
| **Spacing** | Whitespace, blank lines, and indentation |
| **Wrapping** | Line wrapping and brace placement |
| **Redundancy** | Removing redundant, unused, or unnecessary code |
| **Organization** | Sorting, marks, declaration order, access-control placement, hoisting |
| **Imports** | Import statements |
| **Comments** | Comments, doc comments, file headers, and TODOs |
| **Testing** | Test-specific rules |
| **Idiomatic** | Idiomatic syntax preferences that don't fit the buckets above |

---

## 5. Options (Config tab)

Each SwiftFormat option is rendered with a control chosen by its kind:

| Kind | Control | Notes |
|---|---|---|
| `boolean` | Switch | Stored as `true` / `false` |
| `enumeration` | Pop-up menu | Limited to the option's allowed values |
| `integer` | Text field | Numeric value |
| `list` | Text field | Comma-separated values |
| `string` | Text field | Free text; placeholder shows the default |

### Minimal-config behavior

Setting an option to its default value **removes** it from `.swiftformat`. The
written file therefore contains only deviations from SwiftFormat's defaults.

---

## 6. Built-in presets

Applied from the **Presets** menu in the Config tab. A preset replaces the
current configuration with its starter content.

| Preset | Summary | Contents |
|---|---|---|
| **Standard** | SwiftFormat's defaults with 4-space indentation | `--swift-version 5.10`, `--indent 4` |
| **Compact** | 2-space indentation | `--swift-version 5.10`, `--indent 2` |
| **Opinionated** | Defaults plus selected opt-in rules and explicit-self removal | `--swift-version 5.10`, `--indent 4`, `--self remove`, `--enable isEmpty,organizeDeclarations,blankLineAfterSwitchCase,wrapEnumCases` |

---

## 7. The `.swiftformat` file

SwiftFormat configuration is a flat list of command-line arguments, one per line,
read from a `.swiftformat` file at the project root. The app reads and writes this
format directly.

```
# Comments begin with '#'
--swift-version 5.10
--indent 4
--self remove
--enable isEmpty,organizeDeclarations
--disable redundantReturn
```

| Directive | Meaning |
|---|---|
| `--<option> <value>` | Set a formatting option |
| `--enable <rule>[,<rule>…]` | Turn on opt-in or deprecated rules |
| `--disable <rule>[,<rule>…]` | Turn off default rules |
| `# …` | Comment, on a line of its own or after a value |

A value that has a `#` or a double quote goes in double quotes, with a backslash before each
double quote inside: `--file-macro "#fileID"`. The app adds them when it writes such a value,
and shows values without them. Changing a value keeps the comment after it, and resetting
the option removes both.

A backslash at the end of a line continues the directive on the next line:

```
--disable redundantSelf, \
  todos  # flaky
```

Turning a rule on or off keeps the lines and comments of such a list. Changing an option's value
puts it on one line, with its comments after it. In a file with Windows line endings, SwiftFormat
itself doesn't continue on the next line, so neither does the app.

When a file repeats a list whose order doesn't matter, such as `--acronyms`, SwiftFormat adds the
lines up, and the app shows them as one list. Changing the list puts it on the first of those
lines, with the comments of them all. For any other option, `--modifier-order` included, the last
line counts, and changing it removes the others.

SwiftFormat ignores the case of option and rule names, and still accepts the older option names
that had no hyphens, such as `--maxwidth` for `--max-width`. So does the app. Changing an option
writes the name it has now, and leaves the other lines as they are.

The same goes for options that SwiftFormat has renamed, such as `--wrap-elements`, which is now
`--wrap-collections`, and for `--commas`, now `--trailing-commas`. When a file has both names,
SwiftFormat uses the value of the earlier one, wherever its line is, and so does the app. (In a file
with sections, that goes for each part on its own.) It shows `--commas inline` as `never`, the word
`--trailing-commas` has for it.

A line such as `[Tests]` starts a section. One with a `--filter` has settings for the files it matches:

```
--indent 4

[Tests]
--filter **/Tests/**
--indent 2
```

The app has one set of settings for every file, so it ignores such a section, and an edit leaves it
as it is. Only a preset removes it, as that replaces the whole file. The Config tab lists the
sections it ignores. The audit, the Tune tab and the preview use the other
settings for every file, the ones a section is for included. A section without a `--filter` is for
every file, and the app reads and edits it like the rest of the file.

SwiftFormat reads the lines above the first section, and each section without a `--filter`, on their
own, and lets a later one override an earlier one. So does the app:

- An option has the value of the last one that sets it. This goes for lists such as `--acronyms` too.
  Only `--exclude` and `--unexclude` add up.
- A later `--rules` clears the rule lists above it. Without one, a later `--disable` turns a rule off
  that was enabled above, and a later `--enable` turns one on that was disabled above.

SwiftFormat before 0.64.5 applies the settings of a section to every file, whatever its `--filter`,
unless you pass the file with `--config`.

Options that SwiftFormat takes only on its command line, such as `--output`, `--cache`,
`--report` and `--lint`, don't belong in this file: `swiftformat` refuses a file that has
one. The app keeps such a line in the file but never passes it to SwiftFormat, as some of
them name a file to overwrite. The Config tab lists the lines it ignores.

The app also ignores a `--header` with `{author}`, `{author.name}`, `{author.email}`,
`{created}` or `{created.year}`. SwiftFormat fills those in from `git`, which doesn't run in
the App Sandbox. The audit and preview then leave file headers alone, and the Tune tab
doesn't try the `fileHeader` rule.

### Saving

- **Atomic** — the file is written in full or not at all.
- **Backed up** — the previous version is preserved before overwrite.
- **Linked files** — if `.swiftformat` is a symbolic link, the save changes the file it leads to, and
  so the settings of every project that shares it. macOS lets the app use only the folder you
  opened. If the link leads out of it, the app shows an empty file, and a save fails and changes
  nothing.
- **Shortcut** — ⌘S saves; **Revert** reloads from disk and discards edits.

> **Set `--swift-version`.** Without it, SwiftFormat conservatively disables some
> rules, which makes Live Preview and Audit under-report changes.

---

## 8. Audit report

| Field | Meaning |
|---|---|
| rules | Number of rules with at least one finding |
| files affected | Number of distinct files that would change |
| findings | Total number of individual findings |
| Per-rule impact | Each rule's file count and finding count, ranked and bar-charted by file count |

A project with no findings reports **Already formatted**.

### Export formats

| Format | Extension | Use |
|---|---|---|
| CSV | `.csv` | Import into a spreadsheet |
| HTML | `.html` | Styled, shareable report |

Default export filename: `swiftformat-impact`.

---

## 9. Underlying `swiftformat` commands

The app is a thin UI over these commands. Knowing them helps when reproducing a
result in a terminal or a CI script.

| App feature | Command |
|---|---|
| Detect version (status bar) | `swiftformat --version` |
| Load rule list | `swiftformat --rules` |
| Load a rule's description + example | `swiftformat --ruleinfo <rule>` |
| Load option catalog | `swiftformat --options` |
| Live Preview | `swiftformat stdin <config args>` (source piped to stdin) |
| Audit | `swiftformat <path> --lint <config args>`, run in the folder `<path>` |
| (CLI equivalent) count files that would change | `swiftformat <path> --dryrun` |

`<config args>` are the arguments derived from the active configuration, so the
preview and audit reflect exactly what you've set in the Config tab. SwiftFormat takes a relative
`--exclude` or `--unexclude` from the folder it runs in, so run the audit's command in the project's
folder to get the same files. The preview leaves both options out, so it also shows what the
settings do to a file that the project excludes.

If the path of the project's folder has a `*`, `?`, `[` or `{`, as in `[2025-12] App`, SwiftFormat itself
may crash or exclude nothing. The app handles names and `*`, `**` or `?` in an exclude there. If one has
other characters, such as `{a,b}` or an accented letter, relative excludes may have no effect in such a
folder. A folder whose path has a part like `{a}` can't be audited.

### Exit-code handling

SwiftFormat's `--lint` mode exits `1` when it finds issues, which the app treats
as a successful run with findings (not an error). This is configured through the
shared CLI runner's per-tool success exit codes (`[0, 1]` for SwiftFormat).

---

## 10. Keyboard shortcuts

| Shortcut | Action | Where |
|---|---|---|
| ⌘S | Save configuration | Config tab |

---

## 11. Architecture note

The app's logic lives in the `SwiftFormatRuleStudioCore` Swift package (catalog
loading, parsing, config engine, audit, export), which is independently testable
via `swift test`. The SwiftUI views are thin bindings over that package. CLI
execution (path detection, run/capture, timeout, exit-code policy) is provided by
the shared **LintStudioUI** package's `CLIToolActor`. See
[`implementation-plan.md`](implementation-plan.md) and
[`shared-package-extraction.md`](shared-package-extraction.md) for the full design.

---

## See also

- [User's Guide](users-guide.md)
- [Tutorial](tutorial.md)
