Feature: Trying the settings on some code in the Preview tab
  The Preview tab runs the SwiftFormat that is built into the app on code that someone pastes, or on a file of the
  project, and shows what it would change. In a diff, a line with "-" goes and a line with "+" comes. Below the code is
  a list of the rules that changed something.

  Rule: The code is formatted with the settings as they are in the app now, saved or not

    Scenario: Pasted code is formatted with the settings of the project's file
      Given the .swiftformat file:
        """
        --indent 2
        --disable semicolons
        """
      When this code is pasted into the Preview tab:
        """
        func greet( ) {
            print("Hi");
        }
        """
      Then the preview's diff is:
        """
        - func greet( ) {
        -     print("Hi");
        + func greet() {
        +   print("Hi");
          }
        """
      And the formatted output is:
        """
        func greet() {
          print("Hi");
        }
        """

    # The file on the disk still says 4, and SwiftFormat would read it by itself if the app let it.
    Scenario: An option that isn't saved yet counts, and the one in the project's file doesn't
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      And a project with the file "Greeting.swift":
        """
        func greet() {
            print("Hi")
        }
        """
      When the option "indent" is set to "2"
      And the file "Greeting.swift" is opened in the Preview tab
      Then the preview's diff is:
        """
          func greet() {
        -     print("Hi")
        +   print("Hi")
          }
        """
      And there are unsaved changes

    Scenario: Turning a rule off takes its changes out of a preview that is already there
      Given the .swiftformat file:
        """
        --swift-version 5.10
        """
      When this code is pasted into the Preview tab:
        """
        let sum = 1+2;
        """
      Then the preview's diff is:
        """
        - let sum = 1+2;
        + let sum = 1 + 2
        """
      When the default rule semicolons is turned off
      Then the preview's diff is:
        """
        - let sum = 1+2;
        + let sum = 1 + 2;
        """

    # `guard let name` without a value needs Swift 5.7.
    Scenario: With Swift 5.6 in the settings, a change that needs a newer Swift isn't made
      Given the .swiftformat file:
        """
        --swift-version 5.6
        """
      When this code is pasted into the Preview tab:
        """
        guard let name = name else { return }
        print(name);
        """
      Then the preview's diff is:
        """
          guard let name = name else { return }
        - print(name);
        + print(name)
        """

    # The reference manual says that the preview shows exactly what is set in the Config tab. Today the version in the
    # .swift-version file wins, so the first line stays as it is, whatever version is set in the app.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/83
    @wip
    Scenario: The Swift version in the settings counts, and the one in the project's .swift-version file doesn't
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        """
      And a project with the file ".swift-version":
        """
        5.6
        """
      And a project with the file "Greeting.swift":
        """
        guard let name = name else { return }
        print(name);
        """
      When the file "Greeting.swift" is opened in the Preview tab
      Then the preview's diff is:
        """
        - guard let name = name else { return }
        - print(name);
        + guard let name else { return }
        + print(name)
        """

    # The user's guide and the reference manual say that the preview shows too few changes without a Swift version, as
    # SwiftFormat then leaves some rules out. It shows more than the command makes: the app passes Swift 5.10 by itself,
    # and no screen says so. Should the app say which version it took?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/85
    @undecided
    Scenario: Without a Swift version in the settings, the preview shows a change that swiftformat doesn't make
      Given a project with the file "Greeting.swift":
        """
        func greet(name: String?) {
            guard let name = name else { return }
            print(name);
        }
        """
      When the file "Greeting.swift" is opened in the Preview tab
      Then the preview's diff is:
        """
          func greet(name: String?) {
        -     guard let name = name else { return }
        -     print(name);
        +     guard let name else { return }
        +     print(name)
          }
        """
      When "swiftformat ." is run in the project's folder
      Then the file "Greeting.swift" holds:
        """
        func greet(name: String?) {
            guard let name = name else { return }
            print(name)
        }
        """

  Rule: The code doesn't have to be a whole file

    Scenario: Statements from inside a function are formatted by themselves
      When this code is pasted into the Preview tab:
        """
        guard  isReady else { return }
        names.forEach{ print($0) }
        """
      Then the preview's diff is:
        """
        - guard  isReady else { return }
        - names.forEach{ print($0) }
        + guard isReady else { return }
        + names.forEach { print($0) }
        """

    Scenario: The cases of a switch are formatted without the switch
      When this code is pasted into the Preview tab:
        """
        case .north: return  "up"
        default: return "down";
        """
      Then the preview's diff is:
        """
        - case .north: return  "up"
        - default: return "down";
        + case .north: return "up"
        + default: return "down"
        """

    # It is SwiftFormat that adds the line break, so that a file ends with one. Few people copy it with a piece of
    # code. In the Rules tab, the note about linebreakAtEndOfFile says that this is "not visible in a code preview".
    # Should the preview leave it out for pasted code, and say "Already formatted" here?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/99
    @undecided
    Scenario: Clean code that is pasted without a line break at its end gets an empty line
      When this code, without a last line break, is pasted into the Preview tab:
        """
        let answer = 42
        """
      Then the preview's diff is:
        """
          let answer = 42
        +
        """
      And the rules triggered are:
        | line | rule                 |
        | 1    | linebreakAtEndOfFile |

  Rule: Code that SwiftFormat can't read gives an error that says where, and no result

    Scenario: A bracket too many is an error that has its line and column
      When this code is pasted into the Preview tab:
        """
        func greet() {
            print("Hi"))
        }
        """
      Then the preview shows an error that mentions "Unexpected token ) at 2:16"

    Scenario: After an error, nothing is left of the result for the code before
      When this code is pasted into the Preview tab:
        """
        print("Hi");
        """
      Then the rules triggered are:
        | line | rule       |
        | 1    | semicolons |
      When this code is pasted into the Preview tab:
        """
        func greet() {
            print("Hi");
        """
      Then the preview shows an error that mentions "Unexpected end of file at 3:1"
      And the preview has no diff and no formatted output
      And no rules are triggered

    Scenario: After broken code is mended, the preview has a result again
      When this code is pasted into the Preview tab:
        """
        func greet() {
            print("Hi");
        """
      Then the preview shows an error that mentions "Unexpected end of file at 3:1"
      When this code is pasted into the Preview tab:
        """
        func greet() {
            print("Hi");
        }
        """
      Then the preview's diff is:
        """
          func greet() {
        -     print("Hi");
        +     print("Hi")
          }
        """

    # The user's guide says that the preview follows what is typed. When the code before was long, SwiftFormat may still
    # be looking for its rules when the new code fails. Today those rules are then listed beside the error, and stay.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/97
    @wip
    Scenario: Broken code that is pasted while SwiftFormat is still busy has no rules of the code before
      When this code is pasted into the Preview tab:
        """
        print("Hi");
        """
      And this code is pasted before SwiftFormat has finished with the last:
        """
        func greet() {
        """
      Then the preview shows an error that mentions "Unexpected end of file at 2:1"
      And no rules are triggered

  Rule: The diff marks the lines that would change, and no others

    Scenario: A line that stays as it is has no mark
      When this code is pasted into the Preview tab:
        """
        let answer = 42;
        let sum = 1 + 2
        """
      Then the preview's diff is:
        """
        - let answer = 42;
        + let answer = 42
          let sum = 1 + 2
        """

    # The user's guide says that the number of changes is that of the lines that would change. The Rules tab says of the
    # rule linebreaks that its effect is "not visible in a code preview". Today every line break counts twice, so the
    # diff has an empty line, marked "-", after each line.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/98
    @wip
    Scenario: Windows line endings add no lines to the diff
      When this code, with Windows line endings, is pasted into the Preview tab:
        """
        let answer = 42;
        let sum = 1 + 2
        """
      Then the preview's diff is:
        """
        - let answer = 42;
        + let answer = 42
          let sum = 1 + 2
        """

  Rule: Every change is listed by its rule, and by its line in the code as it was

    Scenario: A rule that changes two lines is listed for both
      When this code is pasted into the Preview tab:
        """
        let sum = 1+2;
        let answer = 42;
        """
      Then the rules triggered are:
        | line | rule                 |
        | 1    | semicolons           |
        | 1    | spaceAroundOperators |
        | 2    | semicolons           |

    Scenario: A line that a rule adds doesn't move the numbers of the lines below it
      When this code is pasted into the Preview tab:
        """
        import Foundation
        let answer = 42;
        """
      Then the preview's diff is:
        """
          import Foundation
        - let answer = 42;
        +
        + let answer = 42
        """
      And the rules triggered are:
        | line | rule                  |
        | 1    | blankLineAfterImports |
        | 2    | semicolons            |

  Rule: Code is already formatted if the current settings change nothing in it

    Scenario: Code that is indented as the settings say is already formatted
      Given the .swiftformat file:
        """
        --indent 2
        """
      When this code is pasted into the Preview tab:
        """
        func greet() {
          print("Hi")
        }
        """
      Then the preview says that the code is already formatted
      And no rules are triggered

    Scenario: Code that is indented by 2 isn't already formatted if the settings say 4
      Given the .swiftformat file:
        """
        --indent 4
        """
      When this code is pasted into the Preview tab:
        """
        func greet() {
          print("Hi")
        }
        """
      Then the preview's diff is:
        """
          func greet() {
        -   print("Hi")
        +     print("Hi")
          }
        """
      And the rules triggered are:
        | line | rule   |
        | 2    | indent |

  Rule: Any Swift file of the project can be previewed under its own name, and none is changed

    Scenario: Previewing a file writes nothing to the project's folder
      Given a project with the file ".swiftformat":
        """
        --indent 2
        """
      And a project with the file "Sources/Greeting.swift":
        """
        print("Hi");
        """
      When the file "Sources/Greeting.swift" is opened in the Preview tab
      Then the formatted output is:
        """
        print("Hi")
        """
      And the project's files are ".swiftformat, Sources/Greeting.swift"
      And the file "Sources/Greeting.swift" holds:
        """
        print("Hi");
        """
      And the file ".swiftformat" holds:
        """
        --indent 2
        """

    Scenario: If the header setting asks for the file's name, the previewed file gets its own
      Given a project with the file ".swiftformat":
        """
        --header "{file}"
        """
      And a project with the file "Sources/Greeting.swift":
        """
        print("Hi")
        """
      When the file "Sources/Greeting.swift" is opened in the Preview tab
      Then the formatted output is:
        """
        // Greeting.swift

        print("Hi")
        """
      And the rules triggered are:
        | line | rule       |
        | 1    | fileHeader |

    # The user's guide says that an error means that SwiftFormat rejected the code. Here the code is fine, and it is the
    # setting that needs a file. Every piece of pasted code fails, and so does the sample that the tab starts with.
    # Should the preview leave the header out for code that has no file, as it does for a header that needs git?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/99
    @undecided
    Scenario: With the file's name in the header setting, pasted code can't be previewed
      Given the .swiftformat file:
        """
        --header "{file}"
        """
      When this code is pasted into the Preview tab:
        """
        let answer = 42;
        """
      Then the preview shows an error that mentions "Failed to apply {file} template in file header"
      And the preview has no diff and no formatted output

    Scenario: A file that the project excludes is previewed, though swiftformat leaves it alone
      Given a project with the file ".swiftformat":
        """
        --swift-version 5.10
        --exclude **/Generated
        """
      And a project with the file "Generated/Names.swift":
        """
        let names = ["Ann"];
        """
      And a project with the file "Greeting.swift":
        """
        print("Hi");
        """
      When the file "Generated/Names.swift" is opened in the Preview tab
      Then the preview's diff is:
        """
        - let names = ["Ann"];
        + let names = ["Ann"]
        """
      When "swiftformat ." is run in the project's folder
      Then it changes the files "Greeting.swift"
