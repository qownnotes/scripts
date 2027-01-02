import QtQml 2.0

/**
 * This script allows to select or cut
 * the current section (i.e. at the current cursor position)
 *
 */
QtObject {
    // Setting the actions
    function customActionInvoked(identifier) {
        if (identifier != "selectCurrentSection" && identifier != "cutCurrentSection")
            return;

        var currentPos = script.noteTextEditCursorPosition();
        var selectionStart = script.noteTextEditSelectionStart();
        var selectionEnd = script.noteTextEditSelectionEnd();
        script.noteTextEditSelectAll();
        var noteText = script.noteTextEditSelectedText();
        var start = -1;
        var end = noteText.length;
        var level = 0;
        var fence = "";
        var markdown = /^ {0,3}(?:(#{1,6})(?=[ \t]|\r?$)|(`{3,}|~{3,})([^\r\n]*))/gm;
        var match;

        while ((match = markdown.exec(noteText)) !== null) {
            if (match[2]) {
                var marker = match[2];
                if (!fence && (marker[0] === "~" || match[3].indexOf("`") === -1)) {
                    fence = marker;
                } else if (fence && marker[0] === fence[0] && marker.length >= fence.length && match[3].trim() === "") {
                    fence = "";
                }
            } else if (!fence) {
                if (match.index <= currentPos) {
                    start = match.index;
                    level = match[1].length;
                } else if (start !== -1 && match[1].length <= level) {
                    end = match.index;
                    break;
                }
            }
        }
        if (start === -1) {
            var anchor = currentPos === selectionStart ? selectionEnd : selectionStart;
            script.noteTextEditSetSelection(anchor, currentPos);
            return;
        }

        script.noteTextEditSetSelection(start, end);
        if (identifier === "cutCurrentSection") {
            script.setClipboardText(script.noteTextEditSelectedText());
            script.noteTextEditWrite("");
        }
    }
    // creating icons and menu entries
    function init() {
        script.registerCustomAction("selectCurrentSection", "Select current section", "Select current section", "edit-select-all", true);
        script.registerCustomAction("cutCurrentSection", "Cut current section", "cut current section", "edit-cut", true);
    }
}
