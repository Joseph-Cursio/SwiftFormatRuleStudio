/// The scenarios about the audit, each of which says something false.
extension StudioStepsTests {
    static let failingForAudits: [FailingCase] = [
        FailingCase(
            "another number of files",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then 0 of 1 checked files would change

            """#,
            failsAt: "0 of 1",
            saying: "actual:   [1, 1]"
        ),
        FailingCase(
            "another number of findings",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then there are 2 findings

            """#,
            failsAt: "there are 2 findings",
            saying: "actual:   [1]"
        ),
        FailingCase(
            "a rule with other counts",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then the rules rank:
              | rule   | files | findings |
              | indent | 1     | 2        |

            """#,
            failsAt: "the rules rank",
            saying: "+ | indent | 1     | 1        |"
        ),
        FailingCase(
            "a file with other lines",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then indent would change the files:
              | file             | lines |
              | /project/A.swift | 2     |

            """#,
            failsAt: "indent would change",
            saying: "+ | /project/A.swift | 1     |"
        ),
        FailingCase(
            "a rule without findings",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then braces would change the files:
              | file | lines |

            """#,
            failsAt: "braces would change",
            saying: "no findings for the rule braces"
        ),
        FailingCase(
            "a formatted project that isn't",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then the project is shown as already formatted

            """#,
            failsAt: "the project is shown",
            saying: "The report has 1 findings."
        ),
        FailingCase(
            "a failure where there is none",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then the audit fails

            """#,
            failsAt: "the audit fails",
            saying: "Its state is completed."
        ),
        FailingCase(
            "a failure with a message where there is none",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then the audit fails, saying "no"

            """#,
            failsAt: "the audit fails, saying",
            saying: "Its state is completed."
        ),
        FailingCase(
            "another message",
            """
            Given SwiftFormat fails, saying "no"
            When the project is audited
            Then the audit fails, saying "yes"

            """,
            failsAt: "the audit fails, saying",
            saying: "SwiftFormat execution failed: no"
        ),
        FailingCase(
            "a report of an audit that failed",
            """
            Given SwiftFormat fails, saying "no"
            When the project is audited
            Then there are 0 findings

            """,
            failsAt: "there are 0 findings",
            saying: "The audit has no report."
        ),
        FailingCase(
            "a check before the audit",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            Then there are 1 findings

            """#,
            failsAt: "there are 1 findings",
            saying: "There is no audit yet"
        ),
        FailingCase(
            "an audit of nothing",
            """
            When the project is audited

            """,
            failsAt: "the project is audited",
            saying: "Nothing to audit yet"
        ),
        FailingCase(
            "another number of files checked",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then 1 of 2 checked files would change

            """#,
            failsAt: "1 of 2",
            saying: "actual:   [1, 1]"
        ),
        FailingCase(
            "too few findings",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then there are 0 findings

            """#,
            failsAt: "there are 0 findings",
            saying: "actual:   [1]"
        ),
        FailingCase(
            "only part of the message",
            #"""
            Given SwiftFormat fails, saying "no"
            When the project is audited
            Then the audit fails, saying "no"

            """#,
            failsAt: "the audit fails, saying",
            saying: "SwiftFormat execution failed: no"
        ),
        FailingCase(
            "an argument the audit doesn't pass",
            #"""
            Given SwiftFormat reports:
              """
              [{"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"}]
              """
            When the project is audited
            Then SwiftFormat was run with:
              | --lint          |
              | --reporter      |
              | xml             |
              | --swift-version |
              | 5.10            |

            """#,
            failsAt: "SwiftFormat was run with",
            saying: "+ | json"
        ),
    ]
}
