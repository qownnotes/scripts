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

    function test_mergeCustomWordsPreservesExistingAndDeclined() {
        var initial = JSON.stringify({
            "words": [
                {
                    "word": "Kowalczyk",
                    "heard": ["Kovalchik"]
                }
            ],
            "declined": [
                {
                    "word": "foo",
                    "heard": "bar"
                }
            ]
        });
        var merged = YapHelper.mergeCustomWords(initial, ["kowalczyk", "Nextcloud", "DSGVO"]);
        compare(merged.added, ["Nextcloud", "DSGVO"]);
        compare(merged.skipped, ["kowalczyk"]);
        compare(merged.total, 3);
        var parsed = JSON.parse(merged.json);
        compare(parsed.words.length, 3);
        compare(parsed.words[0].heard, ["Kovalchik"]);
        compare(parsed.declined.length, 1);
    }

    function test_candidateDataDirs() {
        compare(YapHelper.candidateDataDirs("macos", "/Users/alex/", ""), ["/Users/alex/Library/Application Support/Yap", "/Users/alex/Library/Containers/cc.yapapp.mac/Data/Library/Application Support/Yap"]);
        compare(YapHelper.candidateDataDirs("windows", "C:\\Users\\alex", "C:\\Users\\alex\\AppData\\Roaming"), ["C:\\Users\\alex\\AppData\\Roaming\\Yap"]);
        compare(YapHelper.candidateDataDirs("linux", "/home/alex", ""), ["/home/alex/.config/Yap"]);
    }

    function test_parseLatestDictation() {
        compare(YapHelper.parseLatestDictation("  Client consented to local processing.\r\n"), "Client consented to local processing.");
    }
}
