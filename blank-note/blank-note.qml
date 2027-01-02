import QtQml 2.0
import QOwnNotesTypes 1.0

/**
 * This script creates a custom action to create a new blank note with no headline or other text.
 */
QtObject {
    function customActionInvoked(identifier) {
        if (identifier != "blankNote") {
            return;
        }

        var headline = script.inputDialogGetText("Blank note", "Note title", "").trim();
        if (headline === "") {
            return;
        }
        if (/[\\/\x00-\x1f]/.test(headline) || (script.platformIsWindows() && /[<>:"|?*]/.test(headline))) {
            script.informationMessageBox("The note title contains characters that cannot be used in a file name.", "Blank note");
            return;
        }

        var subFolder = getSubfolder();
        var fileName = headline + ".md";
        var filePath = subFolder.fullPath() + script.dirSeparator() + fileName;
        if (script.fileExists(filePath)) {
            script.informationMessageBox("A note with that file name already exists in this folder.", "Blank note");
            return;
        }
        if (!script.writeToFile(filePath, "")) {
            script.informationMessageBox("Could not create the note at " + filePath, "Blank note");
            return;
        }

        // Force a reload of the note list
        mainWindow.buildNotesIndexAndLoadNoteDirectoryList(true, true);

        var note = script.fetchNoteByFileName(fileName, subFolder.id);
        script.setCurrentNote(note);
        script.log("New blank note created: " + filePath);
    }

    /**
     * This function is invoked when a custom action is triggered
     * in the menu or via button
     *
     * @param identifier string the identifier defined in registerCustomAction
     */

    function getSubfolder() {
        var noteSubFolderQmlObj = Qt.createQmlObject("import QOwnNotesTypes 1.0; NoteSubFolder{}", mainWindow, "noteSubFolder");
        var subFolder = noteSubFolderQmlObj.activeNoteSubFolder();
        noteSubFolderQmlObj.destroy();
        return subFolder;
    }
    /**
     * Initializes the custom action
     */
    function init() {
        script.registerCustomAction("blankNote", "Create a new blank note", "Blank note", "document-new");
    }
}
