import QtQuick
import qs.Common
import qs.Widgets
import "../device"
import "../device/Battery.js" as Battery
import "../device/Spoken.js" as Spoken

// The orbit as a plain list, when the scene is too narrow for it (listMode,
// under 260 px wide): each device's glyph, name and battery, and one button
// that connects, disconnects or cancels. The rows are the orbit's own bodies,
// so a connect here runs the orbit's flow (deadlines, notes, profile checks).
// shortcut: no menu, card or drag here, upgrade if small screens need them
Item {
    id: list

    required property var scene
    readonly property NightColors night: scene.night

    // Connected first, then paired, then the others; the orbit's order within each
    readonly property var rows: {
        const bodies = scene.world.bodies;
        const groups = [[], [], []];
        for (let i = 0; i < bodies.count; i++) {
            const b = bodies.itemAt(i);
            if (b && !b.leaving)
                groups[b.connected ? 0 : b.paired ? 1 : 2].push(b);
        }
        return groups[0].concat(groups[1], groups[2]);
    }

    // On the desktop the veil fades out at the edges: the rows get their own smoke
    Rectangle {
        visible: list.scene.glass
        x: view.x - Theme.spacingXS
        y: view.y - Theme.spacingXS
        width: view.width + Theme.spacingXS * 2
        height: Math.min(view.height, view.contentHeight) + Theme.spacingXS * 2
        radius: Theme.cornerRadius
        color: list.night.smoke(0.6)
    }

    // shortcut: a fresh list resets the scroll, upgrade if lists get long enough to scroll
    ListView {
        id: view
        anchors.fill: parent
        anchors.margins: Theme.spacingS
        // Under the scan chip, over the hint
        anchors.topMargin: Theme.spacingXL + Theme.spacingM
        anchors.bottomMargin: Theme.spacingXL
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: list.rows
        Accessible.role: Accessible.List
        Accessible.name: "Devices"

        delegate: Item {
            id: row
            required property var modelData
            readonly property var body: modelData
            readonly property bool busy: body.phase === "disconnecting"
            Accessible.role: Accessible.ListItem
            Accessible.name: Spoken.device(body.name, body.connected, body.paired, body.battery, body.charging)
            width: ListView.view.width
            height: Math.round(Theme.fontSizeSmall * 2.8)

            DeviceGlyph {
                id: glyph
                anchors.left: parent.left
                anchors.leftMargin: Theme.spacingXS
                anchors.verticalCenter: parent.verticalCenter
                width: Math.round(row.height * 0.6)
                height: width
                kind: row.body.kind
                color: row.body.connected ? Qt.lighter(list.night.primary, 1.2) : list.night.ink(0.5)
            }
            StyledText {
                anchors.left: glyph.right
                anchors.leftMargin: Theme.spacingS
                anchors.right: level.left
                anchors.rightMargin: Theme.spacingXS
                anchors.verticalCenter: parent.verticalCenter
                text: row.body.name
                wrapMode: Text.NoWrap
                elide: Text.ElideRight
                color: list.night.ink(row.body.connected ? 0.92 : 0.65)
                font.pixelSize: Theme.fontSizeSmall
            }
            StyledText {
                id: level
                anchors.right: button.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                text: row.body.battery >= 0 ? row.body.battery + "%" : ""
                color: row.body.battery <= Battery.CRITICAL_MAX ? list.night.error : list.night.ink(0.7)
                font.pixelSize: Theme.fontSizeSmall - 1
            }
            // The offer card's pill button
            Rectangle {
                id: button
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: action.implicitWidth + Theme.spacingL
                height: Theme.fontSizeSmall + Theme.spacingM
                radius: height / 2
                opacity: row.busy ? 0.5 : 1
                color: Theme.withAlpha(list.night.primary, press.containsMouse ? 0.4 : 0.25)
                StyledText {
                    id: action
                    anchors.centerIn: parent
                    text: row.body.phase === "connecting" ? "Cancel" : row.body.connected ? "Disconnect" : "Connect"
                    color: list.night.primary
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Medium
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    enabled: !row.busy
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    Accessible.role: Accessible.Button
                    Accessible.name: action.text + " " + row.body.name
                    Accessible.onPressAction: if (enabled)
                        press.act()
                    onClicked: act()
                    function act() {
                        const b = row.body, s = list.scene;
                        if (b.phase === "connecting")
                            s.cancelConnect(b);
                        else if (b.connected)
                            s.startDisconnect(b);
                        else
                            s.startConnect(b);
                    }
                }
            }
        }
    }
}
