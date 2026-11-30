import QtQuick
import qs.Common
import qs.Widgets
import "../common"

// Shown at the bottom of the sky, above the planets, when something you tried did not work: never a
// silent refusal (value 10). One line says what happened, a second what to
// do, "Why?" opens the guide section that explains it, and a note that can
// be tried again carries its button (Retry). It goes away by itself; its
// timer only runs while a note is shown.
Rectangle {
    id: note

    required property var scene
    // { title, hint, anchor, action? }: set by scene.explain(), null when
    // gone; action is { label, run } for a note that can be tried again
    readonly property var info: scene.note
    // The last note shown, so the card keeps its words while it fades out
    property var last: null
    // A note that replaces a shown one gets its own 5 s, not what was left of
    // the old one's; a hovered note keeps waiting (its timer is stopped)
    onInfoChanged: if (info) {
        last = info;
        if (dismissTimer.running)
            dismissTimer.restart();
    }
    Component.onCompleted: last = info

    // The note's button: the note goes first, so a note the action sets in
    // turn (a second failure) stays
    function act() {
        const action = info?.action;
        scene.note = null;
        action?.run();
    }

    visible: opacity > 0.01
    opacity: info ? 1 : 0
    Behavior on opacity {
        enabled: note.scene.motion
        NumberAnimation {
            duration: 150
        }
    }
    anchors.horizontalCenter: parent.horizontalCenter
    // Bottom edge: never on top of a planet or its label
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 16
    z: 20000
    width: row.implicitWidth + 24
    height: row.implicitHeight + 14
    // A rounded rectangle, not a pill: two lines of text read as a card
    radius: 12
    color: scene.night.smoke(0.96)
    border.width: 1
    border.color: scene.night.ink(0.12)

    // Waits while it is pointed at, so the link can be reached
    Timer {
        id: dismissTimer
        running: !!note.info && !hover.hovered
        interval: 5000
        onTriggered: note.scene.note = null
    }
    HoverHandler {
        id: hover
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            StyledText {
                text: note.last ? note.last.title : ""
                width: Math.min(implicitWidth, note.parent.width - 96)
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Medium
                color: note.scene.night.ink(0.9)
            }
            StyledText {
                text: note.last ? note.last.hint : ""
                width: Math.min(implicitWidth, note.parent.width - 96)
                font.pixelSize: Theme.fontSizeSmall - 1
                color: note.scene.night.ink(0.6)
            }
        }
        GuideLink {
            anchors.verticalCenter: parent.verticalCenter
            label: "Why?"
            anchor: note.last ? note.last.anchor : ""
            color: note.scene.night.ink(0.6)
            hoverColor: note.scene.night.primary
        }
        Rectangle {
            visible: !!note.last?.action
            anchors.verticalCenter: parent.verticalCenter
            width: actionText.implicitWidth + Theme.spacingL
            height: actionText.implicitHeight + Theme.spacingXS * 2
            radius: height / 2
            color: Theme.withAlpha(note.scene.night.primary, actionArea.containsMouse ? 0.35 : 0.2)
            StyledText {
                id: actionText
                anchors.centerIn: parent
                text: note.last?.action?.label ?? ""
                color: note.scene.night.primary
                font.pixelSize: Theme.fontSizeSmall - 1
                font.weight: Font.Medium
            }
            MouseArea {
                id: actionArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                Accessible.role: Accessible.Button
                Accessible.name: actionText.text
                Accessible.onPressAction: note.act()
                onClicked: note.act()
            }
        }
    }
}
