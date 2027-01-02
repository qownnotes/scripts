import QtQuick 2.0
import QtTest 1.3

TestCase {
    name: "FixListNumbers"

    property var script

    function test_renumber_data() {
        return [
            {
                tag: "dedent across multiple levels",
                input: "8. First\n   9. Nested\n      4. Deeper\n7. Second\n   5. New nested list",
                expected: "1. First\n   1. Nested\n      1. Deeper\n2. Second\n   1. New nested list"
            },
            {
                tag: "selection starts inside a list",
                input: "\t7. Nested\n  8. Shallower\n  4. Same level",
                expected: "\t1. Nested\n  1. Shallower\n  2. Same level"
            },
            {
                tag: "non-list numbers and line endings",
                input: "2.3 is a version\r\n10. First\r\n20. Second\r\n",
                expected: "2.3 is a version\r\n1. First\r\n2. Second\r\n"
            }
        ];
    }

    function test_renumber(data) {
        var writtenText;
        script = {
            noteTextEditSelectedText: function () {
                return data.input;
            },
            noteTextEditWrite: function (text) {
                writtenText = text;
            }
        };
        var component = Qt.createComponent("../fix-list-numbers.qml");
        compare(component.status, Component.Ready, component.errorString());
        var action = createTemporaryObject(component, this);
        action.customActionInvoked("fixListNumbers");
        compare(writtenText, data.expected);
    }
}
