import QtQuick
import qs.Common
import "Coach.js" as Coach

// The arrow over a pointed device that says its gesture (Coach.js): toward
// the center for a device to connect, outward for a connected one. The
// first time, it draws itself out once (one NumberAnimation, never looped,
// still with Reduce motion) and is then seen for good (Prefs.seeTips); after
// that, a pale ghost of it shows once the pointer has rested 2 s on a device.
// The device comes from the bodies' own hover (scene.pointedBody): a hover
// handler over the sky would take the hover of what lies under it.
// shortcut: "rested" is 2 s on the same device, moving or not; read the pointer's moves if a still hand matters
Item {
    id: gesture

    required property var scene
    required property var facts   // what Coach.calm reads, from OrbitChrome

    readonly property var night: scene.night
    // The device body under the pointer: a plain device, not a group member
    // or a wired output (their gestures differ), not halfway through a change
    readonly property var body: pick(scene.pointedBody)
    property bool still: false
    onBodyChanged: {
        still = false;
        if (body)
            stillTimer.restart();
        else
            stillTimer.stop();
    }
    readonly property var tip: Coach.hint(scene.prefs.tipsSeen, Object.assign({
        "pointed": !!body,
        "pointedConnected": !!body?.connected,
        "still": still
    }, facts))
    // The first-use arrow plays whole, even once the rules have moved on
    property var playing: null
    readonly property var shownTip: playing || (tip && !tip.animated ? tip : null)
    property real progress: 0

    onTipChanged: {
        if (playing && (!tip || tip.bit !== playing.bit)) {
            run.stop();
            playing = null;
        } else if (tip && tip.animated && !playing) {
            playing = tip;
            run.restart();
        }
    }

    function pick(b) {
        return b && (b.role ?? "") === "" && b.phase === "idle" && !b.leaving && b.device ? b : null;
    }

    anchors.fill: parent
    z: 19400

    Timer {
        id: stillTimer
        interval: Coach.STILL_MS
        onTriggered: gesture.still = true
    }
    SequentialAnimation {
        id: run
        NumberAnimation {
            target: gesture
            property: "progress"
            from: gesture.scene.motion ? 0 : 1
            to: 1
            duration: gesture.scene.motion ? 900 : 0
            easing.type: Easing.OutCubic
        }
        PauseAnimation {
            duration: 1200
        }
        ScriptAction {
            script: {
                const bit = gesture.playing.bit;
                gesture.playing = null;
                gesture.scene.prefs.seeTips(bit);
            }
        }
    }

    // The arrow: a shaft along the path, a head at its end
    Item {
        id: arrow
        readonly property var b: gesture.body
        readonly property var path: gesture.shownTip && b ? Coach.arrow(b, b.diameter * b.baseScale / 2, gesture.scene.cx, gesture.scene.cy, gesture.scene.coreSize / 2, gesture.shownTip.out, gesture.scene.bodySize * 0.9) : null
        readonly property real length: path ? path.length * (gesture.playing ? gesture.progress : 1) : 0
        readonly property color ink: gesture.playing ? Theme.withAlpha(gesture.night.primary, 0.9) : gesture.night.ink(0.35)

        visible: !!path && length > 6
        x: path ? path.x : 0
        y: path ? path.y : 0
        rotation: path ? path.angle : 0
        transformOrigin: Item.TopLeft

        Rectangle {
            x: 4
            y: -1
            width: Math.max(0, arrow.length - 6)
            height: 2
            radius: 1
            color: arrow.ink
        }
        Repeater {
            model: [40, -40]
            delegate: Rectangle {
                required property var modelData
                x: arrow.length - width
                y: -1
                width: 9
                height: 2
                radius: 1
                color: arrow.ink
                transformOrigin: Item.Right
                rotation: modelData
            }
        }
    }
}
