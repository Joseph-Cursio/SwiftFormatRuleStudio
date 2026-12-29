Feature: Option values that the Tune tab suggests
  Some rules would change a lot with one value of an option, and little or nothing with another. For each rule that
  needs review, the Tune tab tries the values of its options that have a fixed list, and suggests the ones that leave
  fewer changes. If none are left, it says "free win available".

  Adopting a suggestion enables the rule, writes the values and saves the .swiftformat file at once. Which rules are
  tried, and what a free win is, are in free_wins.feature. Where a scenario says what swiftformat --rules prints, the
  app knows only those rules, which keeps the lists short.

  Rule: An option value that would leave a rule fewer changes is suggested, and adopting it enables the rule with it

    Scenario: A suggested option value makes a free win of a rule, and adopting it changes no code
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
         wrapEnumCases (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "Deck.swift":
        """
        enum Suit {
            case hearts, spades
        }

        func isOver() -> Bool {
            cards.count == 0
        }
        """
      When Tune scans the project
      Then the rules to review are:
        | rule          | files | findings |
        | isEmpty       | 1     | 1        |
        | wrapEnumCases | 1     | 1        |
      And Tune suggests:
        | rule          | options                       | changes left |
        | wrapEnumCases | --wrap-enum-cases with-values | 0            |
      When the suggestion for wrapEnumCases is adopted
      Then the file ".swiftformat" holds:
        """
        --swift-version 5.10
        --wrap-enum-cases with-values
        --enable wrapEnumCases
        """
      And the rules to review are:
        | rule    | files | findings |
        | isEmpty | 1     | 1        |
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""

    Scenario: An option value that leaves some changes, but fewer, is suggested with the number that is left
      Given swiftformat --rules prints:
        """
         wrapEnumCases (disabled)
        """
      And a project with the file "Deck.swift":
        """
        enum Card {
            case ace, joker
            case number(Int), picture(String)
        }
        """
      When Tune scans the project
      Then the rules to review are:
        | rule          | files | findings |
        | wrapEnumCases | 1     | 2        |
      And Tune suggests:
        | rule          | options                       | changes left |
        | wrapEnumCases | --wrap-enum-cases with-values | 1            |

    # With always, the other value, the rule would find as much.
    Scenario: No option value is suggested if none leaves the rule fewer changes than the one in the file
      Given swiftformat --rules prints:
        """
         wrapEnumCases (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --wrap-enum-cases with-values
        """
      And a project with the file "Deck.swift":
        """
        enum Card {
            case number(Int), picture(String)
        }
        """
      When Tune scans the project
      Then the rules to review are:
        | rule          | files | findings |
        | wrapEnumCases | 1     | 1        |
      And Tune suggests:
        | rule | options | changes left |

    Scenario: Adopting a value that is SwiftFormat's default takes the option out of the file
      Given swiftformat --rules prints:
        """
         blankLineAfterSwitchCase (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --blank-line-after-switch-case always
        """
      And a project with the file "Deck.swift":
        """
        switch suit {
        case .hearts: print("red")
        case .spades: print("black")
        }
        """
      When Tune scans the project
      Then Tune suggests:
        | rule                     | options                                       | changes left |
        | blankLineAfterSwitchCase | --blank-line-after-switch-case multiline-only | 0            |
      When the suggestion for blankLineAfterSwitchCase is adopted
      Then the file ".swiftformat" holds:
        """
        --swift-version 5.10
        --enable blankLineAfterSwitchCase
        """

    # Today it also suggests a grouping of none for binary, decimal, hex and octal numbers.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/50
    @wip
    Scenario: A value that leaves as many changes as before isn't suggested
      Given swiftformat --rules prints:
        """
         numberFormatting
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --disable numberFormatting
        """
      And a project with the file "Deck.swift":
        """
        let red = 0xff77a5
        """
      When Tune scans the project
      Then Tune suggests:
        | rule             | options                      | changes left |
        | numberFormatting | --hex-literal-case lowercase | 0            |

    # Today the tab calls propertyTypes a "free win available" with --property-types inferred, as the rule alone finds
    # nothing to change then. But redundantType, which is on by default, uses the same option. Once the suggestion is
    # adopted, swiftformat takes `: String` out of Deck.swift.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/89
    @wip
    Scenario: A value isn't suggested if another rule that is on would use it to change a formatted file
      Given swiftformat --rules prints:
        """
         propertyTypes (disabled)
         redundantType
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "Deck.swift":
        """
        struct Deck {
            let name: String = "whist"
            let cards = Cards()
        }
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When Tune scans the project
      Then the rules to review are:
        | rule          | files | findings |
        | propertyTypes | 1     | 1        |
      And Tune suggests:
        | rule | options | changes left |

    # markTypes adds a comment such as `// MARK: - Deck` above types and extensions. With never for both it adds none,
    # so the rule is enabled and does nothing. Should Tune suggest a value that turns off what the rule does?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/90
    @undecided
    Scenario: For markTypes, Tune suggests the two values that stop the rule from marking anything
      Given swiftformat --rules prints:
        """
         markTypes (disabled)
        """
      And a project with the file "Deck.swift":
        """
        struct Deck {
            var cards = 52
        }

        extension Deck: Equatable {}
        """
      When Tune scans the project
      Then Tune suggests:
        | rule      | options                                     | changes left |
        | markTypes | --mark-extensions never, --mark-types never | 0            |
