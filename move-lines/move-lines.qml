import QtQml 2.0
import QOwnNotesTypes 1.0

Script {
    /**
        * Will be run when the scripting engine initializes
        */
    function init() {
        script.registerCustomAction("moveUp", "Move Up", "Move Up");
        script.registerCustomAction("moveDown", "Move Down", "Move Down");
    }

    function customActionInvoked(identifier) {
        switch (identifier) {
        case "moveUp":
            var cursor = script.noteTextEditCursorPosition();
            var ogCursor = cursor;
            var selectionStart = script.noteTextEditSelectionStart();
            var selectionEnd = script.noteTextEditSelectionEnd();

            script.noteTextEditSelectAll();
            var note = script.noteTextEditSelectedText();
            var noteToLineArray = note.split("\n");
            var characterCount = 0;
            var currentLineIndex = -1;
            var lineStartsArray = [0];
            for (let i = 0; i < noteToLineArray.length; i++) {
                var line = noteToLineArray[i];
                var newCharacterCount = characterCount + line.length + 1;
                lineStartsArray.push(newCharacterCount);

                if (cursor == characterCount && selectionEnd == characterCount && selectionEnd - selectionStart != 0) {
                    currentLineIndex = i - 1;
                    cursor = cursor - 1;
                }
                if (cursor < newCharacterCount && cursor >= characterCount) {
                    currentLineIndex = i;
                }
                characterCount = newCharacterCount;
            }
            var cursorPositionInLine = cursor - lineStartsArray[currentLineIndex];

            var newCursorPosition = cursor;
            if (currentLineIndex != 0 && currentLineIndex != -1) {
                var temp = noteToLineArray[currentLineIndex - 1];
                noteToLineArray[currentLineIndex - 1] = noteToLineArray[currentLineIndex];
                noteToLineArray[currentLineIndex] = temp;
                script.noteTextEditWrite(noteToLineArray.join("\n"));
                var newCursorPosition = lineStartsArray[currentLineIndex - 1] + cursorPositionInLine;
                script.noteTextEditSetCursorPosition(newCursorPosition);

                if (selectionEnd - selectionStart != 0) {
                    script.noteTextEditSelectCurrentLine();
                }
            } else {
                script.noteTextEditSetCursorPosition(newCursorPosition);
                ogCursor == selectionEnd ? script.noteTextEditSetSelection(selectionStart, selectionEnd) : script.noteTextEditSetSelection(selectionEnd, selectionStart);
            }
            break;
        case "moveDown":
            var cursor = script.noteTextEditCursorPosition();
            var ogCursor = cursor;
            var selectionStart = script.noteTextEditSelectionStart();
            var selectionEnd = script.noteTextEditSelectionEnd();

            script.noteTextEditSelectAll();
            var note = script.noteTextEditSelectedText();

            var noteToLineArray = note.split("\n");
            var characterCount = 0;
            var currentLineIndex = -1;
            var lineStartsArray = [0];

            for (let i = 0; i < noteToLineArray.length; i++) {
                var line = noteToLineArray[i];
                var newCharacterCount = characterCount + line.length + 1;
                lineStartsArray.push(newCharacterCount);

                if (cursor == characterCount && selectionEnd == characterCount && selectionEnd - selectionStart != 0) {
                    currentLineIndex = i - 1;
                    cursor = cursor - 1;
                }

                if (cursor < newCharacterCount && cursor >= characterCount) {
                    currentLineIndex = i;
                }
                characterCount = newCharacterCount;
            }
            var cursorPositionInLine = cursor - lineStartsArray[currentLineIndex];

            var newCursorPosition = cursor;
            if (currentLineIndex != (noteToLineArray.length - 1) && currentLineIndex != -1) {
                var temp = noteToLineArray[currentLineIndex + 1];
                noteToLineArray[currentLineIndex + 1] = noteToLineArray[currentLineIndex];
                noteToLineArray[currentLineIndex] = temp;
                script.noteTextEditWrite(noteToLineArray.join("\n"));
                var newCursorPosition = lineStartsArray[currentLineIndex] + temp.length + 1 + cursorPositionInLine;
                script.noteTextEditSetCursorPosition(newCursorPosition);

                if (selectionEnd - selectionStart != 0) {
                    script.noteTextEditSelectCurrentLine();
                }
            } else {
                script.noteTextEditSetCursorPosition(newCursorPosition);
                ogCursor == selectionEnd ? script.noteTextEditSetSelection(selectionStart, selectionEnd) : script.noteTextEditSetSelection(selectionEnd, selectionStart);
            }
            break;
        }
    }
}
