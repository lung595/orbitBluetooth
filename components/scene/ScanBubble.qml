import QtQuick
import QtQuick.Shapes
import qs.Common
import "ScanWave.js" as ScanWave

// One wave of the scan sphere: a soap bubble out of the core, with a discreet
// rim and an equator on the connected ring's plane. The scene draws it twice:
// its back half (the bubble and the far equator) behind the core and the
// devices, its front half (the near equator) in front of them. Laid out once
// at the ring's size and only scaled and faded (ScanWave.js, on the effects
// clock): moving a radius or a stroke would lay the curves out again per frame.
Item {
    id: bubble
    required property var scene
    // The flat geometry the host's system is drawn in (centre.flat)
    property var geo: bubble.scene
    property bool front: false
    // How far its trip is (0..1), -1 while this wave is not in flight
    property real age: -1
    // Reduce motion: the one still sphere, a little past the ring
    property bool still: false
    property real dim: 1

    readonly property real ringRx: geo.rx * geo.innerNorm
    readonly property real size: still ? ScanWave.STILL : ScanWave.scale(age, ScanWave.start(geo.coreSize, ringRx))
    // The faint tint inside fades as the bubble grows
    readonly property real tint: still ? 0.6 : 1 - ScanWave.grow(age)
    readonly property color ink: bubble.scene.night.primary

    anchors.fill: parent
    visible: still || age >= 0
    opacity: (still ? 0.28 : ScanWave.alpha(age)) * dim
    // Scaled about the core: the ring's own centre in depth, so the equator
    // is the ring itself at size 1
    transform: Scale {
        origin.x: bubble.geo.cx
        origin.y: bubble.geo.cy
        xScale: bubble.size
        yScale: bubble.size
    }

    // Back: the tint, on its own so only its opacity follows the growth
    Shape {
        Accessible.ignored: true
        anchors.fill: parent
        visible: !bubble.front
        opacity: bubble.tint
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: Theme.withAlpha(bubble.ink, 0.05)
            PathAngleArc {
                centerX: bubble.geo.cx
                centerY: bubble.geo.cy
                radiusX: bubble.ringRx
                radiusY: bubble.ringRx
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    // Back: the rim (a soap bubble's edge, brighter where it is seen edge-on)
    // and the far half of the equator, behind the core and the devices
    Shape {
        Accessible.ignored: true
        anchors.fill: parent
        visible: !bubble.front
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: bubble.geo.cx
                centerY: bubble.geo.cy
                centerRadius: bubble.ringRx
                focalX: centerX
                focalY: centerY
                GradientStop {
                    position: 0.8
                    color: Theme.withAlpha(bubble.ink, 0.01)
                }
                GradientStop {
                    position: 0.95
                    color: Theme.withAlpha(bubble.ink, 0.07)
                }
                GradientStop {
                    position: 1
                    color: Theme.withAlpha(bubble.ink, 0.18)
                }
            }
            PathAngleArc {
                centerX: bubble.geo.cx
                centerY: bubble.geo.cy
                radiusX: bubble.ringRx
                radiusY: bubble.ringRx
                startAngle: 0
                sweepAngle: 360
            }
        }
        // The rim's soft glow, then the rim
        BubbleArc {
            orbit: bubble
            round: true
            sweep: 360
            line: 4
            alpha: 0.12
        }
        BubbleArc {
            orbit: bubble
            round: true
            sweep: 360
            line: 1
            alpha: 0.5
        }
        BubbleArc {
            orbit: bubble
            from: 180
            line: 1
            alpha: 0.45
        }
    }

    // Front: the near half of the equator, over the core and the devices
    Shape {
        Accessible.ignored: true
        anchors.fill: parent
        visible: bubble.front
        preferredRendererType: Shape.CurveRenderer
        BubbleArc {
            orbit: bubble
            line: 5
            alpha: 0.2
        }
        BubbleArc {
            orbit: bubble
            line: 1.5
            alpha: 1
        }
    }

    // A stroke of the bubble: the rim (round, about the core) or a half of the
    // equator (the ring's ellipse). An inline component does not see the
    // file's ids: the bubble comes in.
    component BubbleArc: ShapePath {
        required property Item orbit
        property bool round: false
        property real from: 0
        property real sweep: 180
        property real line: 1
        property real alpha: 1
        strokeColor: Theme.withAlpha(orbit.ink, alpha)
        strokeWidth: line
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        PathAngleArc {
            centerX: orbit.geo.cx
            centerY: round ? orbit.geo.cy : orbit.geo.ringCy
            radiusX: orbit.ringRx
            radiusY: round ? orbit.ringRx : orbit.geo.ringRy
            startAngle: from
            sweepAngle: sweep
        }
    }
}
