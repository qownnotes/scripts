import QtQml 2.0
import QOwnNotesTypes 1.0

/**
 * This script unwraps a paragraph into a single line. Useful for text pasted from PDFs to enable dynamic word wrapping.
 */

Script {
    function customActionInvoked(identifier) {
        if (identifier != "unWrap") {
            return;
        }

        var text = script.noteTextEditSelectedText();
        if (!/[\r\n]/.test(text)) {
            return;
        }
        var lines = text.split(/\r\n?|\n/).map(line => line.trim());
        var result = "";
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i];
            // Remove a hyphen only when a word continues on the following line.
            if (/\S-$/.test(line) && i + 1 < lines.length && /^\S/.test(lines[i + 1])) {
                result += line.slice(0, -1);
            } else if (line !== "") {
                result += line + " ";
            }
        }
        script.noteTextEditWrite(result.trim());
    }
    /**
   * Initializes the custom actions
   */
    function init() {
        script.registerCustomAction("unWrap", "Unwrap Text", "unWrap", "text-field", true, true);
    }
}
