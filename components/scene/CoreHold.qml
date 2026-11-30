pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes
import qs.Common
import "Hold.js" as Hold

// Holding the host core switches Bluetooth. The press is the core's own click
// until 0.3 s; from there an arc fills round the core (red when the release
// would turn Bluetooth off), and at 0.5 s it is armed: a tick, the arc stays full,
// and letting go switches. Let go in between and the arc drains back, and
// nothing happens; slide off the core and it is cancelled the same way. The
// core's pointer calls begin(), release() and cancel(). A 30 Hz Timer runs
// only until the hold is armed, the drain is a one-shot, and at rest nothing
// here runs or is drawn.
Item {
    id: hold

    required property var scene
    // True from the half second until the press ends
    readonly property bool armed: hold._armed
    readonly property bool pressed: hold._pressed
    readonly property double elapsed: hold._elapsed

    property bool _pressed: false
    property bool _armed: false
    property double _start: 0
    property double _elapsed: 0
    // What is left of the arc once a hold is let go early
    property real _left: 0

    // A press over before 0.3 s: the core's plain click
    signal clicked

    function begin() {
        drain.stop();
        hold._left = 0;
        hold._pressed = true;
        hold._armed = false;
        hold._start = Date.now();
        hold._elapsed = 0;
        tick.start();
    }
    // Catches up with the clock: the Timer only looks every 33 ms
    function settle() {
        if (!tick.running)
            return;
        hold._elapsed = Date.now() - hold._start;
        if (!Hold.done(hold._elapsed, Hold.CORE_MS))
            return;
        tick.stop();
        hold._armed = true;
        hold.scene.sounds.play("snap");
    }
    function release() {
        if (!hold._pressed)
            return;
        hold.settle();
        const armed = hold._armed, elapsed = hold._elapsed;
        hold._end();
        if (armed)
            hold.scene.onOff.turn(!hold.scene.btOn);
        else if (elapsed < Hold.CLICK_MS)
            hold.clicked();
    }
    // The press slid off the core, or was taken away: nothing happens
    function cancel() {
        if (hold._pressed)
            hold._end();
    }
    function _end() {
        tick.stop();
        hold._left = hold._armed ? 0 : Hold.coreArc(hold._elapsed);
        hold._pressed = false;
        hold._armed = false;
        if (hold._left > 0 && hold.scene.motion)
            drain.restart();
        else
            hold._left = 0;
    }

    Timer {
        id: tick
        interval: 33
        repeat: true
        onTriggered: hold.settle()
    }
    NumberAnimation {
        id: drain
        target: hold
        property: "_left"
        to: 0
        duration: Hold.DRAIN_MS
        easing.type: Easing.InQuad
    }

    readonly property real sweep: hold._pressed ? Hold.coreArc(hold._elapsed) : hold._left
    // Just outside the core's disc
    Loader {
        anchors.centerIn: parent
        width: parent.width + 12
        height: width
        active: hold.sweep > 0
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.withAlpha(hold.scene.btOn ? hold.scene.night.error : hold.scene.night.primary, 0.9)
                strokeWidth: hold.armed ? 4 : 3
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                PathAngleArc {
                    centerX: (hold.width + 12) / 2
                    centerY: centerX
                    radiusX: centerX - 2
                    radiusY: radiusX
                    startAngle: -90
                    sweepAngle: 360 * hold.sweep
                }
            }
        }
    }
}
