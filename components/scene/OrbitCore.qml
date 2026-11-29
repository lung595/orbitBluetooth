import QtQuick
import qs.Common
import qs.Services
import "../device"

// The host at the orbit's center: this computer's glyph on a soft glow. It
// breathes with the scene clock, pulses when a device connects, and its
// inner part starts a scan; held for a second, it switches Bluetooth
// (CoreHold). While a Listen together has the center it sits small and
// dimmed at the back, and a click brings it back for a moment.
Item {
    id: core
    required property var scene
    // The world this core sits in: it tells which device is under a point
    required property var world

    // A short bump of the core when a device connects
    function pulse() {
        corePulseAnim.restart();
    }

    readonly property var centre: core.scene.centre
    // How many devices are connected (the map is new on every change)
    readonly property int connected: Object.values(core.scene.deviceMap).filter(d => d?.connected).length
    x: centre.host.x - width / 2
    y: centre.host.y - height / 2
    width: core.scene.coreSize
    height: width
    // Off, the core is not faded but cold (its grey disc below), so the hold's
    // arc on it stays readable
    opacity: (core.scene.cardOpen ? 0.15 : 1) * (centre.hostAway ? 0.6 : 1)
    // The implosion shrinks it to a point, the big bang bursts it (OnOff.js)
    scale: (core.scene.motion ? 1 + 0.018 * Math.sin(core.scene.clock * 1.3) : 1) * corePulse.value * centre.host.scale * core.scene.onOff.coreScale
    // 0 warm .. 1 grey (Bluetooth off)
    readonly property real cold: core.scene.onOff.cold

    Behavior on opacity {
        NumberAnimation {
            duration: 400
        }
    }

    QtObject {
        id: corePulse
        property real value: 1
    }

    SequentialAnimation {
        id: corePulseAnim
        NumberAnimation {
            target: corePulse
            property: "value"
            to: 1.08
            duration: 140
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: corePulse
            property: "value"
            to: 1
            duration: 520
            easing.type: Easing.OutBack
            easing.overshoot: 2
        }
    }

    // One soft glow around the core: a notch brighter per connected device,
    // breathing on the scene clock at its own slower pace. The gradient
    // stays fixed and only the opacity moves, which is a node update and no
    // new gradient (the core's own opacity carries a Behavior, so not there).
    LabelGlow {
        anchors.centerIn: parent
        color: core.scene.night.primary
        strength: 1
        spanX: parent.width * 2.2
        spanY: spanX
        // The core hides the heart, so the strength is the alpha at its rim,
        // where the gradient is at 0.59 of the heart (radius 0.5 of 1.1)
        opacity: ((0.10 + 0.015 * Math.min(core.connected, 4) + (core.scene.motion ? 0.03 * Math.sin(core.scene.clock * 0.7) : 0)) * (1 - core.cold) + 0.02 * core.cold) / 0.59
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        gradient: Gradient {
            GradientStop {
                position: 0
                color: core.scene.night.whiteBodies ? Qt.tint("#FFFFFF", Theme.withAlpha(Theme.primary, 0.08)) : Qt.tint("#1a1c22", Theme.withAlpha(core.scene.night.primary, 0.22))
            }
            GradientStop {
                position: 1
                color: core.scene.night.whiteBodies ? Qt.tint("#E6ECF2", Theme.withAlpha(Theme.primary, 0.16)) : Qt.tint("#0b0c10", Theme.withAlpha(core.scene.night.primary, 0.1))
            }
        }
        border.width: 1
        // Goes with the warmth: the cold disc's grey edge is translucent
        border.color: Theme.withAlpha(core.scene.night.primary, 0.4 * (1 - core.cold))
    }
    // The cold core: the same disc in grey over the warm one, faded in as
    // Bluetooth goes off (only its opacity moves, no new gradient per frame)
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        opacity: core.cold
        visible: opacity > 0
        gradient: Gradient {
            GradientStop {
                position: 0
                color: core.scene.night.coldTop
            }
            GradientStop {
                position: 1
                color: core.scene.night.coldBottom
            }
        }
        border.width: 1
        border.color: core.scene.night.coldEdge
    }
    DeviceGlyph {
        anchors.centerIn: parent
        width: parent.width * 0.5
        height: width
        kind: core.scene.prefs.hostGlyph !== "auto" ? core.scene.prefs.hostGlyph : (BatteryService.batteryAvailable ? "laptop" : "desktop")
        color: core.cold < 0.5 ? (core.scene.night.whiteBodies ? core.scene.night.bodyInk : Qt.lighter(core.scene.night.primary, 1.2)) : (core.scene.night.whiteBodies ? core.scene.night.bodyMuted : core.scene.night.ink(0.4))
        stroke: 1.4
    }

    // A click on the core: a scan, or the core back to the center from
    // behind a group. With Bluetooth off it does nothing (the hold turns it on).
    function click() {
        if (core.centre.hostAway) {
            core.centre.recall();
            return;
        }
        if (!core.scene.btOn)
            return;
        // The scan sphere is the answer: no connection wave on top of it
        core.scene.startScan();
    }

    // Only the inner 70% is the core's target, and never over a device. Small
    // at the back it is all one target. Off too: the hold turns Bluetooth on.
    // Not while the adapter is being switched: one switch at a time.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: BluetoothService.available && !core.scene.cardOpen && !core.scene.onOff.busy
        Accessible.role: Accessible.Button
        Accessible.name: core.centre.hostAway ? "Back to the center" : core.scene.btOn ? "Scan for devices" : "Bluetooth is off"
        Accessible.description: core.connected + " connected"
        Accessible.onPressAction: core.click()
        onPressed: mouse => {
            const inner = Math.hypot(mouse.x - width / 2, mouse.y - height / 2) < width * (core.centre.hostAway ? 0.5 : 0.35);
            const p = mapToItem(core.scene, mouse.x, mouse.y);
            mouse.accepted = inner && !core.world.bodyAt(p.x, p.y);
            if (mouse.accepted)
                coreHold.begin();
        }
        // Sliding off the core lets the hold go
        onPositionChanged: mouse => {
            if (Math.hypot(mouse.x - width / 2, mouse.y - height / 2) > width / 2)
                coreHold.cancel();
        }
        onReleased: coreHold.release()
        onCanceled: coreHold.cancel()
    }
    CoreHold {
        id: coreHold
        anchors.fill: parent
        scene: core.scene
        onClicked: core.click()
    }
}
