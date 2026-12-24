Feature: The audit of a project
  The audit asks SwiftFormat what it would change in a project, without changing it, and counts what each rule would do.
  SwiftFormat reports its findings as JSON, and sums up how many files it checked. A finding is a place where one rule
  would change the code.

  Rule: The report counts files and findings, for the project and for each rule

    Scenario: Two rules in two files
      Given SwiftFormat reports:
        """json
        [
          {"file": "/project/A.swift", "line": 1, "reason": "Indent code.", "rule_id": "indent"},
          {"file": "/project/A.swift", "line": 7, "reason": "Indent code.", "rule_id": "indent"},
          {"file": "/project/A.swift", "line": 7, "reason": "Remove semicolons.", "rule_id": "semicolons"},
          {"file": "/project/B.swift", "line": 3, "reason": "Indent code.", "rule_id": "indent"}
        ]
        """
      And SwiftFormat sums up "2/5 files require formatting, 1 file skipped."
      When the project is audited
      Then 2 of 5 checked files would change
      And there are 4 findings
      And the rules rank:
        | rule       | files | findings |
        | indent     | 2     | 3        |
        | semicolons | 1     | 1        |
      And indent would change the files:
        | file             | findings | lines |
        | /project/A.swift | 2        | 1, 7  |
        | /project/B.swift | 1        | 3     |

    Scenario: Without a count of the files checked, it is that of the files that would change
      Given SwiftFormat reports:
        """json
        [{"file": "/project/A.swift", "line": 1, "reason": "Indent code.", "rule_id": "indent"}]
        """
      When the project is audited
      Then 1 of 1 checked files would change

    Scenario: No findings
      Given SwiftFormat reports:
        """json
        [

        ]
        """
      And SwiftFormat sums up "0/7 files require formatting."
      When the project is audited
      Then 0 of 7 checked files would change
      And there are 0 findings
      And the project is shown as already formatted

    # SwiftFormat warns that it found no files to check:
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/57
    @undecided
    Scenario: A folder with no Swift files is shown as already formatted
      Given SwiftFormat reports:
        """json
        [

        ]
        """
      And SwiftFormat sums up "0 files formatted."
      When the project is audited
      Then 0 of 0 checked files would change
      And the project is shown as already formatted

    # SwiftFormat repeats some of organizeDeclarations's findings. Should the audit count a repeat?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/56
    @undecided
    Scenario: A finding that is reported twice counts twice
      Given SwiftFormat reports:
        """json
        [
          {"file": "/project/A.swift", "line": 2, "reason": "Organize.", "rule_id": "organizeDeclarations"},
          {"file": "/project/A.swift", "line": 2, "reason": "Organize.", "rule_id": "organizeDeclarations"}
        ]
        """
      When the project is audited
      Then organizeDeclarations would change the files:
        | file             | findings | lines |
        | /project/A.swift | 2        | 2, 2  |

  Rule: What would change most comes first

    Scenario: Rules rank by files, then findings, then name
      Given SwiftFormat reports:
        """json
        [
          {"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "todos"},
          {"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "braces"},
          {"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "semicolons"},
          {"file": "/project/A.swift", "line": 2, "reason": "", "rule_id": "semicolons"},
          {"file": "/project/A.swift", "line": 3, "reason": "", "rule_id": "semicolons"},
          {"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "wrap"},
          {"file": "/project/B.swift", "line": 1, "reason": "", "rule_id": "wrap"}
        ]
        """
      When the project is audited
      Then the rules rank:
        | rule       | files | findings |
        | wrap       | 2     | 2        |
        | semicolons | 1     | 3        |
        | braces     | 1     | 1        |
        | todos      | 1     | 1        |

    Scenario: A rule's files rank by findings, then path, and each lists its lines in order
      Given SwiftFormat reports:
        """json
        [
          {"file": "/project/B.swift", "line": 1, "reason": "", "rule_id": "indent"},
          {"file": "/project/A.swift", "line": 1, "reason": "", "rule_id": "indent"},
          {"file": "/project/C.swift", "line": 9, "reason": "", "rule_id": "indent"},
          {"file": "/project/C.swift", "line": 2, "reason": "", "rule_id": "indent"}
        ]
        """
      When the project is audited
      Then indent would change the files:
        | file             | findings | lines |
        | /project/C.swift | 2        | 2, 9  |
        | /project/A.swift | 1        | 1     |
        | /project/B.swift | 1        | 1     |

  Rule: The audit only checks, with the options of the .swiftformat file

    # 5.10 is the app's own default: without a Swift version, SwiftFormat turns some of its formatting off. The app also
    # passes an empty file as --config, not shown here, so that no other .swiftformat file counts.
    Scenario: What SwiftFormat is run with
      Given the .swiftformat file:
        """
        # house style
        --indent 2
        """
      And SwiftFormat reports:
        """json
        []
        """
      When it is parsed
      And the project is audited
      Then SwiftFormat was run with:
        | --lint          |
        | --reporter      |
        | json            |
        | --swift-version |
        | 5.10            |
        | --indent        |
        | 2               |

  Rule: An audit that didn't work should not be shown as a formatted project

    Scenario: SwiftFormat fails
      Given SwiftFormat fails, saying "error: File not found at /project."
      When the project is audited
      Then the audit fails, saying "SwiftFormat execution failed: error: File not found at /project."

    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/53
    @wip
    Scenario: A report that can't be read
      Given SwiftFormat reports:
        """
        not a report
        """
      And SwiftFormat sums up "3/7 files require formatting."
      When the project is audited
      Then the audit fails

    # The parser's comment says that a malformed entry is skipped, but the report is decoded as a whole, so the
    # project looks formatted. Should the audit skip the entry, and count too little, or fail, and lose the rest?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/54
    @undecided
    Scenario: One malformed entry empties the report
      Given SwiftFormat reports:
        """json
        [
          {"file": "/project/A.swift", "line": 1, "reason": "Indent code.", "rule_id": "indent"},
          {"file": "/project/B.swift", "line": 2, "reason": "Indent code."}
        ]
        """
      And SwiftFormat sums up "2/7 files require formatting."
      When the project is audited
      Then 0 of 7 checked files would change
      And there are 0 findings
      And the project is shown as already formatted
