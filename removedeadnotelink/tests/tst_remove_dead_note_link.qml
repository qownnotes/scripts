import QtQuick 2.0
import QtTest 1.3

TestCase {
    name: "RemoveDeadNoteLink"

    property var script

    function test_preserveWorkingLinksAndMarkdown() {
        var existing = "[Keep](../Shared/My%20note.md#heading)";
        var removed = "[Remove](Missing.md)";
        var other = "[Web](https://example.org/article.md) ![Image](image.md)\n";
        var code = "`[Example](example.md)`\n\n~~~md\n[Example](example.md)\n~~~\n";
        var text = "\n" + existing + " " + removed + " text\n" + other + code;
        var opened = 1;
        var written;
        var note = {
            id: 2,
            name: "Original",
            noteText: text,
            fullNoteFileDirPath: "/notes/Projects"
        };
        script = {
            currentNote: function () {
                return {
                    id: opened
                };
            },
            fetchNoteIdsByNoteTextPart: function () {
                return [2];
            },
            fetchNoteById: function () {
                return note;
            },
            fileExists: function (path) {
                return path === "/notes/Projects/../Shared/My note.md";
            },
            setCurrentNote: function () {},
            noteTextEditSelectAll: function () {},
            noteTextEditSelectedText: function () {
                return text;
            },
            noteTextEditWrite: function (value) {
                written = value;
            },
            informationMessageBox: function () {}
        };
        var component = Qt.createComponent("../removedeadnotelink.qml");
        compare(component.status, Component.Ready, component.errorString());
        var action = createTemporaryObject(component, this);
        action.customActionInvoked("RemoveDeadNoteLink");
        compare(written, undefined);

        opened = 2;
        action.customActionInvoked("RemoveDeadNoteLink");
        compare(written, "\n" + existing + "  text\n" + other + code);
    }
}
