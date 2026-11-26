import QtQuick
import qs.Common
import qs.Widgets

// A round corner button of the detail card.
Rectangle {
    id: btn
    required property PaperColors paper
    property string icon: ""
    property bool danger: false
    property bool active: false
    // Armed, a danger button wears the error colour, as the menu's entry does
    readonly property color tone: danger ? Theme.error : Theme.primary
    signal clicked

    width: 30
    height: 30
    radius: 15
    color: area.containsMouse ? (danger ? Theme.withAlpha(Theme.error, 0.85) : btn.paper.fg(0.12)) : active ? Theme.withAlpha(btn.tone, 0.22) : btn.paper.fg(0.05)
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    DankIcon {
        anchors.centerIn: parent
        name: btn.icon
        size: 17
        color: btn.active && !(btn.danger && area.containsMouse) ? btn.tone : btn.paper.fg(0.8)
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
