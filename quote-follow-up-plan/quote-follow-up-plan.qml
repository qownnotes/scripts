import QtQml 2.0
import QOwnNotesTypes 1.0

Script {
    function init() {
        script.registerCustomAction("quoteFollowUpPlan", "Quote Follow-Up Plan", "Follow-Up Plan");
    }

    function pad(n) {
        return (n < 10 ? "0" : "") + n;
    }

    function formatDate(d) {
        return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate());
    }

    function parseDate(text) {
        var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text);
        if (!m) return null;
        var y = parseInt(m[1], 10), mo = parseInt(m[2], 10), da = parseInt(m[3], 10);
        var d = new Date(y, mo - 1, da);
        if (d.getFullYear() !== y || d.getMonth() !== mo - 1 || d.getDate() !== da) return null;
        return d;
    }

    function addDays(d, days) {
        var r = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        r.setDate(r.getDate() + days);
        return r;
    }

    function customActionInvoked(identifier) {
        if (identifier !== "quoteFollowUpPlan") return;

        var today = formatDate(new Date());
        var dateText = script.inputDialogGetText("Quote Follow-Up Plan",
            "Date you sent the quote (YYYY-MM-DD)", today);
        if (!dateText) return;
        var quoteDate = parseDate(dateText.replace(/^\s+|\s+$/g, ""));
        if (!quoteDate) {
            script.informationMessageBox("Please enter a real date in YYYY-MM-DD format, for example 2026-12-18.", "Quote Follow-Up Plan");
            return;
        }

        var client = script.inputDialogGetText("Quote Follow-Up Plan", "Client name (optional)", "");
        if (client === null) return;
        var project = script.inputDialogGetText("Quote Follow-Up Plan", "Project name (optional)", "");
        if (project === null) return;
        client = client.replace(/^\s+|\s+$/g, "") || "there";
        project = project.replace(/^\s+|\s+$/g, "") || "the project";

        var day2 = formatDate(addDays(quoteDate, 2));
        var day5 = formatDate(addDays(quoteDate, 5));
        var day9 = formatDate(addDays(quoteDate, 9));

        var text = "## Follow-up plan for " + project + " (" + client + ")\n\n"
            + "Quote sent: " + formatDate(quoteDate) + "\n\n"
            + "- Day 2 (" + day2 + "): Hi " + client + ", just checking the quote for " + project
            + " landed well. Happy to walk through any part of it.\n"
            + "- Day 5 (" + day5 + "): Hi " + client + ", one detail on " + project
            + " that may help: [add one useful point]. The quote stays open until [date].\n"
            + "- Day 9 (" + day9 + "): Hi " + client + ", should I keep " + project
            + " on my list, or close it out for now? Either answer is fine.\n";

        script.noteTextEditWrite(text);
    }
}
