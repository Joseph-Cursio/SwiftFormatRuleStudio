Feature: The audit and the swiftformat command agree
  The audit says what SwiftFormat would change in a project. A team then runs "swiftformat ." there, in Terminal or on
  its build server, with the .swiftformat file that the app saved. The two should come to the same files, or the audit
  is no guide. Both use the version of SwiftFormat that is built into the app here, so only the settings can differ.

  Several scenarios need a rule that depends on the Swift version. redundantOptionalBinding turns "if let name = name"
  into "if let name", which Swift has had since 5.7. How findings are counted is in "The audit of a project".

  Rule: With one settings file that names the Swift version, the audit lists exactly the files that the command changes

    Scenario: A file that the audit lists is one that swiftformat changes
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --indent 2
        """
      And a project with the file "Sources/A.swift":
        """
        func a() {
            print("a");
        }
        """
      And a project with the file "Sources/B.swift":
        """
        func b() {
          print("b")
        }
        """
      When the project is audited
      Then 1 of 2 checked files would change
      And the rules rank:
        | rule       | files | findings |
        | indent     | 1     | 1        |
        | semicolons | 1     | 1        |
      And indent would change the files:
        | file            | lines |
        | Sources/A.swift | 2     |
      And semicolons would change the files:
        | file            | lines |
        | Sources/A.swift | 2     |
      When "swiftformat ." is run in the project's folder
      Then it changes the files "Sources/A.swift"

    Scenario: With a Swift version in .swiftformat, the audit has nothing left to list once swiftformat has run
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name);
            }
        }
        """
      When "swiftformat ." is run in the project's folder
      Then the file "A.swift" holds:
        """
        func greet(_ name: String?) {
            if let name {
                print(name)
            }
        }
        """
      When the project is audited
      Then 0 of 1 checked files would change
      And the project is shown as already formatted

    Scenario: A folder that the settings exclude is left out by the audit and by swiftformat
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --exclude Generated
        """
      And a project with the file "Generated/A.swift":
        """
        let a = 1;
        """
      And a project with the file "Sources/B.swift":
        """
        let b = 2;
        """
      When the project is audited
      Then 1 of 1 checked files would change
      And semicolons would change the files:
        | file            | lines |
        | Sources/B.swift | 1     |
      When "swiftformat ." is run in the project's folder
      Then it changes the files "Sources/B.swift"

  Rule: The audit counts changes to the settings that aren't saved, and the command sees them once they are

    Scenario: An unsaved change of indent is in the audit, and swiftformat uses it after it is saved
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --indent 4
        """
      And a project with the file "A.swift":
        """
        func a() {
            print("a")
        }
        """
      When the option "indent" is set to "2"
      And the project is audited
      Then indent would change the files:
        | file    | lines |
        | A.swift | 2     |
      When "swiftformat ." is run in the project's folder
      Then it changes the files ""
      When the changes are saved
      And "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"
      And the file "A.swift" holds:
        """
        func a() {
          print("a")
        }
        """

  Rule: The audit writes nothing in the project

    Scenario: An audit that lists a change leaves the file as it is, and swiftformat makes the change
      Given a project with the file "A.swift":
        """
        let a = 1;
        """
      When the project is audited
      Then semicolons would change the files:
        | file    | lines |
        | A.swift | 1     |
      And the file "A.swift" holds:
        """
        let a = 1;
        """
      And the project's files are "A.swift"
      When "swiftformat ." is run in the project's folder
      Then the file "A.swift" holds:
        """
        let a = 1
        """

  Rule: The audit checks the code for the Swift version that the command would use

    Scenario Outline: With Swift 5.7 in <file>, the audit and swiftformat both use a rule that needs 5.7
      Given a project with the file "<file>":
        """
        <version>
        """
      And a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name)
            }
        }
        """
      When the project is audited
      Then the rules rank:
        | rule                     | files | findings |
        | redundantOptionalBinding | 1     | 1        |
      When "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"

      Examples: The two files that can name the Swift version
        | file           | version             |
        | .swiftformat   | --swift-version 5.7 |
        | .swift-version | 5.7                 |

    Scenario Outline: With Swift 5.6 in <file>, neither the audit nor swiftformat uses a rule that needs 5.7
      Given a project with the file "<file>":
        """
        <version>
        """
      And a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name);
            }
        }
        """
      When the project is audited
      Then the rules rank:
        | rule       | files | findings |
        | semicolons | 1     | 1        |
      When "swiftformat ." is run in the project's folder
      Then the file "A.swift" holds:
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name)
            }
        }
        """

      Examples: The two files that can name the Swift version
        | file           | version             |
        | .swiftformat   | --swift-version 5.6 |
        | .swift-version | 5.6                 |

    # The app takes 5.10 for a project that names no Swift version, and no screen says so. The command takes none, and
    # leaves out the rules that need one. So the audit lists the same change again, however often the command runs. The
    # user's guide and the manual warn of the opposite, that the audit lists too little. The plan for the app says to
    # pass a version always, one found in the project or asked for. Which should an audit use for a project that names
    # none?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85
    @undecided
    Scenario: With no Swift version anywhere, the audit goes on listing a change that swiftformat doesn't make
      Given a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name);
            }
        }
        """
      When "swiftformat ." is run in the project's folder
      Then the file "A.swift" holds:
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name)
            }
        }
        """
      When the project is audited
      Then the rules rank:
        | rule                     | files | findings |
        | redundantOptionalBinding | 1     | 1        |

    # The manual says that the audit reflects exactly what is set in the Config tab. Today the version in .swift-version
    # wins in the app, so this audit lists nothing. The command ignores .swift-version when .swiftformat has a version.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/83
    @wip
    Scenario: With a Swift version in both files, the audit and swiftformat use the one in .swiftformat
      Given a project with the file ".swift-version":
        """
        5.6
        """
      And a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name)
            }
        }
        """
      When the project is audited
      Then the rules rank:
        | rule                     | files | findings |
        | redundantOptionalBinding | 1     | 1        |
      When "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"

    # The manual gives the audit as the command "swiftformat <path> --lint", which reads .swift-version each time. In
    # the app SwiftFormat reads it once for each folder and remembers it, so today Re-run still uses 5.6, and lists
    # nothing, until the app is restarted.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/84
    @wip
    Scenario: After .swift-version is changed on the disk, the next audit uses the new version
      Given a project with the file ".swift-version":
        """
        5.6
        """
      And a project with the file "A.swift":
        """
        func greet(_ name: String?) {
            if let name = name {
                print(name)
            }
        }
        """
      When the project is audited
      Then the project is shown as already formatted
      When the file ".swift-version" is changed to:
        """
        5.7
        """
      And the project is audited
      Then the rules rank:
        | rule                     | files | findings |
        | redundantOptionalBinding | 1     | 1        |

  Rule: The audit uses the .swiftformat file in the project's own folder, and no other

    # SwiftFormat uses a folder's own .swiftformat for the files there. A comment in the code says that the app leaves
    # them out on purpose, as the Config tab can't show them. The user docs and the screens don't say so. Should the app
    # tell the user that there are settings it leaves out?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/88
    @undecided
    Scenario: The audit lists a file whose folder has a .swiftformat of its own, though swiftformat leaves it as it is
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --indent 4
        """
      And a project with the file "Tests/.swiftformat":
        """
        --indent 2
        """
      And a project with the file "Sources/A.swift":
        """
        func a() {
          print("a")
        }
        """
      And a project with the file "Tests/B.swift":
        """
        func b() {
          print("b")
        }
        """
      When the project is audited
      Then indent would change the files:
        | file            | lines |
        | Sources/A.swift | 2     |
        | Tests/B.swift   | 2     |
      When "swiftformat ." is run in the project's folder
      Then it changes the files "Sources/A.swift"

    # A package in a larger repository may have its settings above it. SwiftFormat looks for them there, and the app
    # opens the package as a project without settings. Should the app tell the user that there are settings above?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/88
    @undecided
    Scenario: The audit misses what swiftformat changes because of a .swiftformat above the project's folder
      Given a project with the file "../.swiftformat":
        """
        --swift-version 5.10
        --indent 2
        """
      And a project with the file "A.swift":
        """
        func a() {
            print("a")
        }
        """
      When the project is audited
      Then 0 of 1 checked files would change
      When "swiftformat ." is run in the project's folder
      Then it changes the files "A.swift"

  Rule: A rule that the built-in SwiftFormat doesn't know stops the whole audit

    Scenario: With an opt-in rule that the built-in SwiftFormat knows, the audit lists what it would change
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --enable isEmpty
        """
      And a project with the file "A.swift":
        """
        print(names.count == 0);
        """
      When the project is audited
      Then the rules rank:
        | rule       | files | findings |
        | isEmpty    | 1     | 1        |
        | semicolons | 1     | 1        |

    # The name is made up, for a rule that a later SwiftFormat has and the built-in one doesn't. The message doesn't say
    # which version the app has, or that a newer one may know the rule, and the app has no switch to take it out. Should
    # the audit leave out a rule it doesn't know, and say so?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/87
    @undecided
    Scenario: With a rule from a later SwiftFormat, the audit fails and lists nothing, not even another rule's change
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --enable isEmptyOrNil
        """
      And a project with the file "A.swift":
        """
        print(names.count == 0);
        """
      When the project is audited
      Then the audit fails, saying "SwiftFormat execution failed: error: Unknown rule 'isEmptyOrNil'. Did you mean 'isEmpty'?"
