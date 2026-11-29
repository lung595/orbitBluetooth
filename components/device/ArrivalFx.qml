import QtQuick
import QtQuick.Shapes
import qs.Common

// A device found while scanning arrives like a comet: OrbitPhysics spawns it
// beyond the edge of the view and a short tail streams behind it while it
// flies in, then it wears a small "new" dot for 10 s. The tail is static
// geometry turned by the velocity the physics writes; two one-shot timers
// end it, so nothing runs outside an arrival.
Item {
    id: fx
    required property var body

    anchors.fill: parent

    // The tail shows for the flight only, never with Reduce motion
    property bool flying: false
    readonly property bool fresh: freshTimer.running

    function start() {
        flying = fx.body.scene.motion;
        flyTimer.restart();
        freshTimer.restart();
    }

    Timer {
        id: flyTimer
        interval: 1600
        onTriggered: fx.flying = false
    }
    Timer {
        id: freshTimer
        interval: 10000
    }

    // Tail: a wedge that starts at the disc's back and thins to nothing,
    // pointed away from the motion. Its own opacity follows the speed, so it
    // fades as the device settles (not the body's, whose Behavior would
    // restart every frame)
    Item {
        objectName: "arrivalTail"
        anchors.fill: parent
        rotation: fx.flying ? Math.atan2(fx.body.vy, fx.body.vx) * 180 / Math.PI + 180 : 0
        opacity: fx.flying ? Math.min(1, Math.hypot(fx.body.vx, fx.body.vy) / 600) : 0
        visible: opacity > 0.01

        Shape {
            id: wedge
            Accessible.ignored: true
            readonly property real r: fx.width / 2
            readonly property real len: fx.width * 2.4
            x: fx.width / 2
            y: fx.height / 2 - r
            width: len
            height: r * 2
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: wedge.len
                    y2: 0
                    GradientStop {
                        position: 0
                        color: Theme.withAlpha(fx.body.night.primary, 0.55)
                    }
                    GradientStop {
                        position: 1
                        color: Theme.withAlpha(fx.body.night.primary, 0)
                    }
                }
                startX: 0
                startY: 0
                PathLine {
                    x: wedge.len
                    y: wedge.r
                }
                PathLine {
                    x: 0
                    y: wedge.r * 2
                }
                // Back along the disc's rim, so the tail never covers the glyph
                PathArc {
                    x: 0
                    y: 0
                    radiusX: wedge.r
                    radiusY: wedge.r
                    direction: PathArc.Counterclockwise
                }
            }
        }
    }

    // "New": a dot at the top right (the charging badge is at the bottom
    // right) until the device is paired, connected or 10 s have passed
    Rectangle {
        objectName: "arrivalDot"
        width: Math.round(fx.width * 0.2)
        height: width
        radius: width / 2
        x: fx.width * 0.86 - width / 2
        y: fx.height * 0.14 - height / 2
        color: fx.body.night.primary
        // A thin dark edge keeps it apart from a light disc or wallpaper
        border.width: 1.5
        border.color: Qt.rgba(0.04, 0.045, 0.06, 1)
        visible: fx.fresh && !fx.body.connected && !fx.body.paired
    }
}
