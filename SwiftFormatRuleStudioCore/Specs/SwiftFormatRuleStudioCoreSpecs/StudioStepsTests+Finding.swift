/// The scenarios about finding a rule and its example, each of which says something false.
extension StudioStepsTests {
    static let failingForFinding: [FailingCase] = [
        FailingCase(
            "a rule missing from the Rules tab",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            Then the Rules tab lists:
              | category | rules  |
              | Spacing  | indent |

            """#,
            failsAt: "the Rules tab lists:",
            saying: "+ | Spacing  | indent, isEmpty |"
        ),
        FailingCase(
            "no match, though a rule is listed",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            When "indent" is typed in the search field
            Then the Rules tab says that no rule matches

            """#,
            failsAt: "the Rules tab says",
            saying: "[[\"Spacing\", \"indent\"]]"
        ),
        FailingCase(
            "another number of rules",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            Then the Rules tab lists 3 rules, each with a description

            """#,
            failsAt: "the Rules tab lists 3",
            saying: "actual:   [2]"
        ),
        FailingCase(
            "a rule without a description",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            Then the Rules tab lists 2 rules, each with a description

            """#,
            failsAt: "the Rules tab lists 2",
            saying: "[\"isEmpty\"]"
        ),
        FailingCase(
            "another category in a rule's details",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            When the rule indent is selected
            Then the rule's details are:
              | detail      | shown    |
              | name        | indent   |
              | category    | Wrapping |
              | marked      |          |
              | description | Indent.  |
              | options     |          |

            """#,
            failsAt: "the rule's details are",
            saying: "+ | category    | Spacing  |"
        ),
        FailingCase(
            "details of a rule before one is selected",
            #"""
            Given a SwiftFormat with the rules:
              | rule    | category | marked | description |
              | indent  | Spacing  |        | Indent.     |
              | isEmpty | Spacing  | opt-in |             |
            Then the rule's details are:
              | detail | shown  |
              | name   | indent |

            """#,
            failsAt: "the rule's details are",
            saying: "No rule is selected"
        ),
        FailingCase(
            "another change of an example",
            #"""
            Given the SwiftFormat that is built into the app
            When the rule urlMacro is selected
            Then the rule's example changes like this:
              """
              - let endpoint = 1
              """

            """#,
            failsAt: "the rule's example changes",
            saying: "+ |   let endpoint = URL(string: \"https://example.com\")! |"
        ),
        FailingCase(
            "the change of an example that is only a note",
            #"""
            Given the SwiftFormat that is built into the app
            When the rule linebreaks is selected
            Then the rule's example changes like this:
              """
              - let a = 1
              """

            """#,
            failsAt: "the rule's example changes",
            saying: "The rule has no example that can be formatted: note("
        ),
        FailingCase(
            "a rule whose example doesn't change, left out",
            #"""
            Given the SwiftFormat that is built into the app
            When "urlMacro" is typed in the search field
            Then the example of every listed rule changes, but for:
              | rule | shown |

            """#,
            failsAt: "the example of every listed rule",
            saying: "+ | urlMacro | hint  |"
        ),
    ]
}
