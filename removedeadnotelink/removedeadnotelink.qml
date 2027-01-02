import QtQml 2.0

/**
 * This script creates a menu item and a button that search in all notes and remove links to note (MD file) no longer existing (aka dead note-link)
 */

QtObject {
    function customActionInvoked(identifier) {
        switch (identifier) {
        case "RemoveDeadNoteLink":
            var dialogText = "";
            script.fetchNoteIdsByNoteTextPart("").forEach(function (noteId) {
                var note = script.fetchNoteById(noteId);
                var removedLinks = [];
                var newText = removeDeadLinks(note.noteText, note.fullNoteFileDirPath, removedLinks);
                if (removedLinks.length === 0) {
                    return;
                }

                script.setCurrentNote(note);
                if (script.currentNote().id !== note.id) {
                    return;
                }
                script.noteTextEditSelectAll();
                if (script.noteTextEditSelectedText() !== note.noteText) {
                    return;
                }
                script.noteTextEditWrite(newText);
                dialogText += "\n\nNote : " + note.name + "   link(s) removed :\n  - " + removedLinks.join("\n  - ");
            });

            if (dialogText != "") {
                dialogText = "Here's the result of removing dead note-link(s)" + dialogText;
                script.informationMessageBox(dialogText);
            } else {
                script.informationMessageBox("No dead note-link found");
            }
            break;
        }
    }

    function removeDeadLinks(text, noteDirectory, removedLinks) {
        var fence = "";
        return text.split("\n").map(function (line) {
            var fenceMatch = /^ {0,3}(`{3,}|~{3,})(.*)/.exec(line);
            if (fenceMatch) {
                var marker = fenceMatch[1];
                if (!fence && (marker[0] === "~" || fenceMatch[2].indexOf("`") === -1)) {
                    fence = marker;
                } else if (fence && marker[0] === fence[0] && marker.length >= fence.length && fenceMatch[2].trim() === "") {
                    fence = "";
                }
                return line;
            }
            // Leave indented code and ambiguous inline code or escaped links alone.
            if (fence || /^(?: {4}|\t)|[`\\]/.test(line)) {
                return line;
            }

            return line.replace(/!?\[[^\[\]\r\n]*\]\(([^()\r\n]+?\.md)(?:#[^()\s]*)?\)/gi, function (link, url) {
                if (link[0] === "!" || /^(?:[a-z][a-z0-9+.-]*:|\/)|[<>?#]/i.test(url)) {
                    return link;
                }

                var path;
                try {
                    path = decodeURIComponent(url);
                } catch (error) {
                    return link;
                }

                if (script.fileExists(noteDirectory + "/" + path)) {
                    return link;
                }
                removedLinks.push(link);
                return "";
            });
        }).join("\n");
    }

    function init() {
        script.registerCustomAction("RemoveDeadNoteLink", "Remove dead links to note", "Remove dead note-link", "bookmark-new", true, false, true);
    }
}
