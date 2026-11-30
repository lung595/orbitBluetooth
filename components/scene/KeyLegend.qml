import QtQuick
import qs.Common
import qs.Widgets

// The orbit's keys, always at hand: one discreet line at the bottom left
// (S scan · B Bluetooth · H hidden · ? help), which ? or a click unfolds
// into a small card of the keys and the gestures (scene.helpOpen, folded by
// Escape in OrbitFocus). It gives way to the hint and to a note, which sit
// on the same bottom edge, and to a card or a drag; on the desktop widget's
// glass it shows only while the widget is in use, like the rest of the chrome.
Item {
    id: legend

    required property var scene
    // The hint under the orbit has something to say: the line steps aside
    property bool quiet: false

    readonly property var night: scene.night
    // Where the keys work (OrbitFocus.keysOn), less a card or a carried device over them
    readonly property bool base: !scene.listMode && (!scene.glass || scene.interacting) && !scene.cardOpen && !scene.dragBody
    readonly property bool open: base && scene.helpOpen
    readonly property bool shown: open || (base && !quiet && !scene.note)
    // Too narrow for the whole line beside the black hole's label: only the way in
    readonly property bool narrow: scene.width < 480

    readonly property var keys: [["S", "Scan, or stop"], ["B", "Bluetooth off or on"], ["H", "Hidden devices"], ["Esc", "Close, or put a carried device back"], ["?", "Fold this"]]
    readonly property var gestures: [["Drag to the center", "Connect"], ["Pull away", "Disconnect"], ["Drop on a device", "Listen together"], ["Into the black hole", "Hide"], ["Turn the ring to OFF", "Bluetooth off"], ["Hold the center 0.5 s", "Bluetooth off or on"], ["Wheel over the sky", "Zoom"]]

    anchors.left: parent.left
    anchors.bottom: parent.bottom
    anchors.margins: Theme.spacingS
    width: open ? card.width : line.implicitWidth
    height: open ? card.height : line.implicitHeight
    z: 19000
    visible: opacity > 0.01
    opacity: shown ? 1 : 0
    Behavior on opacity {
        enabled: legend.scene.motion
        NumberAnimation {
            duration: 150
        }
    }

    StyledText {
        id: line
        visible: !legend.open
        text: legend.narrow ? "? keys" : "S scan · B Bluetooth · H hidden · ? help"
        color: legend.night.ink(area.containsMouse ? 0.6 : 0.35)
        font.pixelSize: Theme.fontSizeSmall - 2
        font.letterSpacing: 0.3
    }

    Rectangle {
        id: card
        visible: legend.open
        width: Math.min(columns.implicitWidth, legend.parent.width - Theme.spacingS * 2 - 24) + 24
        height: columns.implicitHeight + 18
        radius: 12
        color: legend.night.smoke(0.96)
        border.width: 1
        border.color: legend.night.ink(0.12)

        Flow {
            id: columns
            x: 12
            y: 9
            width: card.width - 24
            spacing: Theme.spacingL
            Repeater {
                model: [legend.keys, legend.gestures]
                delegate: Column {
                    required property var modelData
                    required property int index
                    spacing: 2
                    StyledText {
                        text: index === 0 ? "Keys" : "Gestures"
                        color: legend.night.ink(0.5)
                        font.pixelSize: Theme.fontSizeSmall - 2
                        font.weight: Font.Medium
                        font.letterSpacing: 0.6
                    }
                    Repeater {
                        model: modelData
                        delegate: Row {
                            required property var modelData
                            spacing: 6
                            StyledText {
                                text: modelData[0]
                                color: legend.night.ink(0.9)
                                font.pixelSize: Theme.fontSizeSmall - 1
                                font.weight: Font.Medium
                            }
                            StyledText {
                                text: modelData[1]
                                color: legend.night.ink(0.6)
                                font.pixelSize: Theme.fontSizeSmall - 1
                            }
                        }
                    }
                }
            }
        }
    }

    // A click unfolds or folds it, for a pointer that never meets the keyboard
    MouseArea {
        id: area
        anchors.fill: parent
        enabled: legend.shown
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: "Keys and gestures"
        Accessible.checkable: true
        Accessible.checked: legend.open
        Accessible.onPressAction: legend.scene.helpOpen = !legend.scene.helpOpen
        cursorShape: Qt.PointingHandCursor
        onClicked: legend.scene.helpOpen = !legend.scene.helpOpen
    }
}
