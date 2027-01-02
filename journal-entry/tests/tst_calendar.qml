import QtQuick
import QtTest

TestCase {
    name: "JournalCalendar"
    when: windowShown

    function test_selectDateAfterMovingMonth() {
        var component = Qt.createComponent("../calendar-window-qt6.qml");
        if (component.status === Component.Error && /(?:MonthGrid|DayOfWeekRow|WeekNumberColumn) is not a type/.test(component.errorString())) {
            skip("Qt Quick calendar controls are unavailable");
        }
        compare(component.status, Component.Ready, component.errorString());
        var calendar = createTemporaryObject(component, this, {
            displayedMonth: new Date(2026, 11, 1, 12)
        });
        var selected;
        calendar.dateSelected.connect(function (day) {
            selected = day;
        });

        calendar.moveMonth(1);
        compare(calendar.displayedMonth.getFullYear(), 2027);
        compare(calendar.displayedMonth.getMonth(), 0);

        var day = findChild(calendar.contentItem, "journalDate15");
        verify(day !== null);
        tryVerify(function () {
            return day.width > 0 && day.height > 0;
        });
        mouseDoubleClickSequence(day);
        tryVerify(function () {
            return selected !== undefined;
        });
        compare(selected.getFullYear(), 2027);
        compare(selected.getMonth(), 0);
        compare(selected.getDate(), 15);
    }
}
