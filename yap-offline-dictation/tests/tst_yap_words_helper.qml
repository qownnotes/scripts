import QtQuick 2.0
import QtTest 1.3
import "../yap-words-helper.js" as YapHelper

TestCase {
    name: "YapWordsHelper"

    function test_extractTermsFromSelection() {
        var terms = YapHelper.extractTermsFromNote("Ignored Note", ["TagA"], "DSGVO, Auftragsverarbeitung\nDSGVO");
        compare(terms, ["DSGVO", "Auftragsverarbeitung"]);
    }

    function test_extractTermsFromNoteMetadata() {
        var terms = YapHelper.extractTermsFromNote("Patient Intake SOAP", ["ICD-10", "CBT", "icd-10"], "");
        compare(terms, ["Patient Intake SOAP", "ICD-10", "CBT"]);
    }

    function test_mergeCustomWordsPreservesUnknownFieldsAndLargeDeclined() {
        var declined = [];
        for (var i = 0; i < 2500; i++) {
            declined.push({
                "word": "w" + i,
                "heard": "h" + i,
                "extra": i
            });
        }
        var initial = JSON.stringify({
            "schemaVersion": 2,
            "customMeta": {
                "source": "desktop"
            },
            "words": [
                {
                    "word": "Kowalczyk",
                    "heard": ["Kovalchik"],
                    "note": "preserve-me"
                }
            ],
            "declined": declined
        });
        var merged = YapHelper.mergeCustomWords(initial, ["kowalczyk", "Nextcloud", "DSGVO"], true);
        compare(merged.added, ["Nextcloud", "DSGVO"]);
        compare(merged.skipped, ["kowalczyk"]);
        compare(merged.total, 3);
        compare(merged.declinedTotal, 2500);
        var parsed = JSON.parse(merged.json);
        compare(parsed.schemaVersion, 2);
        compare(parsed.customMeta.source, "desktop");
        compare(parsed.words.length, 3);
        compare(parsed.words[0].heard, ["Kovalchik"]);
        compare(parsed.words[0].note, "preserve-me");
        compare(parsed.declined.length, 2500);
        compare(parsed.declined[0].word, "w0");
        compare(parsed.declined[2499].extra, 2499);
    }

    function test_mergeCustomWordsAbortsOnUnreadableOrInvalidExistingFile() {
        var threwEmpty = false;
        try {
            YapHelper.mergeCustomWords("", ["Nextcloud"], true);
        } catch (e) {
            threwEmpty = true;
        }
        compare(threwEmpty, true);

        var threwMalformed = false;
        try {
            YapHelper.mergeCustomWords("{not valid json", ["Nextcloud"], true);
        } catch (e2) {
            threwMalformed = true;
        }
        compare(threwMalformed, true);

        var threwNonArray = false;
        try {
            YapHelper.mergeCustomWords('{"words":"bad"}', ["Nextcloud"], true);
        } catch (e3) {
            threwNonArray = true;
        }
        compare(threwNonArray, true);
    }

    function test_candidateDataDirsWindows() {
        compare(YapHelper.candidateDataDirs("windows", "C:\\Users\\alex", "C:\\Users\\alex\\AppData\\Roaming"), ["C:\\Users\\alex\\AppData\\Roaming\\Yap"]);
        compare(YapHelper.candidateDataDirs("macos", "/Users/alex/", ""), []);
    }

    function test_writeEnvelopeAndEnvOutputPreserveUnicodeAcrossCodePages() {
        var env = YapHelper.buildWriteEnvelope("C:\\Users\\Jürgen\\AppData\\Roaming\\Yap\\custom-words.json", '{"words":[{"word":"São Paulo","heard":["Krstić"]}]}');
        // Pure ASCII wire encoding survives any Windows OEM code page losslessly
        compare(/[^\x00-\x7f]/.test(env), false);
        var decoded = JSON.parse(env);
        compare(decoded.dest, "C:\\Users\\Jürgen\\AppData\\Roaming\\Yap\\custom-words.json");
        compare(JSON.parse(decoded.json).words[0].word, "São Paulo");
        compare(JSON.parse(decoded.json).words[0].heard[0], "Krstić");

        var envDirs = YapHelper.parseWindowsEnvOutput('{"home":"C:\\\\Users\\\\J\\u00fcrgen","appData":"C:\\\\Users\\\\J\\u00fcrgen\\\\AppData\\\\Roaming"}\r\n');
        compare(envDirs.home, "C:\\Users\\Jürgen");
        compare(envDirs.appData, "C:\\Users\\Jürgen\\AppData\\Roaming");
    }

    function test_parseAtomicWriteOutcomesAndHonestMessages() {
        compare(YapHelper.parseLatestDictation("  Client consented to local processing.\r\n"), "Client consented to local processing.");
        compare(YapHelper.isAtomicWriteSuccess("YAP_WRITE_OK\r\n"), true);
        compare(YapHelper.isAtomicWriteSuccess("YAP_WRITE_RESTORED:ACL error"), false);

        var unchanged = YapHelper.parseAtomicWriteOutcome("YAP_WRITE_UNCHANGED:Access denied\r\n");
        compare(unchanged.status, "unchanged");
        compare(YapHelper.formatAtomicWriteErrorMessage(unchanged).indexOf("left unchanged") >= 0, true);

        var restored = YapHelper.parseAtomicWriteOutcome("YAP_WRITE_RESTORED:ACL failed\r\n");
        compare(restored.status, "restored");
        compare(YapHelper.formatAtomicWriteErrorMessage(restored).indexOf("restored from backup") >= 0, true);

        var retained = YapHelper.parseAtomicWriteOutcome("YAP_WRITE_BACKUP_RETAINED:C:\\Yap\\.custom-words.123.tmp.bak|Locked\r\n");
        compare(retained.status, "backup_retained");
        compare(retained.backupPath, "C:\\Yap\\.custom-words.123.tmp.bak");
        compare(YapHelper.formatAtomicWriteErrorMessage(retained).indexOf("C:\\Yap\\.custom-words.123.tmp.bak") >= 0, true);

        var unknown = YapHelper.parseAtomicWriteOutcome("Access denied");
        compare(unknown.status, "unknown");
        compare(YapHelper.formatAtomicWriteErrorMessage(unknown).indexOf("left unchanged") >= 0, false);
    }
}
