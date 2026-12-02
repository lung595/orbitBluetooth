pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "Knob.js" as Knob

// The connected ring as a radio knob, the second way to switch Bluetooth
// (the first is holding the core, CoreHold). Grab the ring and turn it
// clockwise from ON (the top) to OFF (the bottom), or back the other way while
// Bluetooth is off; a two-finger twist on a touchpad turns it too. Each detent
// ticks, the ring pales toward OFF, and reaching the far end only arms it:
// Bluetooth switches when the button or the fingers are let go there. Let go
// anywhere else and the knob springs back. The wheel never turns it (it is the
// sky's and the planets'), and it stays still while Listen together plays,
// since the ring is then the group's volume gauge. At rest it only listens:
// the detents and the ON / OFF labels show while the pointer is on the ring or
// the knob turns, and nothing runs.
Item {
    id: knob

    required property var scene

    // The ellipse OrbitWorld draws for the connected ring
    readonly property var geo: ({
            "cx": scene.cx,
            "cy": scene.centre.flat.ringCy,
            "rx": scene.rx * scene.innerNorm,
            "ry": scene.centre.flat.ringRy
        })
    // A press or a twist is on the knob
    property bool held: false
    // The knob drives the ring: held, springing back, or waiting for BlueZ
    readonly property bool turning: held || spring.running || answer.running
    // Degrees round the dial, 0 at ON to 180 at OFF; at rest, where Bluetooth is
    readonly property real value: turning ? _value : Knob.rest(scene.btOn)
    readonly property bool armed: held && Knob.armed(_value, scene.btOn)
    readonly property bool hovered: hover.hovered

    property real _value: 0
    property real _last: 0
    property int _detent: 0

    enabled: BluetoothService.available && !scene.centre.shown && !scene.cardOpen && !scene.dragBody && !scene.onOff.busy

    Accessible.role: Accessible.Dial
    Accessible.name: "Bluetooth"
    Accessible.description: scene.btOn ? "Turn the ring to OFF and let go to turn Bluetooth off" : "Turn the ring to ON and let go to turn Bluetooth on"

    function begin() {
        spring.stop();
        answer.stop();
        knob._value = Knob.rest(knob.scene.btOn);
        knob._detent = Knob.detent(knob._value);
        knob.held = true;
    }
    function moveTo(x, y) {
        const now = Knob.dialAt(knob.geo, x, y);
        knob._value = Knob.step(knob._value, knob._last, now);
        knob._last = now;
        knob._tick();
    }
    function twistBy(delta) {
        knob._value = Knob.twist(knob._value, delta);
        knob._tick();
    }
    // Let go: on the far end it switches Bluetooth, anywhere else it springs
    // back. What follows starts before `held` drops, so `turning` never blinks
    // false in between (the dial would be torn down and rebuilt).
    function release() {
        if (!knob.held)
            return;
        if (Knob.armed(knob._value, knob.scene.btOn)) {
            // The knob stays at the far end until the adapter follows
            answer.restart();
            knob.held = false;
            knob.scene.onOff.turn(!knob.scene.btOn);
        } else {
            knob._back();
            knob.held = false;
        }
    }
    function cancel() {
        if (!knob.held)
            return;
        knob._back();
        knob.held = false;
    }
    // A detent crossed: its tick
    function _tick() {
        const k = Knob.detent(knob._value);
        if (k === knob._detent)
            return;
        knob._detent = k;
        knob.scene.sounds.play("snap");
    }
    function _back() {
        const to = Knob.rest(knob.scene.btOn);
        if (!knob.scene.motion || knob._value === to)
            return;
        spring.from = knob._value;
        spring.to = to;
        spring.restart();
    }

    // Back to where Bluetooth is, once (skipped with Reduce motion: it snaps)
    NumberAnimation {
        id: spring
        target: knob
        property: "_value"
        duration: 260
        easing.type: Easing.OutCubic
    }
    // After an armed release: the adapter answers (btOn changes, the knob is
    // already where it now rests) or, refused, the knob springs back after 3 s
    Timer {
        id: answer
        interval: 3000
        onTriggered: knob._back()
    }
    Connections {
        target: knob.scene
        function onBtOnChanged() {
            answer.stop();
        }
    }

    // The ring's band, for the mouse and one finger. The mask keeps presses off
    // the band for what lies below; no hover and no wheel handler, so both go
    // through to the black hole, the planets and the sky
    MouseArea {
        id: drag
        anchors.fill: parent
        preventStealing: true
        containmentMask: QtObject {
            function contains(point: point): bool {
                return Knob.onBand(knob.geo, point.x, point.y, Knob.BAND);
            }
        }
        onPressed: mouse => {
            knob.begin();
            knob._last = Knob.dialAt(knob.geo, mouse.x, mouse.y);
        }
        onPositionChanged: mouse => knob.moveTo(mouse.x, mouse.y)
        onReleased: knob.release()
        onCanceled: knob.cancel()

        // Passive: the items below still get their hover
        HoverHandler {
            id: hover
            cursorShape: knob.held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        }
    }

    // A two-finger twist on a touchpad, anywhere over the scene (niri passes
    // the pinch's rotation on while the pointer is inside it). It moves nothing
    // itself: only its rotation is read.
    // shortcut: the twist's sign and libinput's rotate-or-scroll call are not
    // checked (no touchpad here), check them on a laptop
    PinchHandler {
        target: null
        enabled: knob.enabled
        scaleAxis.enabled: false
        xAxis.enabled: false
        yAxis.enabled: false
        onActiveChanged: active ? knob.begin() : knob.release()
        onRotationChanged: delta => {
            if (active)
                knob.twistBy(delta);
        }
    }

    // The dial: detents, the knob's mark and ON / OFF, only while it is in
    // hand or the pointer is on the ring. Static geometry, no clock.
    // Hover counts only while the knob is enabled: a card opened over the ring
    // disables it with the hover still set, and the dial showed through the card
    Loader {
        anchors.fill: parent
        active: (knob.hovered && knob.enabled) || knob.turning
        sourceComponent: Item {
            id: dial
            readonly property color armedTone: knob.scene.btOn ? knob.scene.night.error : knob.scene.night.primary
            readonly property var onAt: Knob.pointAt(knob.geo, 0)
            readonly property var offAt: Knob.pointAt(knob.geo, Knob.OFF)
            readonly property var mark: Knob.pointAt(knob.geo, knob.value)

            Repeater {
                model: Knob.OFF / Knob.STEP + 1
                Rectangle {
                    required property int index
                    readonly property var at: Knob.detentPoint(knob.geo, index)
                    x: at.x - width / 2
                    y: at.y - height / 2
                    width: 4
                    height: 4
                    radius: 2
                    color: knob.scene.night.ink(0.5)
                }
            }
            Rectangle {
                x: dial.mark.x - width / 2
                y: dial.mark.y - height / 2
                width: 9
                height: 9
                radius: 4.5
                color: knob.armed ? dial.armedTone : knob.scene.night.ink(0.9)
            }
            StyledText {
                x: dial.onAt.x - width / 2
                y: dial.onAt.y - height - 5
                text: "ON"
                font.pixelSize: 10
                font.letterSpacing: 0.8
                color: knob.armed && !knob.scene.btOn ? dial.armedTone : knob.scene.night.ink(0.72)
            }
            // While off the knob rests there, and the off notice already says so
            // right under it
            StyledText {
                x: dial.offAt.x - width / 2
                y: dial.offAt.y + 5
                visible: knob.scene.btOn
                text: "OFF"
                font.pixelSize: 10
                font.letterSpacing: 0.8
                color: knob.armed && knob.scene.btOn ? dial.armedTone : knob.scene.night.ink(0.72)
            }
        }
    }
}
