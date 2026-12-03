import QtQuick 2.0
import QtTest 1.3
import "../import-notes.js" as ImportNotes

TestCase {
    name: "VivaldiImportNotes"

    function folder(name, children) {
        return {
            "type": "folder",
            "subject": name,
            "children": children
        };
    }

    function note(name, content) {
        return {
            "type": "note",
            "subject": name,
            "content": content
        };
    }

    function importFixture(root, basePath, rejectCreate, rejectOpen) {
        var activePath = basePath;
        var folders = [basePath];
        var notes = [];
        var messages = [];
        var api = {
            "jumpToNoteSubFolder": function (path) {
                if (path === rejectOpen || folders.indexOf(path) === -1) {
                    return false;
                }
                activePath = path;
                return true;
            },
            "createNote": function (markdown) {
                notes.push([activePath, markdown]);
            },
            "log": function (message) {
                messages.push(message);
            }
        };

        ImportNotes.importItem(root, basePath, api, function (name) {
            var path = activePath === "" ? name : activePath + "/" + name;
            if (path === rejectCreate) {
                return false;
            }
            folders.push(path);
            return true;
        });

        return {
            "folders": folders,
            "notes": notes,
            "messages": messages
        };
    }

    function test_nestedFolders_data() {
        return [
            {
                "tag": "root",
                "base": "",
                "prefix": "Notes"
            },
            {
                "tag": "selected subfolder",
                "base": "Existing/Archive",
                "prefix": "Existing/Archive/Notes"
            },
        ];
    }

    function test_nestedFolders(data) {
        var fixture = folder("Notes", [folder("Work", [folder("2026", [note("Meeting", "Agenda")])]), folder("Personal", [note("Shopping", "Bread")]), note("Overview", "Summary")]);
        var result = importFixture(fixture, data.base);

        compare(result.notes, [[data.prefix + "/Work/2026", "Meeting\n===\nAgenda"], [data.prefix + "/Personal", "Shopping\n===\nBread"], [data.prefix, "Overview\n===\nSummary"]]);
        compare(result.messages, []);
    }

    function test_skipsUnreachableBranches() {
        var fixture = folder("Notes", [folder("Failed:creation", [note("Skip this", "Content")]), folder("Failed navigation", [folder("Nested", [note("Skip this too", "Content")])]), folder("../Outside", [note("Invalid folder", "Content")]), folder("Personal", [note("Keep this", "Content")])]);
        var result = importFixture(fixture, "Existing", "Existing/Notes/Failed:creation", "Existing/Notes/Failed navigation");

        compare(result.folders, ["Existing", "Existing/Notes", "Existing/Notes/Failed navigation", "Existing/Notes/Personal"]);
        compare(result.notes, [["Existing/Notes/Personal", "Keep this\n===\nContent"]]);
        compare(result.messages.length, 3);
    }

    function test_untitledNotesDoNotStopImport() {
        var fixture = folder("Notes", [note("", "Single line"), note("", "\r\nFirst line\r\nSecond line"), note("", ""), note("Later note", "Still imported")]);
        var result = importFixture(fixture, "");

        compare(result.notes, [["Notes", "Single line\n===\nSingle line"], ["Notes", "First line\n===\n\r\nFirst line\r\nSecond line"], ["Notes", "Untitled\n===\n"], ["Notes", "Later note\n===\nStill imported"]]);
        compare(result.messages, []);
    }

    function test_preservesAttachments() {
        var item = note("Title", "Body");
        item.attachments = [
            {
                "content": "data:image/png;base64,abcd"
            },
        ];
        compare(ImportNotes.noteMarkdown(item), "Title\n===\nBody\n\n# Attachments\n\n![attachment0](data:image/png;base64,abcd)\n");
    }
}
