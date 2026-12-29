/// The scenarios about the Tune tab, each of which says something false.
extension StudioStepsTests {
    /// A project where, of two rules, isEmpty is a free win, and wrapEnumCases needs review unless an option changes.
    private static let tuneProject = #"""
    Given swiftformat --rules prints:
      """
       isEmpty (disabled)
       wrapEnumCases (disabled)
      """
    And a project with the file "Deck.swift":
      """
      enum Suit {
          case hearts, spades
      }
      """
    When Tune scans the project

    """#

    static let failingForTune: [FailingCase] = [
        FailingCase(
            "other counts of rules",
            tuneProject + "Then Tune counts 2 free wins, 0 to review and 2 rules scanned\n",
            failsAt: "Tune counts",
            saying: "actual:   [1, 1, 2]"
        ),
        FailingCase(
            "a rule tried left out",
            tuneProject + "Then the rules tried are \"isEmpty\"\n",
            failsAt: "the rules tried are",
            saying: "[\"isEmpty\", \"wrapEnumCases\"]"
        ),
        FailingCase(
            "a free win that isn't",
            tuneProject + "Then the free wins are \"isEmpty, wrapEnumCases\"\n",
            failsAt: "the free wins are",
            saying: "actual:   [\"isEmpty\"]"
        ),
        FailingCase(
            "free wins of a scan that hasn't run",
            """
            Given a project with the file "Deck.swift":
              \"""
              let deck = 52
              \"""
            When the project is opened
            Then the free wins are ""

            """,
            failsAt: "the free wins are",
            saying: "Tune shows no results. Its state is idle."
        ),
        FailingCase(
            "a rule to review with other counts",
            tuneProject + """
            Then the rules to review are:
              | rule          | files | findings |
              | wrapEnumCases | 1     | 2        |

            """,
            failsAt: "the rules to review are",
            saying: "+ | wrapEnumCases | 1     | 1        |"
        ),
        FailingCase(
            "no suggestion where there is one",
            tuneProject + """
            Then Tune suggests:
              | rule | options |

            """,
            failsAt: "Tune suggests",
            saying: "+ | wrapEnumCases | --wrap-enum-cases with-values |"
        ),
        FailingCase(
            "no results where there are some",
            tuneProject + "Then Tune shows no results\n",
            failsAt: "Tune shows no results",
            saying: "Tune's state is completed, with results for: isEmpty, wrapEnumCases."
        ),
        FailingCase(
            "a free win to enable that isn't one",
            tuneProject + "When the free win wrapEnumCases is enabled\n",
            failsAt: "the free win wrapEnumCases",
            saying: "wrapEnumCases isn't one of the free wins"
        ),
        FailingCase(
            "a suggestion to adopt that isn't there",
            tuneProject + "When the suggestion for isEmpty is adopted\n",
            failsAt: "the suggestion for isEmpty",
            saying: "Tune has no suggestion for isEmpty."
        ),
        FailingCase(
            "a version the menu doesn't have",
            "When Tune's menu is set to \"New since 0.62.0\"\n",
            failsAt: "Tune's menu is set",
            saying: "It has All disabled rules, New since 0.61.1,"
        ),
    ]
}
