import QtQuick 2.0
import QtTest 1.3

TestCase {
    name: "SelectSection"

    property var script

    function test_selectAndCutFirstSection() {
        var section = "# First\n\n```markdown\n# In a code block\n```\n\n## Nested\n\nText.\n\n";
        var rest = "# Second\n\nKeep this.";
        var text = section + rest;
        var selection;
        var clipboard;
        var cursor = 0;
        script = {
            noteTextEditCursorPosition: function () {
                return cursor;
            },
            noteTextEditSelectionStart: function () {
                return cursor;
            },
            noteTextEditSelectionEnd: function () {
                return cursor;
            },
            noteTextEditSelectAll: function () {
                selection = [0, text.length];
            },
            noteTextEditSetSelection: function (start, end) {
                selection = [start, end];
            },
            noteTextEditSelectedText: function () {
                return text.slice(selection[0], selection[1]);
            },
            setClipboardText: function (selectedText) {
                clipboard = selectedText;
            },
            noteTextEditWrite: function (replacement) {
                text = text.slice(0, selection[0]) + replacement + text.slice(selection[1]);
            }
        };
        var component = Qt.createComponent("../select-section.qml");
        compare(component.status, Component.Ready, component.errorString());
        var action = createTemporaryObject(component, this);
        action.customActionInvoked("selectCurrentSection");
        compare(selection, [0, section.length]);

        cursor = section.length;
        action.customActionInvoked("selectCurrentSection");
        compare(selection, [section.length, text.length]);

        cursor = 0;
        action.customActionInvoked("cutCurrentSection");
        compare(clipboard, section);
        compare(text, rest);
    }
}
