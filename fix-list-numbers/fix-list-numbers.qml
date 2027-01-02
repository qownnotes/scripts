import QtQml 2.0

/**
 * This script fixes numbers in ordered list.
 */
QtObject {

    /**
     * This function is invoked when a custom action is triggered
     * in the menu or via button
     *
     * @param identifier string the identifier defined in registerCustomAction
     */
    function customActionInvoked(identifier) {
        if (identifier != 'fixListNumbers') {
            return;
        }

        var text = script.noteTextEditSelectedText();
        var indentGroups = [];
        var numberRegex = /^([ \t]*)\d+\.(?=[ \t]|\r?$)/;

        var mapped = text.split("\n").map(function (line) {
            var match = numberRegex.exec(line);
            if (!match) {
                return line;
            }

            var indentLevel = match[1].replace(/\t/g, "    ").length;
            while (indentGroups.length && indentGroups[indentGroups.length - 1].level > indentLevel) {
                indentGroups.pop();
            }

            var group = indentGroups[indentGroups.length - 1];
            if (!group || group.level < indentLevel) {
                group = {
                    level: indentLevel,
                    number: 1
                };
                indentGroups.push(group);
            }

            return match[1] + group.number++ + "." + line.slice(match[0].length);
        });

        script.noteTextEditWrite(mapped.join("\n"));
    }
    /**
     * Initializes the custom action
     */
    function init() {
        // create a menu entry
        script.registerCustomAction("fixListNumbers", "Fix list numbers", "Dummy", "view-sort-ascending", true, true);
    }
}
