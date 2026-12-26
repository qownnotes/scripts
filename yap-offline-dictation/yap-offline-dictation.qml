import QtQml 2.0
import QOwnNotesTypes 1.0
import "yap-words-helper.js" as YapHelper

/**
 * Local integration with Yap offline dictation and Nextcloud audio-to-text.
 * Reads and writes only Yap's local custom-words.json and read-only dictation history on this computer.
 */
Script {
    property string customDataDir
    property string transcriberUrl

    property variant settingsVariables: [
        {
            "identifier": "customDataDir",
            "name": "Yap data directory (optional)",
            "description": "Leave empty to auto-detect Yap's local data folder on macOS, Windows, or Linux.",
            "type": "string",
            "default": ""
        },
        {
            "identifier": "transcriberUrl",
            "name": "Offline transcriber or Nextcloud Yap URL",
            "description": "URL opened by the 'Transcribe Audio Offline (Yap)' action (default: https://yapapp.cc/audio-to-text, or your Nextcloud /apps/yap/ URL).",
            "type": "string",
            "default": "https://yapapp.cc/audio-to-text"
        }
    ]

    function init() {
        script.registerCustomAction("yapAddWords", "Add Selection or Note Terms to Yap Words", "Yap Words", "audio-input-microphone", true, false, false);
        script.registerCustomAction("yapInsertLatest", "Insert Latest Local Yap Dictation", "Insert Yap", "edit-paste", true, true, false);
        script.registerCustomAction("yapOpenTranscriber", "Transcribe Audio Offline (Yap)", "Yap Audio", "media-record", false, true, false);
    }

    function detectPlatform() {
        if (script.platformIsOSX()) {
            return "macos";
        }
        if (script.platformIsWindows()) {
            return "windows";
        }
        return "linux";
    }

    function readEnv(varName) {
        if (script.platformIsWindows()) {
            var outWin = script.startSynchronousProcess("cmd", ["/c", "echo %" + varName + "%"]);
            var textWin = YapHelper.cleanTerm(outWin);
            return textWin === "%" + varName + "%" ? "" : textWin;
        }
        var outUnix = script.startSynchronousProcess("/bin/sh", ["-c", "printf '%s' \"$" + varName + "\""]);
        return YapHelper.cleanTerm(outUnix);
    }

    function resolveDataDir() {
        var configured = YapHelper.cleanTerm(customDataDir);
        if (configured !== "") {
            return configured.replace(/[\\/]+$/, "");
        }
        var platform = detectPlatform();
        var homeDir = platform === "windows" ? readEnv("USERPROFILE") : readEnv("HOME");
        var appDataDir = platform === "windows" ? readEnv("APPDATA") : "";
        var dirs = YapHelper.candidateDataDirs(platform, homeDir, appDataDir);
        var sep = platform === "windows" ? "\\" : "/";
        for (var i = 0; i < dirs.length; i++) {
            if (script.fileExists(dirs[i] + sep + "custom-words.json") || script.fileExists(dirs[i] + sep + "dictation-history" + sep + "history.sqlite")) {
                return dirs[i];
            }
        }
        return dirs.length > 0 ? dirs[0] : "";
    }

    function syncWordsToYap() {
        var note = script.currentNote();
        var selected = script.noteTextEditSelectedText();
        var tagNames = [];
        if (note && note.tags) {
            for (var i = 0; i < note.tags.length; i++) {
                if (note.tags[i] && note.tags[i].name) {
                    tagNames.push(note.tags[i].name);
                }
            }
        }
        var terms = YapHelper.extractTermsFromNote(note ? note.name : "", tagNames, selected);
        if (terms.length === 0) {
            script.informationMessageBox("Select text or open a note with a title or tags first.", "Yap Offline Dictation");
            return;
        }
        var dir = resolveDataDir();
        if (!dir) {
            script.informationMessageBox("Could not locate Yap's local data directory. Set it in script settings.", "Yap Offline Dictation");
            return;
        }
        var sep = script.platformIsWindows() ? "\\" : "/";
        var wordsFile = dir + sep + "custom-words.json";
        var existing = script.fileExists(wordsFile) ? script.readFromFile(wordsFile) : "";
        try {
            var result = YapHelper.mergeCustomWords(existing, terms);
            if (result.added.length > 0) {
                script.writeToFile(wordsFile, result.json, true);
                script.informationMessageBox("Added " + result.added.length + " term(s) to Yap local Words: " + result.added.join(", "), "Yap Offline Dictation");
            } else {
                script.informationMessageBox("All selected terms are already in Yap local Words (" + result.total + " total).", "Yap Offline Dictation");
            }
        } catch (e) {
            script.log("Yap Offline Dictation error: " + e);
            script.informationMessageBox("Could not update custom-words.json: " + e, "Yap Offline Dictation");
        }
    }

    function insertLatestDictation() {
        var dir = resolveDataDir();
        if (!dir) {
            script.informationMessageBox("Could not locate Yap's local data directory.", "Yap Offline Dictation");
            return;
        }
        var sep = script.platformIsWindows() ? "\\" : "/";
        var dbPath = dir + sep + "dictation-history" + sep + "history.sqlite";
        if (!script.fileExists(dbPath)) {
            script.informationMessageBox("No local Yap dictation history was found at " + dbPath + ". Install Yap from https://yapapp.cc/nextcloud and dictate first.", "Yap Offline Dictation");
            return;
        }
        var sql = "SELECT text FROM dictations WHERE status IN ('inserted','sent','copied') ORDER BY created_at DESC LIMIT 1;";
        var output = script.startSynchronousProcess("sqlite3", ["-readonly", dbPath, sql]);
        var latest = YapHelper.parseLatestDictation(output);
        if (!latest) {
            script.informationMessageBox("No recent local dictation was returned (ensure sqlite3 is available on your PATH).", "Yap Offline Dictation");
            return;
        }
        script.noteTextEditWrite(latest);
    }

    function customActionInvoked(identifier) {
        if (identifier === "yapAddWords") {
            syncWordsToYap();
        } else if (identifier === "yapInsertLatest") {
            insertLatestDictation();
        } else if (identifier === "yapOpenTranscriber") {
            var target = YapHelper.cleanTerm(transcriberUrl) || "https://yapapp.cc/audio-to-text";
            Qt.openUrlExternally(target);
        }
    }
}
