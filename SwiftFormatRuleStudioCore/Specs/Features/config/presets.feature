Feature: The presets

  The Presets menu in the Config tab has three starting points for a .swiftformat file: Standard, Compact and
  Opinionated. Choosing one puts its text in the place of the file's, to be edited further or saved.

  The text of Compact, what a preset does to comments and to Windows line endings, and how to revert one are in
  editing.feature.

  Rule: Each preset has the settings that the manual lists for it

    Scenario: Standard sets Swift 5.10 and 4 spaces
      Given no .swiftformat file
      When the preset Standard is applied
      Then the edited file is:
        """
        # Standard — SwiftFormat defaults, 4-space indentation
        --swift-version 5.10
        --indent 4
        """

    # SwiftFormat removes explicit self by default, so `--self remove` changes nothing.
    Scenario: Opinionated sets Swift 5.10, 4 spaces and `--self remove`, and turns on four opt-in rules
      Given no .swiftformat file
      When the preset Opinionated is applied
      Then the edited file is:
        """
        # Opinionated — defaults plus selected opt-in rules
        --swift-version 5.10
        --indent 4
        --self remove
        --enable isEmpty,organizeDeclarations,blankLineAfterSwitchCase,wrapEnumCases
        """

    # Once this is saved, the old version can't be put back in the app, as the Config tab's list of options leaves
    # --swift-version out.
    # Should a preset keep the version that the project has?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/95
    @undecided
    Scenario: A preset sets Swift 5.10 in a file that had a newer version
      Given the .swiftformat file:
        """
        --swift-version 6.1
        --indent 2
        """
      When the preset Standard is applied
      Then the edited file is:
        """
        # Standard — SwiftFormat defaults, 4-space indentation
        --swift-version 5.10
        --indent 4
        """

    # SwiftFormat takes the version in .swiftformat before the one in .swift-version. Swift allows this comma since 6.1,
    # so for 5.10 it is removed. Should a preset leave the version out in a project that has a .swift-version file?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/95
    @undecided
    Scenario: A preset makes swiftformat stop using the version in the project's .swift-version file
      Given a project with the file ".swift-version":
        """
        6.1
        """
      And a project with the file "A.swift":
        """
        print(
            "a",
            "b",
        )
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When the preset Standard is applied
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"
      And the file "A.swift" holds:
        """
        print(
            "a",
            "b"
        )
        """

  Rule: A preset replaces everything that was in the file

    # An edit leaves such a section alone, as editing.feature shows.
    Scenario: A preset removes rule lists, excluded folders and sections with a --filter
      Given the .swiftformat file:
        """
        --exclude Pods
        --disable todos

        [Tests]
        --filter **/Tests/**
        --indent 8
        """
      When it is parsed
      Then the ignored sections are "[Tests]"
      When the preset Standard is applied
      Then the edited file is:
        """
        # Standard — SwiftFormat defaults, 4-space indentation
        --swift-version 5.10
        --indent 4
        """
      And the ignored sections are ""

    Scenario: A second preset leaves nothing of the first
      Given no .swiftformat file
      When the preset Opinionated is applied
      Then the opt-in rule isEmpty is shown on
      When the preset Standard is applied
      Then the edited file is:
        """
        # Standard — SwiftFormat defaults, 4-space indentation
        --swift-version 5.10
        --indent 4
        """
      And the opt-in rule isEmpty is shown off

    # So a file that already has the preset's lines is shown as changed when the preset is chosen again.
    # Should a preset's text end with a line break?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/96
    @undecided
    Scenario: A preset takes away the line break after the file's last line
      Given a project with the file ".swiftformat":
        """
        # Compact — 2-space indentation
        --swift-version 5.10
        --indent 2
        """
      When the preset Compact is applied
      Then there are unsaved changes
      When the changes are saved
      Then the file ".swiftformat" has the lines:
        """
        # Compact — 2-space indentation
        --swift-version 5.10
        --indent 2
        """
      And the last line of the file ".swiftformat" has no line break after it

  Rule: A preset is a starting point: it can be edited, and nothing is written until it is saved

    Scenario: An edit after a preset changes the preset's own line, or adds one below
      Given no .swiftformat file
      When the preset Standard is applied
      And the option "indent" is set to "2"
      And the opt-in rule isEmpty is turned on
      Then the edited file is:
        """
        # Standard — SwiftFormat defaults, 4-space indentation
        --swift-version 5.10
        --indent 2
        --enable isEmpty
        """

    Scenario: The file keeps its old text until the preset is saved, and then the old text is in a backup
      Given a project with the file ".swiftformat":
        """
        # ours
        --indent 8
        """
      When the preset Compact is applied
      Then the project's files are ".swiftformat"
      And the file ".swiftformat" holds:
        """
        # ours
        --indent 8
        """
      When the changes are saved
      Then the file ".swiftformat" has the lines:
        """
        # Compact — 2-space indentation
        --swift-version 5.10
        --indent 2
        """
      And a backup of the file holds:
        """
        # ours
        --indent 8
        """

  Rule: SwiftFormat accepts the file that each preset makes, and formats by it

    Scenario: With the Standard preset, swiftformat indents by 4 spaces
      Given a project with the file ".swiftformat":
        """
        --indent 2
        """
      And a project with the file "A.swift":
        """
        func a() {
          print("a")
        }
        """
      When the preset Standard is applied
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"
      And the file "A.swift" holds:
        """
        func a() {
            print("a")
        }
        """

    Scenario: With the Compact preset, swiftformat indents by 2 spaces
      Given a project with the file "A.swift":
        """
        func a() {
            print("a")
        }
        """
      When the preset Compact is applied
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"
      And the file "A.swift" holds:
        """
        func a() {
          print("a")
        }
        """

    # The four rules, from the top: isEmpty, wrapEnumCases, organizeDeclarations and blankLineAfterSwitchCase.
    Scenario: The Opinionated preset makes swiftformat change code that the Standard preset leaves alone
      Given a project with the file "A.swift":
        """
        func isDone(_ names: [String]) -> Bool {
            names.count == 0
        }

        enum Side {
            case left, right

            func name() -> String {
                switch self {
                case .left:
                    print("left")
                    return "l"
                case .right:
                    return "r"
                }
            }

            static let first = Side.left
        }
        """
      When the preset Standard is applied
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When the preset Opinionated is applied
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"
      And the file "A.swift" holds:
        """
        func isDone(_ names: [String]) -> Bool {
            names.isEmpty
        }

        enum Side {
            case left
            case right

            // MARK: Internal

            static let first = Side.left

            func name() -> String {
                switch self {
                case .left:
                    print("left")
                    return "l"

                case .right:
                    return "r"
                }
            }
        }
        """
