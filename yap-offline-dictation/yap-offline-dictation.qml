import QtQml 2.0
import QOwnNotesTypes 1.0
import "yap-words-helper.js" as YapHelper

/**
 * Windows integration between QOwnNotes and Yap desktop dictation.
 * - "Add Selection or Note Terms to Yap Words" reads and atomically updates Yap's local custom-words.json on this PC.
 * - "Insert Latest Local Yap Dictation" reads the latest local dictation from Yap's history.sqlite (requires sqlite3 on PATH).
 * - "Open Audio Transcriber URL (Yap)" opens a configurable web URL in your external browser.
 */
Script {
    property string customDataDir
    property string transcriberUrl

    property variant settingsVariables: [
        {
            "identifier": "customDataDir",
            "name": "Yap data directory (optional)",
            "description": "Leave empty to auto-detect %APPDATA%\\Yap on Windows.",
            "type": "string",
            "default": ""
        },
        {
            "identifier": "transcriberUrl",
            "name": "External audio transcriber URL",
            "description": "Web page opened in your default browser by 'Open Audio Transcriber URL (Yap)'. Defaults to https://yapapp.cc/audio-to-text (which runs browser-local transcription after a first-time model download and logs basic usage events as documented on that page). If you enter another URL, privacy and network behavior depend on that destination.",
            "type": "string",
            "default": "https://yapapp.cc/audio-to-text"
        }
    ]

    function init() {
        script.registerCustomAction("yapAddWords", "Add Selection or Note Terms to Yap Words", "Yap Words", "audio-input-microphone", true, false, false);
        script.registerCustomAction("yapInsertLatest", "Insert Latest Local Yap Dictation", "Insert Yap", "edit-paste", true, true, false);
        script.registerCustomAction("yapOpenTranscriber", "Open Audio Transcriber URL (Yap)", "Yap Audio", "media-record", false, true, false);
    }

    function readWindowsEnv(varName) {
        var outWin = script.startSynchronousProcess("cmd.exe", ["/c", "echo %" + varName + "%"]);
        var textWin = YapHelper.cleanTerm(outWin);
        return textWin === "%" + varName + "%" ? "" : textWin;
    }

    function resolveDataDir() {
        var configured = YapHelper.cleanTerm(customDataDir);
        if (configured !== "") {
            return configured.replace(/[\\/]+$/, "");
        }
        var homeDir = readWindowsEnv("USERPROFILE");
        var appDataDir = readWindowsEnv("APPDATA");
        var dirs = YapHelper.candidateDataDirs("windows", homeDir, appDataDir);
        for (var i = 0; i < dirs.length; i++) {
            if (script.fileExists(dirs[i] + "\\custom-words.json") || script.fileExists(dirs[i] + "\\dictation-history\\history.sqlite")) {
                return dirs[i];
            }
        }
        return dirs.length > 0 ? dirs[0] : "";
    }

    function writeWordsAtomically(wordsFile, jsonPayload) {
        var psScript = YapHelper.buildWindowsAtomicWriteCommand();
        var envelope = YapHelper.buildWriteEnvelope(wordsFile, jsonPayload);
        var output = script.startSynchronousProcess(
            "powershell.exe",
            ["-NoProfile", "-NonInteractive", "-Command", psScript],
            envelope
        );
        return {
            ok: YapHelper.isAtomicWriteSuccess(output),
            output: YapHelper.parseLatestDictation(output)
        };
    }

    function syncWordsToYap() {
        if (!script.platformIsWindows()) {
            script.informationMessageBox("Yap Offline Dictation for QOwnNotes currently supports Windows only.", "Yap Offline Dictation");
            return;
        }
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
        var wordsFile = dir + "\\custom-words.json";
        var fileExists = script.fileExists(wordsFile);
        var existing = fileExists ? script.readFromFile(wordsFile) : "";
        try {
            var result = YapHelper.mergeCustomWords(existing, terms, fileExists);
            if (result.added.length === 0) {
                script.informationMessageBox("All selected terms are already in Yap local Words (" + result.total + " total).", "Yap Offline Dictation");
                return;
            }
            var writeOutcome = writeWordsAtomically(wordsFile, result.json);
            if (!writeOutcome.ok) {
                script.log("Yap Offline Dictation atomic write failed: " + writeOutcome.output);
                script.informationMessageBox("Could not atomically save custom-words.json. Your existing vocabulary was left unchanged.", "Yap Offline Dictation");
                return;
            }
            script.informationMessageBox("Added " + result.added.length + " term(s) to Yap local Words: " + result.added.join(", "), "Yap Offline Dictation");
        } catch (e) {
            script.log("Yap Offline Dictation error: " + e);
            script.informationMessageBox("Could not update custom-words.json: " + e, "Yap Offline Dictation");
        }
    }

    function insertLatestDictation() {
        if (!script.platformIsWindows()) {
            script.informationMessageBox("Yap Offline Dictation for QOwnNotes currently supports Windows only.", "Yap Offline Dictation");
            return;
        }
        var dir = resolveDataDir();
        if (!dir) {
            script.informationMessageBox("Could not locate Yap's local data directory.", "Yap Offline Dictation");
            return;
        }
        var dbPath = dir + "\\dictation-history\\history.sqlite";
        if (!script.fileExists(dbPath)) {
            script.informationMessageBox("No local Yap dictation history was found at " + dbPath + ". Install Yap for Windows from https://yapapp.cc/windows and dictate first.", "Yap Offline Dictation");
            return;
        }
        var sql = "SELECT text FROM dictations WHERE status IN ('inserted','sent','copied') ORDER BY created_at DESC LIMIT 1;";
        var output = script.startSynchronousProcess("sqlite3.exe", ["-readonly", dbPath, sql]);
        var latest = YapHelper.parseLatestDictation(output);
        if (!latest) {
            script.informationMessageBox("No recent local dictation was returned. Ensure sqlite3.exe is installed and available on your Windows PATH.", "Yap Offline Dictation");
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
