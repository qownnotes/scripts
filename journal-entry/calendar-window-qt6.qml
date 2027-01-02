import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtQuick.Layouts

Window {
    id: win

    property date displayedMonth: new Date()
    signal dateSelected(date day)

    function moveMonth(offset) {
        displayedMonth = new Date(displayedMonth.getFullYear(), displayedMonth.getMonth() + offset, 1, 12);
    }

    height: 380
    title: qsTr("Double click to jump to journal entry")
    visible: true
    width: 380

    Shortcut {
        sequence: "Escape"
        onActivated: win.close()
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: 12
        columns: 2

        RowLayout {
            Layout.columnSpan: 2
            Layout.fillWidth: true

            Button {
                text: qsTr("Previous")
                onClicked: win.moveMonth(-1)
            }
            Label {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: monthGrid.title
            }
            Button {
                text: qsTr("Next")
                onClicked: win.moveMonth(1)
            }
        }

        Item {}
        DayOfWeekRow {
            Layout.fillWidth: true
            locale: monthGrid.locale
        }

        WeekNumberColumn {
            Layout.fillHeight: true
            locale: monthGrid.locale
            month: monthGrid.month
            spacing: monthGrid.spacing
            year: monthGrid.year
        }
        MonthGrid {
            id: monthGrid

            Layout.fillHeight: true
            Layout.fillWidth: true
            month: win.displayedMonth.getMonth()
            year: win.displayedMonth.getFullYear()

            delegate: Label {
                required property var model

                objectName: visible ? "journalDate" + model.day : ""
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                visible: model.month === monthGrid.month
                text: model.day

                MouseArea {
                    anchors.fill: parent
                    onDoubleClicked: win.dateSelected(new Date(monthGrid.year, monthGrid.month, model.day, 12))
                }
            }
        }
    }
}
