import QtQuick
import qs.Common
import qs.Widgets
import "../device"
import "../device/DeviceCatalog.js" as Catalog
import "../together/Member.js" as Member
import "../together/Wired.js" as Wired

// What the black hole holds: the hidden devices (Bluetooth ones and wired
// outputs, hidden from the group chooser), each with a "Show" button that spits
// it back into the orbit. Empty, it explains what the hole is for.
Item {
    id: card
    readonly property PaperColors paper: PaperColors {}

    required property var scene
    readonly property var hidden: scene.prefs.hiddenDevices
    readonly property var addresses: Object.keys(hidden).sort((a, b) => card.nameOf(a).localeCompare(card.nameOf(b)))

    readonly property color ink: card.paper.ink
    readonly property color muted: card.paper.fg(0.42)

    implicitHeight: content.implicitHeight + Theme.spacingL * 2

    function deviceOf(address) {
        const list = scene.adapter?.devices?.values ?? [];
        return list.find(d => d.address === address) ?? scene.previewDevices.find(d => d.address === address) ?? null;
    }
    function nameOf(address) {
        return Catalog.deviceName(deviceOf(address)) || hidden[address] || address;
    }

    // Swallow clicks so they don't reach the scene's "click outside" handler
    MouseArea {
        anchors.fill: parent
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.round(width * 0.075)
        color: card.paper.fill(0.86)
        border.width: 1
        border.color: card.paper.fg(0.07)
    }

    Flickable {
        x: Theme.spacingL
        y: Theme.spacingL
        width: parent.width - Theme.spacingL * 2
        height: parent.height - Theme.spacingL * 2
        contentHeight: content.implicitHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: content
            width: parent.width
            spacing: Theme.spacingS

            Item {
                width: parent.width
                height: title.implicitHeight

                StyledText {
                    id: title
                    text: "Hidden"
                    color: card.ink
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.DemiBold
                }
                StyledText {
                    anchors.left: title.right
                    anchors.leftMargin: Theme.spacingS
                    anchors.baseline: title.baseline
                    text: card.addresses.length ? card.addresses.length + (card.addresses.length > 1 ? " devices" : " device") : ""
                    color: card.muted
                    font.pixelSize: Theme.fontSizeSmall
                }
                // Show all, only when there is more than one
                StyledText {
                    anchors.right: closeBtn.left
                    anchors.rightMargin: Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    visible: card.addresses.length > 1
                    text: "Show all"
                    color: allArea.containsMouse ? Theme.primary : Theme.withAlpha(Theme.primary, 0.8)
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    MouseArea {
                        id: allArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.scene.unhideAll()
                    }
                }
                Rectangle {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 13
                    color: closeArea.containsMouse ? card.paper.fg(0.12) : card.paper.fg(0.05)
                    DankIcon {
                        anchors.centerIn: parent
                        name: "close"
                        size: 15
                        color: card.paper.fg(0.8)
                    }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.scene.closeHidden()
                    }
                }
            }

            // Empty: what the black hole is for
            StyledText {
                width: parent.width
                visible: card.addresses.length === 0
                topPadding: Theme.spacingXS
                bottomPadding: Theme.spacingXS
                horizontalAlignment: Text.AlignHCenter
                text: "Nothing hidden yet.\nDrag a device into the black hole, or right-click it, to keep it out of the orbit. Hidden devices stay connected."
                color: card.muted
                font.pixelSize: Theme.fontSizeSmall
                lineHeight: 1.15
            }

            Repeater {
                model: card.addresses

                Rectangle {
                    id: row
                    required property string modelData
                    readonly property var device: card.deviceOf(modelData)
                    readonly property bool connected: device?.connected ?? false
                    // A wired output has no Bluetooth device behind it
                    readonly property bool wired: Member.isWired(modelData)

                    width: content.width
                    // A long name wraps: the row grows to keep the status line in it
                    height: Math.max(44, info.implicitHeight + 10)
                    radius: 14
                    color: rowArea.containsMouse ? card.paper.fg(0.06) : card.paper.fg(0.03)

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                    }

                    DankIcon {
                        visible: row.wired
                        x: 13
                        anchors.verticalCenter: parent.verticalCenter
                        name: Wired.ICONS.other
                        size: 20
                        color: card.paper.fg(0.75)
                    }
                    DeviceGlyph {
                        id: glyph
                        visible: !row.wired
                        x: Theme.spacingM
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22
                        height: 22
                        kind: Catalog.resolve(row.device, card.scene.prefs.glyphOverrides)
                        color: row.connected ? (card.paper.light ? Theme.primary : Qt.lighter(Theme.primary, 1.12)) : card.paper.fg(0.75)
                        stroke: 1.4
                    }
                    Column {
                        id: info
                        anchors.left: glyph.right
                        anchors.leftMargin: Theme.spacingM
                        anchors.right: showBtn.left
                        anchors.rightMargin: Theme.spacingS
                        anchors.verticalCenter: parent.verticalCenter
                        StyledText {
                            width: parent.width
                            text: card.nameOf(row.modelData)
                            elide: Text.ElideRight
                            color: card.ink
                            font.pixelSize: Theme.fontSizeSmall + 1
                        }
                        StyledText {
                            text: row.wired ? "Wired output" : row.connected ? "Connected" : row.device ? "Nearby" : "Out of range"
                            color: row.connected ? Theme.withAlpha(Theme.primary, 0.85) : card.muted
                            font.pixelSize: Theme.fontSizeSmall - 1
                        }
                    }
                    Rectangle {
                        id: showBtn
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingS
                        anchors.verticalCenter: parent.verticalCenter
                        width: showRow.implicitWidth + 20
                        height: 28
                        radius: 14
                        color: showArea.containsMouse ? Theme.withAlpha(Theme.primary, 0.32) : Theme.withAlpha(Theme.primary, 0.16)
                        Row {
                            id: showRow
                            anchors.centerIn: parent
                            spacing: 5
                            DankIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: "visibility"
                                size: 15
                                color: Theme.primary
                            }
                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Show"
                                color: Theme.primary
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Medium
                            }
                        }
                        MouseArea {
                            id: showArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.scene.unhide(row.modelData)
                        }
                    }
                }
            }
        }
    }
}
