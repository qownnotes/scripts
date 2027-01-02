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
                script.noteTextEditSelectCurrentLine();
                var toMove = script.noteTextEditSelectedText();
                script.noteTextEditSelectAll();
                var note = script.noteTextEditSelectedText();
                var cursorPositionInLine = cursor - note.indexOf(toMove);

                var noteToLineArray = note.split("\n");
                var editedNoteToLineArray = noteToLineArray.slice();

                for (let i = 0; i < noteToLineArray.length; i++) {
                    if(noteToLineArray[i] == ""){
                        noteToLineArray.splice(i, 1);
                    }
                }
                
                for (let i = 0; i < noteToLineArray.length; i++) {
                    var line = noteToLineArray[i];
                    if(toMove.split(" ").join("").toLowerCase().split("\n").join("") === line.split(" ").join("").toLowerCase() && i > 0){
                        var prevLine = noteToLineArray[i-1];
                        var prevIndex = editedNoteToLineArray.indexOf(prevLine);
                        var curIndex = editedNoteToLineArray.indexOf(line);
                        editedNoteToLineArray[prevIndex] = line;
                        editedNoteToLineArray[curIndex] = prevLine;
                        script.noteTextEditWrite(editedNoteToLineArray.join("\n"));

                        script.noteTextEditSelectAll();
                        note = script.noteTextEditSelectedText();

                        var newCursorPosition = note.indexOf(toMove) + cursorPositionInLine;
                        script.noteTextEditSetCursorPosition(newCursorPosition);

                        return;
                    }
                }
            break;

            case "moveDown":                
                var cursor = script.noteTextEditCursorPosition();
                script.noteTextEditSelectCurrentLine();
                var toMove = script.noteTextEditSelectedText();
                script.noteTextEditSelectAll();
                var note = script.noteTextEditSelectedText();
                var cursorPositionInLine = cursor - note.indexOf(toMove);


                var noteToLineArray = note.split("\n");
                var editedNoteToLineArray = noteToLineArray.slice();

                for (let i = 0; i < noteToLineArray.length; i++) {
                    if(noteToLineArray[i] == ""){
                        noteToLineArray.splice(i, 1);
                    }
                }
                
                for (let i = 0; i < noteToLineArray.length; i++) {
                    var line = noteToLineArray[i];
                    if(toMove.split(" ").join("").split("\n").join("").toLowerCase() === line.split(" ").join("").toLowerCase() && i < noteToLineArray.length - 1){
                        var nextLine = noteToLineArray[i+1];
                        var nextIndex = editedNoteToLineArray.indexOf(nextLine);
                        var curIndex = editedNoteToLineArray.indexOf(line);
                        editedNoteToLineArray[nextIndex] = line;
                        editedNoteToLineArray[curIndex] = nextLine;
                        script.noteTextEditWrite(editedNoteToLineArray.join("\n"));

                        script.noteTextEditSelectAll();
                        note = script.noteTextEditSelectedText();

                        var newCursorPosition = note.indexOf(toMove) + cursorPositionInLine;
                        script.noteTextEditSetCursorPosition(newCursorPosition);
                        return;
                    }
                }
            break;
        }
    }
}
