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
    // Why it cannot be used now, "" when it can: dimmed, a click does nothing
    // and the reason shows under it on hover (it opens leftwards: right-hand
    // buttons only)
    property string reason: ""
    // What a screen reader says for it; a toggle also says whether it is on
    property string label: ""
    property bool toggle: false
    // Armed, a danger button wears the error colour, as the menu's entry does
    readonly property color tone: danger ? Theme.error : Theme.primary
    signal clicked

    width: 30
    height: 30
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: reason
    Accessible.checkable: toggle
    Accessible.checked: toggle && active
    Accessible.onPressAction: if (reason === "")
        clicked()
    radius: 15
    color: area.containsMouse && reason === "" ? (danger ? Theme.withAlpha(Theme.error, 0.85) : btn.paper.fg(0.12)) : active ? Theme.withAlpha(btn.tone, 0.22) : btn.paper.fg(0.05)
    Behavior on color {
        ColorAnimation {
            duration: 140
        }
    }

    DankIcon {
        anchors.centerIn: parent
        name: btn.icon
        size: 17
        color: btn.reason !== "" ? btn.paper.fg(0.3) : btn.active && !(btn.danger && area.containsMouse) ? btn.tone : btn.paper.fg(0.8)
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: btn.reason === "" ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (btn.reason === "")
                btn.clicked();
        }
    }
    Rectangle {
        visible: area.containsMouse && btn.reason !== ""
        anchors.top: parent.bottom
        anchors.topMargin: 4
        anchors.right: parent.right
        width: tip.implicitWidth + Theme.spacingS * 2
        height: tip.implicitHeight + 6
        radius: height / 2
        color: btn.paper.fill(0.96)
        border.width: 1
        border.color: btn.paper.fg(0.1)
        StyledText {
            id: tip
            anchors.centerIn: parent
            text: btn.reason
            color: btn.paper.fg(0.8)
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
