Feature: Free wins in the Tune tab
  SwiftFormat has rules that nobody turned on, and trying each of them by hand takes too long. The Tune tab tries them
  all on the open project. A rule that would change nothing is a free win: "Enabling these changes nothing on this
  project today." The others need review: "These would reformat code."

  Scanning changes no code. Enabling a rule here saves the .swiftformat file at once. Where a scenario says what
  swiftformat --rules prints, the app knows only those rules, which keeps the lists short. SwiftFormat itself does the
  scan. The values it suggests for a rule's options are in option_values.feature, and the rules that a new version of
  SwiftFormat added in new_rules.feature.

  Rule: Only rules that are off are tried, and no deprecated ones

    Scenario: A rule that is off by default is tried, and so is a default rule that the file turns off
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         braces
         isEmpty (disabled)
         semicolons
         sortedImports (deprecated)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --enable isEmpty
        --disable semicolons
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune scans the project
      Then the rules tried are "acronyms, semicolons"

    # The app doesn't pass such a header to SwiftFormat, which would ask git for the author. Without the header,
    # fileHeader would find nothing to do, and look like a free win.
    Scenario: The rule fileHeader isn't tried if its header needs the author's name from git
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         fileHeader
        """
      And a project with the file ".swiftformat":
        """
        --header "Created by {author}"
        --disable fileHeader
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune scans the project
      Then the rules tried are "acronyms"

    Scenario: The rule fileHeader is tried if its header is plain text
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         fileHeader
        """
      And a project with the file ".swiftformat":
        """
        --header "Created by us"
        --disable fileHeader
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune scans the project
      Then the rules tried are "acronyms, fileHeader"

  Rule: A rule that would change nothing is a free win, and any other needs review

    Scenario: Free wins are in order of name, and rules to review by files, then findings, then name
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         blockComments (disabled)
         isEmpty (disabled)
         preferContains (disabled)
         urlMacro (disabled)
         wrapEnumCases (disabled)
        """
      And a project with the file "Deck.swift":
        """
        /* Two of four */
        enum Suit {
            case hearts, spades
        }

        func isOver() -> Bool {
            hearts.count == 0
                && spades.count == 0
        }
        """
      And a project with the file "Table.swift":
        """
        enum Side {
            case left, right
        }

        let imageUrl = "table.png"
        """
      When Tune scans the project
      Then the free wins are "preferContains, urlMacro"
      And the rules to review are:
        | rule          | files | findings |
        | wrapEnumCases | 2     | 2        |
        | isEmpty       | 1     | 2        |
        | acronyms      | 1     | 1        |
        | blockComments | 1     | 1        |

    # Without the option, the rule needs review, as the next scenario shows.
    Scenario: A rule is tried with the options in the .swiftformat file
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
        enum Suit {
            case hearts, spades
        }
        """
      When Tune scans the project
      Then the free wins are "wrapEnumCases"

    Scenario: A rule is tried without an option that was reset, though the saved file still has it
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
        enum Suit {
            case hearts, spades
        }
        """
      When the option "wrap-enum-cases" is reset
      And Tune scans the project
      Then the rules to review are:
        | rule          | files | findings |
        | wrapEnumCases | 1     | 1        |

    # Today isEmpty needs review, as the finding of semicolons counts as its own.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/44
    @wip
    Scenario: A --lint-only line in the .swiftformat file doesn't count against other rules
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
         semicolons
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --lint-only semicolons
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52;
        """
      When Tune scans the project
      Then the free wins are "isEmpty"

    # The brace that Broken.swift lacks stops every try, and the tab takes that for "nothing to change". With the rule
    # on, swiftformat reports the error, but it still rewrites the comment in Deck.swift. The tab has a "Scan failed"
    # screen that it never shows.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/58
    @wip
    Scenario: A syntax error in one file doesn't make a free win of a rule that would change another
      Given swiftformat --rules prints:
        """
         blockComments (disabled)
        """
      And a project with the file "Deck.swift":
        """
        /* All cards */
        let deck = 52
        """
      And a project with the file "Broken.swift":
        """
        func deal() {
        """
      When Tune scans the project
      Then the free wins are ""

  Rule: Enabling free wins saves them in the .swiftformat file, and swiftformat then changes no more than before

    # SwiftFormat 0.62.1, which is built into the app, has 34 rules that are off by default and not deprecated.
    Scenario: Enabling every free win leaves a formatted project as it is
      Given a project with the file ".swiftformat":
        """
        --swift-version 6.0
        """
      And a project with the file "Deck.swift":
        """
        struct Deck {
            var cards: [String] = []

            func isOut() -> Bool {
                cards.count == 0
            }
        }
        """
      When Tune scans the project
      Then Tune counts 33 free wins, 1 to review and 34 rules scanned
      And the rules to review are:
        | rule    | files | findings |
        | isEmpty | 1     | 1        |
      When every free win is enabled
      Then Tune counts 0 free wins, 1 to review and 34 rules scanned
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""

    Scenario: Enabling a rule that needs review changes the files that it was found in, and no others
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 6.0
        """
      And a project with the file "Deck.swift":
        """
        func isOut() -> Bool {
            cards.count == 0
        }
        """
      And a project with the file "Table.swift":
        """
        let table = 4
        """
      When Tune scans the project
      Then the rules to review are:
        | rule    | files | findings |
        | isEmpty | 1     | 1        |
      When the opt-in rule isEmpty is turned on
      And the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "Deck.swift"

    Scenario: A free win that is enabled leaves the list without another scan, and is the only change to the file
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         isEmpty (disabled)
         semicolons
        """
      And a project with the file ".swiftformat":
        """
        # house style
        --swift-version 6.0
        --disable semicolons
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      When Tune scans the project
      Then the free wins are "acronyms, isEmpty, semicolons"
      When the free win isEmpty is enabled
      Then the free wins are "acronyms, semicolons"
      And the file ".swiftformat" holds:
        """
        # house style
        --swift-version 6.0
        --disable semicolons
        --enable isEmpty
        """

    Scenario: Enabling every free win adds the opt-in rules to the file, and takes a default rule off its --disable line
      Given swiftformat --rules prints:
        """
         acronyms (disabled)
         blockComments (disabled)
         isEmpty (disabled)
         semicolons
         todos
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 6.0
        --disable semicolons, todos
        """
      And a project with the file "Deck.swift":
        """
        /* todo shuffle */
        let deck = 52
        """
      When Tune scans the project
      Then the free wins are "acronyms, isEmpty, semicolons, todos"
      When every free win is enabled
      Then the free wins are ""
      And the rules to review are:
        | rule          | files | findings |
        | blockComments | 1     | 1        |
      And the file ".swiftformat" holds:
        """
        --swift-version 6.0
        --enable acronyms,isEmpty
        """

    # Each rule is tried alone, on the code as it is. SwiftFormat's own conditionalAssignment, which is on by default,
    # first makes one assignment of the two, as below. wrapMultilineConditionalAssignment is listed as a free win, but
    # then moves the `if` to a line of its own. docs/audit-redesign.md chose to try rules alone, and says that this is
    # less accurate where rules interact.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/89
    @wip
    Scenario: Enabling the free wins makes no difference to how swiftformat formats a file that isn't formatted yet
      Given swiftformat --rules prints:
        """
         conditionalAssignment
         wrapMultilineConditionalAssignment (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "Deck.swift":
        """
        func show(_ isOut: Bool) {
            let text: String
            if isOut {
                text = "none"
            } else {
                text = "some"
            }
            print(text)
        }
        """
      When Tune scans the project
      And every free win is enabled
      And "swiftformat ." is run in the project's folder
      Then the file "Deck.swift" holds:
        """
        func show(_ isOut: Bool) {
            let text = if isOut {
                "none"
            } else {
                "some"
            }
            print(text)
        }
        """

  Rule: Enabling a rule keeps the project's Swift version

    # Today it adds --swift-version 5.10 to the .swiftformat file, which SwiftFormat follows instead of .swift-version.
    # Swift 5.10 doesn't allow the last comma here, so swiftformat takes it out.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/81
    @wip
    Scenario: Enabling a free win in a project whose .swift-version file says 6.1 changes no code
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
        """
      And a project with the file ".swift-version":
        """
        6.1
        """
      And a project with the file "Deck.swift":
        """
        let highest = max(
            1,
            2,
        )
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When Tune scans the project
      And every free win is enabled
      And "swiftformat ." is run in the project's folder
      Then it changes the files ""

    # SwiftFormat holds back some changes until it knows the version, here to shorten `if let card = card`. So
    # swiftformat itself would find nothing to do here. No screen says that 5.10 was assumed. Should Tune scan without a
    # version, as swiftformat would?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85
    @undecided
    Scenario: In a project that sets no Swift version, a rule that needs one is tried as if it were 5.10
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
         redundantOptionalBinding
        """
      And a project with the file ".swiftformat":
        """
        --disable redundantOptionalBinding
        """
      And a project with the file "Deck.swift":
        """
        func show(_ card: String?) {
            if let card = card {
                print(card)
            }
        }
        """
      When Tune scans the project
      Then the free wins are "isEmpty"
      And the rules to review are:
        | rule                     | files | findings |
        | redundantOptionalBinding | 1     | 1        |

    # The scan assumes 5.10, and saving that makes swiftformat work as the scan did. But SwiftFormat holds back some
    # changes until it knows the version, here to shorten `if let card = card`, and no screen says that 5.10 was
    # assumed. Should the app ask for the version before it scans?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85
    @undecided
    Scenario: In a project that sets no Swift version, enabling a free win sets 5.10, and code can change
      Given swiftformat --rules prints:
        """
         isEmpty (disabled)
        """
      And a project with the file ".swiftformat":
        """
        --max-width 100
        """
      And a project with the file "Deck.swift":
        """
        func show(_ card: String?) {
            if let card = card {
                print(card)
            }
        }
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When Tune scans the project
      And the free win isEmpty is enabled
      Then the file ".swiftformat" holds:
        """
        --max-width 100
        --swift-version 5.10
        --enable isEmpty
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files "Deck.swift"

  Rule: The results are those of the project that is open

    Scenario: Opening another project clears the results of the last one, and the next scan is of the new one
      Given swiftformat --rules prints:
        """
         blockComments (disabled)
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      And a project with the file "../Second/Table.swift":
        """
        /* Seats */
        let table = 4
        """
      When Tune scans the project
      Then the free wins are "blockComments"
      When the project in the folder "../Second" is opened instead
      Then Tune shows no results
      When Tune scans the project
      Then the free wins are ""
      And the rules to review are:
        | rule          | files | findings |
        | blockComments | 1     | 1        |

    # Today the first project's scan goes on, and shows its results under the second one's name. blockComments is then a
    # free win there, though it would change Table.swift, and enabling it saves it in the second project.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/82
    @wip
    Scenario: A scan that ends after another project was opened doesn't show its results in that project
      Given swiftformat --rules prints:
        """
         blockComments (disabled)
        """
      And a project with the file "Deck.swift":
        """
        let deck = 52
        """
      And a project with the file "../Second/Table.swift":
        """
        /* Seats */
        let table = 4
        """
      When Tune starts a scan that is held up
      And the project in the folder "../Second" is opened instead
      And the scan that was held up ends
      Then Tune shows no results
