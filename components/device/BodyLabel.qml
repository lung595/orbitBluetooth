import QtQuick
import qs.Common
import qs.Widgets
import "DeviceCatalog.js" as Catalog
import "../card/Charge.js" as Charge
import "../noise/Anc.js" as Anc
import "../volume/Codecs.js" as Codecs

// The caption next to a device: its name, what the settings ask under it
// (battery, noise control, codec) and the time left on its battery (or since
// it connected), over a soft glow that lifts it off the background.
Item {
    id: caption
    required property var body

    // A soft glow behind the name: stronger for connected devices, and for
    // every device while nothing is connected
    LabelGlow {
        x: label.x + label.width / 2 - width / 2
        y: label.y + label.height / 2 - height / 2
        spanX: label.width + 30
        spanY: label.height + 14
        color: caption.body.night.primary
        strength: caption.body.connected || caption.body.hovered ? 0.26 : caption.body.scene.anyConnected ? 0.1 : 0.18
        opacity: label.opacity
        // Only on the glass desktop, over a wallpaper that can be bright: the opaque sky needs no puddle
        visible: label.visible && label.opacity > 0 && caption.body.scene.glass
    }

    // The name and what is under it, for the label spread (OrbitPhysics)
    readonly property alias column: label

    // Name + connection timer. Orbiting bodies in the upper half (above the
    // host) put their label above so it never collides with the host core,
    // unless the label spread sent it to the other side or a little away
    // (labelFlip, labelDx, labelDy: another name was in the way).
    Column {
        id: label
        readonly property bool natural: caption.body.inSlot && caption.body.py < caption.body.scene.centre.host.y
        readonly property bool above: natural !== caption.body.labelFlip
        readonly property real gap: caption.body.diameter * caption.body.baseScale / 2 + 5
        readonly property bool shown: visible && opacity > 0.05
        y: (above ? caption.body.height / 2 - gap - height : caption.body.height / 2 + gap) + caption.body.labelDy
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: caption.body.labelDx
        spacing: 1
        // A member of a Listen together group is named under the center instead
        visible: (caption.body.scene.prefs.showLabels && caption.body.role === "") || caption.body.hovered || caption.body.dragging
        // While a group has the centre, the devices around the sun keep quiet
        // (their names would crowd the small system): a name shows on hover or drag
        readonly property real quiet: caption.body.hovered || caption.body.dragging ? 0 : caption.body.scene.centre.away
        opacity: caption.body.scene.cardOpen || caption.body.swallowing || caption.body.hideArmed ? 0 : 1 - quiet

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, caption.body.diameter * 2.1)
            horizontalAlignment: Text.AlignHCenter
            text: caption.body.name
            color: Qt.rgba(1, 1, 1, caption.body.connected || caption.body.hovered ? 0.95 : caption.body.scene.anyConnected ? 0.68 : 0.85)
            font.pixelSize: Math.max(9, Math.round(caption.body.diameter * 0.2))
            font.weight: caption.body.connected ? Font.Medium : Font.Normal
        }

        // What the settings ask under the name. The codec is the one the audio
        // route's sink plays (it already tracks that node: nothing more is watched)
        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property var prefs: caption.body.scene.prefs
            readonly property string mode: caption.body.ancMode
            readonly property string codec: prefs.labelCodec && caption.body.connected ? Codecs.name(caption.body.scene.audioRoute?.known(caption.body.address)?.sink?.properties?.["api.bluez5.codec"] ?? "") : ""
            // An "off" noise mode says nothing, as the noise ring does
            text: [prefs.labelBattery && caption.body.battery >= 0 ? caption.body.battery + "%" : "", prefs.labelAnc && mode !== "" && mode !== "off" ? (Anc.SHORT[mode] ?? mode) : "", codec].filter(t => t !== "").join(" · ")
            visible: text !== ""
            color: Theme.withAlpha(caption.body.night.primary, 0.8)
            font.pixelSize: Math.max(8, Math.round(caption.body.diameter * 0.17))
            font.features: {
                "tnum": 1
            }
        }

        // Time left under the name: a bolt and the time to full while
        // charging, an hourglass and the time to empty on battery (the
        // level itself is the arc around the device). Replaces the
        // connection timer, which stays in the detail card.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2
            readonly property real minutes: caption.body.charging ? (caption.body.charge?.minutesToFull ?? 0) : caption.body.minutesLeft
            visible: minutes > 0

            DankIcon {
                anchors.verticalCenter: parent.verticalCenter
                name: caption.body.charging ? "bolt" : "hourglass_bottom"
                size: timeText.font.pixelSize + 1
                color: Theme.withAlpha(caption.body.night.primary, 0.8)
            }
            StyledText {
                id: timeText
                anchors.verticalCenter: parent.verticalCenter
                text: Charge.formatShort(parent.minutes)
                color: Theme.withAlpha(caption.body.night.primary, 0.8)
                font.pixelSize: Math.max(8, Math.round(caption.body.diameter * 0.18))
                font.weight: Font.Medium
                font.features: {
                    "tnum": 1
                }
            }
        }

        StyledText {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !caption.body.charging && !(caption.body.minutesLeft > 0) && caption.body.connected && caption.body.scene.sinceFor(caption.body.address) > 0 && !(caption.body.charge?.minutesToFull > 0)
            text: Catalog.formatDuration(caption.body.scene.now - caption.body.scene.sinceFor(caption.body.address))
            color: Theme.withAlpha(caption.body.night.primary, 0.75)
            isMonospace: true
            font.pixelSize: Math.max(8, Math.round(caption.body.diameter * 0.17))
        }
    }
}
