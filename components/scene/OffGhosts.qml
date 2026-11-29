pragma ComponentBehavior: Bound
import QtQuick
import qs.Widgets
import "../centre"
import "../device"
import "../device/DeviceCatalog.js" as Catalog
import "Physics.js" as Physics

// While Bluetooth is off, the paired devices BlueZ still knows stand on the
// outer belt as dashed grey ghosts: the sky is not empty, it waits for them.
// Each sits still at the spot of the belt a paired device takes (no float, no
// clock: nothing runs while off). They come in as the implosion ends and go
// with the big bang (OnOff.ghosts); they take no pointer, the hold on the core
// and the knob turn Bluetooth back on.
Item {
    id: ghosts
    required property var scene

    readonly property var geo: scene.centre.flat
    // Sorted as the belt sorts its bodies, so each keeps its spot
    readonly property var known: scene.knownDevices.slice().sort((a, b) => Catalog.hash01(a.address) - Catalog.hash01(b.address))
    // A paired device's size on the belt (DeviceBody.ringScale at its signal)
    readonly property real size: scene.bodySize * (0.66 + 0.34 * signal) * (scene.glass ? 0.75 : 1)
    readonly property real signal: 0.12
    // The belt starts at the top, turned half a slot when the count is odd, so
    // no ghost sits straight under the core, on the off notice
    readonly property real phase: -Math.PI / 2 + (known.length % 2 ? Math.PI / known.length : 0)

    opacity: scene.onOff.ghosts

    Repeater {
        model: ghosts.known
        Item {
            id: ghost
            required property var modelData
            required property int index
            readonly property var at: Physics.beltSlot(ghosts.geo, index, ghosts.known.length, ghosts.phase, Catalog.hash01(modelData.address), Physics.beltRadius(ghosts.geo, ghosts.signal), 0, 0)
            x: at.x - width / 2
            y: at.y - height / 2
            width: ghosts.size
            height: width

            BehindOutline {
                solid: 0
                ink: ghosts.scene.night.ink(0.35)
            }
            DeviceGlyph {
                anchors.centerIn: parent
                width: parent.width * 0.46
                height: width
                kind: Catalog.resolve(ghost.modelData, ghosts.scene.prefs.glyphOverrides)
                color: ghosts.scene.night.ink(0.4)
                stroke: 1.4
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height + 4
                visible: ghosts.scene.prefs.showLabels
                text: Catalog.deviceName(ghost.modelData) || ghost.modelData.address
                color: ghosts.scene.night.ink(0.35)
                font.pixelSize: Math.max(8, Math.round(ghosts.scene.bodySize * 0.17))
            }
        }
    }
}
