import QtQml 2.0

/**
 * This script creates links to all notes containing the selected text at the end of the current note.
 */
QtObject {
    function customActionInvoked(identifier) {
        switch (identifier) {
        case "Text2link":
            var text = script.noteTextEditSelectedText().trim();
            if (text == "") {
                break;
            }
            var foundNotes = 0;
            var links = [];
            var oldLinks = 0;
            var currentNote = script.currentNote();
            var escapedText = text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
            var wordPattern = new RegExp((/^\w/.test(text) ? "\\b" : "") + escapedText + (/\w$/.test(text) ? "\\b" : ""), "i");

            script.fetchNoteIdsByNoteTextPart(text).forEach(function (noteId) {
                if (currentNote.id === noteId) {
                    return;
                }
                var note = script.fetchNoteById(noteId);
                if (!wordPattern.test(note.noteText)) {
                    return;
                }
                foundNotes += 1;
                var linkPart = "(" + currentNote.getNoteUrlForLinkingToNoteId(noteId) + ")";
                if (currentNote.noteText.indexOf("]" + linkPart) !== -1) {
                    oldLinks += 1;
                } else {
                    var linkTitle = note.name.replace(/[\\[\]]/g, "\\$&");
                    links.push("[" + linkTitle + "]" + linkPart);
                }
            });
            if (links.length > 0) {
                script.noteTextEditSetCursorPosition(-1);
                script.noteTextEditWrite("\n\n" + links.join("\n\n"));
            }
            script.informationMessageBox(foundNotes + " note(s) containing '" + text + "'\n" + oldLinks + " already linked\n" + links.length + " added", "Results");
            break;
        }
    }
    function init() {
        // create the menu entry
        script.registerCustomAction("Text2link", "Create links for all notes containing selected text", "Text 2 link", "bookmark-new", true, false, true);
    }
}
