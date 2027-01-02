import QtQml 2.2
import QOwnNotesTypes 1.0

Script {
    function init() {
        // Register custom action for MOC index generation
        script.registerCustomAction("MOC", "Generate MOC", "MOC");
    }

    function customActionInvoked(action) {
        if (action !== "MOC") {
            return;
        }

        var noteIds = script.fetchNoteIdsByNoteTextPart(""); // get all note IDs

        // Build each link line and collect into array
        var listedLinks = [];
        for (var i = 0; i < noteIds.length; i++) {
            var noteId = noteIds[i];
            var noteObj = script.fetchNoteById(noteId);
            var relDir = noteObj.relativeNoteFileDirPath;

            var filePath = relDir ? relDir + "/" + noteObj.fileName : noteObj.fileName;
            var encoded = encodeURIComponent(filePath).replace(/%2F/g, "/").replace(/\(/g, "%28").replace(/\)/g, "%29");
            var pathCell = filePath.replace(/\|/g, "\\|");
            var linkText = noteObj.fileName.replace(/[\\[\]|]/g, "\\$&");

            var line = "|" + pathCell + "  | --->  [" + linkText + "](" + encoded + ")|   ";
            listedLinks.push(line);
        }

        // Sort lines alphabetically
        listedLinks.sort();

        // Assemble new note text
        var noteTextstring = "# Map of Content   \n\n|path |filelink  | \n|---|---| \n" + listedLinks.join("\n") + "\n";

        // Replace entire note content
        script.noteTextEditSelectAll();
        script.noteTextEditWrite(noteTextstring);
        script.log("MOC index generated and sorted successfully.");
    }
}
