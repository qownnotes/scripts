import QtQml 2.0
import QOwnNotesTypes 1.0

/**
 * This script sort selected lines in note text edit. It creates an array from selected lines,
 * sorts array and joins it again to output string.
 */

Script {
    function customActionInvoked(identifier) {
        if (identifier != "sortLinesAsc" && identifier != "sortLinesDesc") {
            return;
        }

        // getting selected text from the note text edit
        var text = script.noteTextEditSelectedText();
        if (text === "") {
            return;
        }

        var order = identifier === "sortLinesAsc" ? 1 : -1;
        var lineBreak = text.indexOf("\r\n") === -1 ? "\n" : "\r\n";
        var trailingBreak = /\r?\n$/.test(text) ? lineBreak : "";
        var lines = text.slice(0, text.length - trailingBreak.length).split(/\r?\n/).map(function (line, index) {
            return {
                text: line,
                key: line.toLocaleLowerCase(),
                index: index
            };
        });
        lines.sort(function (a, b) {
            return order * a.key.localeCompare(b.key) || a.index - b.index;
        });
        script.noteTextEditWrite(lines.map(line => line.text).join(lineBreak) + trailingBreak);
    }
    /**
   * Initializes the custom actions
   */
    function init() {
        script.registerCustomAction("sortLinesAsc", "Sort lines ascending", "SortAsc", "view-sort-ascending", true, true);
        script.registerCustomAction("sortLinesDesc", "Sort lines descending", "SortDesc", "view-sort-descending", true, true);
    }
}
