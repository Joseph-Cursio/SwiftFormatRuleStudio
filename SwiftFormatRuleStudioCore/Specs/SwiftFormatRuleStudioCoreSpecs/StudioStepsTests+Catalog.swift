/// The scenarios about what SwiftFormat prints, and categories, each of which says something false.
extension StudioStepsTests {
    static let failingForCatalog: [FailingCase] = [
        FailingCase(
            "a rule with the wrong mark",
            #"""
            Given swiftformat --rules prints:
              """
               todos (disabled)
              """
            Then the rules are:
              | rule  | marked |
              | todos |        |

            """#,
            failsAt: "the rules are:",
            saying: "+ | todos | opt-in |"
        ),
        FailingCase(
            "a rule left out",
            #"""
            Given swiftformat --rules prints:
              """
               todos
               braces
              """
            Then the rules are:
              | rule  | marked |
              | todos |        |

            """#,
            failsAt: "the rules are:",
            saying: "the result has 2 rows"
        ),
        FailingCase(
            "a table that says nothing about the rules",
            #"""
            Given swiftformat --rules prints:
              """
               todos
              """
            Then the rules are:
              | rule  |
              | todos |

            """#,
            failsAt: "the rules are:",
            saying: "no column that says anything"
        ),
        FailingCase(
            "a column the step doesn't know",
            #"""
            Given swiftformat --rules prints:
              """
               todos
              """
            Then the rules are:
              | rule  | colour |
              | todos | red    |

            """#,
            failsAt: "the rules are:",
            saying: "Its columns can be rule, by default, marked."
        ),
        FailingCase(
            "a table that doesn't name the rules first",
            #"""
            Given swiftformat --rules prints:
              """
               todos
              """
            Then the rules are:
              | marked | rule  |
              |        | todos |

            """#,
            failsAt: "the rules are:",
            saying: "first column is \"rule\""
        ),
        FailingCase(
            "rules nothing has printed",
            """
            Then the rules are:
              | rule  | marked |
              | todos |        |

            """,
            failsAt: "the rules are:",
            saying: "Nothing was read yet"
        ),
        FailingCase(
            "another description",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Use correct formatting.
              """
            Then the rule is todos, described as "Fix them."

            """#,
            failsAt: "the rule is todos",
            saying: "Use correct formatting."
        ),
        FailingCase(
            "another option",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Fix.

              Options:

              --self  Self
              """
            Then its options are ""

            """#,
            failsAt: "its options are",
            saying: "[\"--self\"]"
        ),
        FailingCase(
            "another example",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Fix.

              Examples:

              - a
              + b
              """
            Then its example is:
              """
              - a
              """

            """#,
            failsAt: "its example is",
            saying: "+ | + b |"
        ),
        FailingCase(
            "an example where there is none",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Fix.
              """
            Then its example is:
              """
              - a
              """

            """#,
            failsAt: "its example is",
            saying: "The rule has no example."
        ),
        FailingCase(
            "no example where there is one",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Fix.

              Examples:

              - a
              + b
              """
            Then it has no example

            """#,
            failsAt: "it has no example",
            saying: "- a"
        ),
        FailingCase(
            "a wrong description among all rules'",
            #"""
            Given swiftformat --ruleinfo, for the rules "todos", prints:
              """
              todos

              Fix.
              """
            Then the descriptions are:
              | rule  | description |
              | todos | Break.      |

            """#,
            failsAt: "the descriptions are",
            saying: "+ | todos | Fix."
        ),
        FailingCase(
            "a default where there is none",
            #"""
            Given swiftformat --options prints:
              """
              --indent  Spaces
              """
            Then the options are:
              | option   | default |
              | --indent |         |

            """#,
            failsAt: "the options are",
            saying: "(none)"
        ),
        FailingCase(
            "another category",
            """
            Then the rules are in the categories:
              | rule  | category |
              | todos | Spacing  |

            """,
            failsAt: "the rules are in",
            saying: "+ | todos | Comments |"
        ),
        FailingCase(
            "a rule that the table decides",
            """
            Then the rules are in the categories:
              | rule  | category | decided by |
              | todos | Comments | name       |

            """,
            failsAt: "the rules are in",
            saying: "| table"
        ),
        FailingCase(
            "no rules to categorise",
            """
            Then the rules are in the categories:
              | rule  | category |

            """,
            failsAt: "the rules are in",
            saying: "no rows"
        ),
        FailingCase(
            "a table with a column twice",
            #"""
            Given swiftformat --rules prints:
              """
               todos
              """
            Then the rules are:
              | rule  | marked | marked |
              | todos |        |        |

            """#,
            failsAt: "the rules are:",
            saying: "a column twice"
        ),
        FailingCase(
            "another rule's description",
            #"""
            Given swiftformat --ruleinfo todos prints:
              """
              todos

              Fix.
              """
            Then the rule is braces, described as "Fix."

            """#,
            failsAt: "the rule is braces",
            saying: "todos"
        ),
    ]
}
