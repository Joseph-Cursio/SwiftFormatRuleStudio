Feature: Saving the .swiftformat file

  An edit in the Config or Rules tab stays in the app until the Save button, or Command-S, writes it to the .swiftformat
  file in the project's folder. In the Tune tab, Enable and Adopt save at once. The previous version is kept beside the
  file as a backup, .swiftformat.<seconds>.backup, named after the time of the save in seconds since 1970. The scenarios
  write * for that number, as it differs each time.

  What an edit does to the text is in editing.feature, and the presets are in presets.feature.

  Rule: The file changes only when it is saved, and then it holds exactly the edited text

    Scenario: An edit reaches the disk when it is saved, and not before
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      When the option "indent" is set to "2"
      Then the file ".swiftformat" holds:
        """
        --indent 4
        """
      And there are unsaved changes
      When the changes are saved
      Then the file ".swiftformat" holds:
        """
        --indent 2
        """
      And there is nothing to save

    # Saving doesn't format any code either.
    Scenario: A save keeps the comments and sections, and changes no other file
      Given a project with the file ".swiftformat":
        """
        # Ask the team first
        --indent 4 # spaces

        [Tests]
        --filter Tests/**
        --indent 8
        """
      And a project with the file "Sources/.swiftformat":
        """
        --indent 4
        """
      And a project with the file "Sources/A.swift":
        """
        let a = 1;
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the file ".swiftformat" holds:
        """
        # Ask the team first
        --indent 2 # spaces

        [Tests]
        --filter Tests/**
        --indent 8
        """
      And the file "Sources/.swiftformat" holds:
        """
        --indent 4
        """
      And the file "Sources/A.swift" holds:
        """
        let a = 1;
        """

    # Without them, git would show every line of the file as changed.
    Scenario: A save keeps a file's Windows line endings
      Given a project with the file ".swiftformat", with Windows line endings:
        """
        # Ask the team first
        --indent 4
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the file ".swiftformat", with Windows line endings, holds:
        """
        # Ask the team first
        --indent 2
        """

    # A git pull or another editor does this. The app doesn't look at the disk again, so its diff shows only the user's
    # own edit, and the other change survives only in the backup. Reverting is another question, in editing.feature.
    # Should the app say so before it replaces a file that has changed since it was opened?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/92
    @undecided
    Scenario: A save replaces what another program has written since the file was opened, without a word
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      When the project is opened
      And the file ".swiftformat" is changed to:
        """
        --indent 4
        --exclude Pods
        """
      And the option "indent" is set to "2"
      And the changes are saved
      Then the file ".swiftformat" holds:
        """
        --indent 2
        """
      And no error is shown
      And a backup of the file holds:
        """
        --indent 4
        --exclude Pods
        """

    # Several projects can share one file like this, and a save changes it for all of them. The scenario runs without the
    # App Sandbox. The app has it, and may only write in the folder that was opened, so there this save would fail.
    Scenario: Saving a linked .swiftformat changes the shared file, and the project still follows it
      Given a project with the file "../shared.swiftformat":
        """
        --indent 4
        """
      And the file ".swiftformat" is a symbolic link to "../shared.swiftformat"
      When the option "indent" is set to "2"
      And the changes are saved
      Then the file "../shared.swiftformat" holds:
        """
        --indent 2
        """
      And a backup of the file holds:
        """
        --indent 4
        """
      And no error is shown
      When the file "../shared.swiftformat" is changed to:
        """
        --indent 8
        """
      Then the file ".swiftformat" holds:
        """
        --indent 8
        """

    # A line that is then added with `echo "--exclude Pods" >> .swiftformat` ends up on the last setting's line.
    # Should the app end a file that it starts with a line break?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/96
    @undecided
    Scenario: A file that the app starts has no line break after its last line
      Given a project with the file "A.swift":
        """
        let a = 1
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the file ".swiftformat" has the lines:
        """
        --indent 2
        """
      And the last line of the file ".swiftformat" has no line break after it

  Rule: The previous version goes in a backup beside the file

    Scenario: The backup holds the file as it was before the save
      Given a project with the file ".swiftformat":
        """
        # Ask the team first
        --indent 4
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the project's files, with * for what differs each time, are ".swiftformat, .swiftformat.*.backup"
      And a backup of the file holds:
        """
        # Ask the team first
        --indent 4
        """

    Scenario: The first save of a project without a .swiftformat makes the file, and no backup
      Given a project with the file "A.swift":
        """
        let a = 1
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the project's files are ".swiftformat, A.swift"
      And the file ".swiftformat" has the lines:
        """
        --indent 2
        """

    # Enable in the Tune tab saves each time, so ten rules turned on there one by one make ten backups. Their names start
    # with a dot, so Finder hides them, but git lists each as a new file. Should the app delete old backups?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/94
    @undecided
    Scenario: A save adds a third backup to two earlier ones, and deletes neither
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      And a project with the file ".swiftformat.1500000000.backup":
        """
        --indent 1
        """
      And a project with the file ".swiftformat.1600000000.backup":
        """
        --indent 3
        """
      When the option "indent" is set to "2"
      And the changes are saved
      Then the project's files, with * for what differs each time, are ".swiftformat, .swiftformat.*.backup, .swiftformat.*.backup, .swiftformat.*.backup"
      And the file ".swiftformat.1500000000.backup" holds:
        """
        --indent 1
        """
      And the file ".swiftformat.1600000000.backup" holds:
        """
        --indent 3
        """
      And a backup of the file holds:
        """
        --indent 4
        """

    # The manual says that the previous version is preserved. Both backups get the same name, so today the second save
    # deletes the first one's backup, and the only one left holds `--indent 2`. Two clicks on Enable in the Tune tab can
    # be that quick.
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/96
    @wip
    Scenario: After two saves in the same second, a backup still holds the original file
      Given a project with the file ".swiftformat":
        """
        # Ask the team first
        --indent 4
        """
      When the option "indent" is set to "2" and saved, then to "3" and saved, in the same second
      Then a backup of the file holds:
        """
        # Ask the team first
        --indent 4
        """

  Rule: A save that fails leaves the file as it was and keeps the edit, and the app shows an error

    The system words the error, in the user's language, so the scenarios check only which file it names.

    Scenario: In a folder that can't be written to, a save changes nothing, and the edit is still there to save
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      And the project's folder can't be written to
      When the option "indent" is set to "2"
      And the changes are saved
      Then the save fails, with a message that names the file ".swiftformat"
      And the project's files are ".swiftformat"
      And the file ".swiftformat" holds:
        """
        --indent 4
        """
      And there are unsaved changes
      And the option "indent" is "2"

    Scenario: After a failed save, the same edit can be saved once the folder can be written to
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      And the project's folder can't be written to
      When the option "indent" is set to "2"
      And the changes are saved
      Then the save fails, with a message that names the file ".swiftformat"
      When the project's folder can be written to again
      And the changes are saved
      Then the file ".swiftformat" holds:
        """
        --indent 2
        """
      And no error is shown
      And there is nothing to save

    # The app writes the text to a file with a long made-up name first. The system's own message names that one, which the
    # user has never seen.
    Scenario: The message for a first save that fails names .swiftformat too, which isn't there yet
      Given a project with the file "A.swift":
        """
        let a = 1
        """
      And the project's folder can't be written to
      When the option "indent" is set to "2"
      And the changes are saved
      Then the save fails, with a message that names the file ".swiftformat"
      And the project's files are "A.swift"
      And there are unsaved changes

    # Locked is a checkbox in Finder's Get Info window. Each further try can leave one more backup. It is locked too, so
    # it has to be unlocked before it can be deleted. Should a save that fails take its backup away again?
    # https://github.com/Joseph-Cursio/SwiftFormatRuleStudio/issues/96
    @undecided
    Scenario: A save over a locked file fails, and leaves a backup in the project
      Given a project with the file ".swiftformat":
        """
        --indent 4
        """
      And the file ".swiftformat" is locked
      When the option "indent" is set to "2"
      And the changes are saved
      Then the save fails, with a message that names the file ".swiftformat"
      And the file ".swiftformat" holds:
        """
        --indent 4
        """
      And the project's files, with * for what differs each time, are ".swiftformat, .swiftformat.*.backup"
      And there are unsaved changes
