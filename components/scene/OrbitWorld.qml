import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.Services
import qs.Widgets
import "../card"
import "../centre"
import "../device"
import "../radar"
import "Depth.js" as Depth
import "Knob.js" as Knob
import "Physics.js" as Physics
import "ScanWave.js" as ScanWave

// The orbit itself, back to front: the two orbits, the scan bubble, the
// connection waves, the host core and its name, the device bodies, and the
// cards that slide up over them. Bodies and cards are siblings so a
// focused body can sit above its card as the card's glyph. While a Listen
// together has the centre, the host's system (its orbits and waves, its core
// and the bodies outside the group) revolves around the group as a sun, and
// falls far behind it (a frosted veil between the two, Depth.js).
Item {
    id: world
    required property var scene
    required property ListModel model   // one entry per device body
    readonly property alias bodies: bodyRepeater
    readonly property alias wiredMembers: wiredRepeater
    readonly property alias beams: beamsLoader
    readonly property alias farOrbit: farOrbitLoader
    readonly property alias nearOrbit: nearOrbitLoader
    readonly property alias focusCard: focusCardItem
    // The card the flying glyph is carried to: the radar's while it is open, else the detail card's
    readonly property Item cardSlide: scene.radar.open ? radarSlide : focusSlide
    readonly property alias radarCard: radarLoader
    readonly property alias tetherLayer: tetherLayerItem
    readonly property alias invitation: inviteLoader
    readonly property alias ring: ringLoader
    readonly property alias ghostView: ghostLoader
    readonly property alias knob: ringKnob

    readonly property real dim: world.scene.cardOpen ? 0.12 : 1
    readonly property var centre: world.scene.centre
    // How far the host's system is from the camera: the camera's progress on the
    // group (a value that follows it, not an animation; Reduce motion: half way)
    readonly property real deep: Depth.level(world.centre.away, world.scene.motion)
    // The scan sphere (ScanBubble, ScanWave.js) while a wave or an echo shows:
    // the age of each of its two waves (-1: not in flight), read once for both halves
    readonly property bool scanning: world.scene.scanBusy && world.scene.active
    readonly property real scanAgeA: scanning && world.scene.motion ? ScanWave.wave(world.scene.fxTime, world.scene.scanFrom, world.scene.scanUntil, 0) : -1
    readonly property real scanAgeB: scanning && world.scene.motion ? ScanWave.wave(world.scene.fxTime, world.scene.scanFrom, world.scene.scanUntil, 1) : -1

    // A ring wave from the connected orbit: outward when a device connects,
    // inward when one leaves. Two waves, so a quick second edge still shows.
    function emitWave(outward) {
        if (!world.scene.motion)
            return;
        (waveA.busy ? waveB : waveA).fire(outward);
    }

    function pulseCore() {
        if (!world.scene.motion)
            return;
        core.pulse();
    }

    // Every body a device can be dropped on, as a plain array: the devices,
    // then the wired outputs listening together
    function bodyList() {
        return Array.from({ length: bodyRepeater.count }, (_, i) => bodyRepeater.itemAt(i)).filter(b => b).concat(wiredRepeater.list());
    }

    // A body drawn under this scene point, if any (devices passing behind
    // the core still get their clicks)
    function bodyAt(x, y) {
        for (let i = 0; i < bodyRepeater.count; i++) {
            const b = bodyRepeater.itemAt(i);
            if (b && !b.leaving && Math.hypot(x - b.px, y - b.py) < Physics.hitDiameter(b) / 2)
                return b;
        }
        return wiredRepeater.at(x, y);
    }

    // A group member (BodyWheel, WiredPointer) or the gauge around the source
    // (CentreRing) under this point: their wheel moves a volume, not the zoom
    function wheelTaken(x, y) {
        if ((bodyAt(x, y)?.role ?? "") !== "")
            return true;
        const r = ringLoader.item;
        if (!r)
            return false;
        const p = r.mapFromItem(world, x, y);
        return Math.hypot(p.x - r.width / 2, p.y - r.height / 2) <= r.radius + r.band;
    }

    // The host's orbits and the waves thrown from them, drawn once in the
    // scene's own layout and carried (moved and scaled, nothing redrawn) to
    // where the sun is: its path and size come from the centre
    Item {
        id: systemLayer
        objectName: "systemLayer"
        width: parent.width
        height: parent.height
        transformOrigin: Item.TopLeft
        scale: world.centre.system.k
        opacity: Depth.farOpacity(world.deep)
        x: world.centre.system.x - world.scene.cx * scale
        y: world.centre.system.y - world.scene.cy * scale

        // Outer field: dotted orbit
        Repeater {
            model: 64
            Rectangle {
                readonly property real a: index / 64 * Math.PI * 2
                readonly property real r: (1 + world.scene.outerMinNorm) / 2
                x: world.scene.cx + Math.cos(a) * world.scene.rx * r - 0.75
                y: world.scene.cy + Math.sin(a) * world.centre.flat.ry * r - 0.75
                width: 1.5
                height: 1.5
                radius: 0.75
                color: "white"
                opacity: 0.2 * world.dim * (world.scene.btOn ? 1 : 0.3)
                visible: world.scene.width > 0
            }
        }

        // The scan sphere's back half: behind the connected ring, the core and the devices
        Loader {
            objectName: "scanBack"
            anchors.fill: parent
            active: world.scanning
            sourceComponent: ScanHalf {
                orbit: world
            }
        }

        // Connected orbit ring
        Shape {
            id: innerRing
            Accessible.ignored: true
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            // Pale while Bluetooth is off, and in between while the knob turns
            opacity: world.dim * Knob.warmth(ringKnob.value)

            readonly property bool guiding: !!world.scene.dragBody && !world.scene.dragBody.holding
            readonly property bool armedIn: guiding && world.scene.dragBody.armed
            // At rest the ring is drawn in depth (the halves below); a drag's
            // guide stays one even line
            readonly property bool deep: !guiding

            // The knob in hand moves it at once
            Behavior on opacity {
                enabled: !ringKnob.turning
                NumberAnimation {
                    duration: 400
                }
            }

            ShapePath {
                strokeColor: innerRing.deep ? "transparent" : innerRing.armedIn ? Theme.withAlpha(world.scene.night.primary, 0.85) : innerRing.guiding ? Theme.withAlpha(world.scene.night.primary, 0.45) : world.scene.night.ink(0.1)
                strokeWidth: innerRing.armedIn ? 1.8 : 1
                fillColor: innerRing.armedIn ? Theme.withAlpha(world.scene.night.primary, 0.05) : "transparent"
                PathAngleArc {
                    centerX: world.scene.cx
                    centerY: world.centre.flat.ringCy
                    radiusX: world.scene.rx * world.scene.innerNorm
                    radiusY: world.centre.flat.ringRy
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            // The ring glows faintly while scanning: a soft light inside it and
            // along it. No Behavior: its opacity follows the effects clock
            Item {
                objectName: "scanGlow"
                anchors.fill: parent
                opacity: !world.scanning ? 0 : world.scene.motion ? ScanWave.glow(world.scene.fxTime, world.scene.scanFrom, world.scene.scanUntil) : (world.scene.discovering ? 1 : 0)
                visible: opacity > 0.005

                // The gradient is round: drawn as a circle, squashed into the ring
                Shape {
                    Accessible.ignored: true
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    transform: Scale {
                        origin.x: world.scene.cx
                        origin.y: world.centre.flat.ringCy
                        yScale: world.centre.flat.ringRy / Math.max(1, world.scene.rx * world.scene.innerNorm)
                    }
                    ShapePath {
                        strokeWidth: -1
                        fillGradient: RadialGradient {
                            centerX: world.scene.cx
                            centerY: world.centre.flat.ringCy
                            centerRadius: world.scene.rx * world.scene.innerNorm
                            focalX: centerX
                            focalY: centerY
                            GradientStop {
                                position: 0
                                color: Theme.withAlpha(world.scene.night.primary, 0)
                            }
                            GradientStop {
                                position: 1
                                color: Theme.withAlpha(world.scene.night.primary, 0.06)
                            }
                        }
                        PathAngleArc {
                            centerX: world.scene.cx
                            centerY: world.centre.flat.ringCy
                            radiusX: world.scene.rx * world.scene.innerNorm
                            radiusY: world.scene.rx * world.scene.innerNorm
                            startAngle: 0
                            sweepAngle: 360
                        }
                    }
                }
                Shape {
                    Accessible.ignored: true
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.withAlpha(world.scene.night.primary, 0.07)
                        strokeWidth: 6
                        fillColor: "transparent"
                        PathAngleArc {
                            centerX: world.scene.cx
                            centerY: world.centre.flat.ringCy
                            radiusX: world.scene.rx * world.scene.innerNorm
                            radiusY: world.centre.flat.ringRy
                            startAngle: 0
                            sweepAngle: 360
                        }
                    }
                    ShapePath {
                        strokeColor: Theme.withAlpha(world.scene.night.primary, 0.3)
                        strokeWidth: 1.8
                        fillColor: "transparent"
                        PathAngleArc {
                            centerX: world.scene.cx
                            centerY: world.centre.flat.ringCy
                            radiusX: world.scene.rx * world.scene.innerNorm
                            radiusY: world.centre.flat.ringRy
                            startAngle: 0
                            sweepAngle: 360
                        }
                    }
                }
            }

            // The ring in depth: the near half (bottom, 0° to 180° clockwise)
            // bright, the far half faint, and a middle step at each side so
            // the planets seem to come round from behind. Laid out once, never
            // animated: moving an arc re-tessellates it.
            Shape {
                Accessible.ignored: true
                anchors.fill: parent
                visible: innerRing.deep
                preferredRendererType: Shape.CurveRenderer

                RingArc {
                    orbit: world
                    from: 12
                    sweep: 156
                    alpha: 0.16
                }
                RingArc {
                    orbit: world
                    from: 168
                    sweep: 24
                    alpha: 0.11
                }
                RingArc {
                    orbit: world
                    from: 192
                    sweep: 156
                    alpha: 0.06
                }
                RingArc {
                    orbit: world
                    from: 348
                    sweep: 24
                    alpha: 0.11
                }
            }
        }

        // The connected ring turned like a radio knob switches Bluetooth
        RingKnob {
            id: ringKnob
            anchors.fill: parent
            scene: world.scene
        }

        // A piece of the connected ring, for the ring in depth (an inline
        // component does not see the file's ids: the world comes in)
        component RingArc: ShapePath {
            required property Item orbit
            property real from
            property real sweep
            property real alpha
            strokeColor: orbit.scene.night.ink(alpha)
            strokeWidth: 1
            fillColor: "transparent"
            // Square caps would overlap the next piece into a brighter dot
            capStyle: ShapePath.FlatCap
            PathAngleArc {
                centerX: orbit.scene.cx
                centerY: orbit.centre.flat.ringCy
                radiusX: orbit.scene.rx * orbit.scene.innerNorm
                radiusY: orbit.centre.flat.ringRy
                startAngle: from
                sweepAngle: sweep
            }
        }

        // Connection waves (elliptical, follow the orbit's perspective)
        RingWave {
            id: waveA
            scene: world.scene
            geo: world.centre.flat
        }
        RingWave {
            id: waveB
            scene: world.scene
            geo: world.centre.flat
        }
    }

    // The scan sphere's front half, over the core and the devices. It belongs
    // to the host's system: carried like it, and behind the group (and its
    // veil) while a group has the centre
    Loader {
        objectName: "scanFront"
        width: parent.width
        height: parent.height
        transformOrigin: Item.TopLeft
        scale: systemLayer.scale
        opacity: systemLayer.opacity
        x: systemLayer.x
        y: systemLayer.y
        z: world.centre.hostAway ? world.centre.groupZ - 4 : 4000
        active: world.scanning
        sourceComponent: ScanHalf {
            orbit: world
            front: true
        }
    }

    // One half of the scan sphere (ScanBubble): its two waves in flight, and
    // the one still sphere while scanning with Reduce motion. An inline
    // component does not see the file's ids: the world comes in.
    component ScanHalf: Item {
        id: half
        required property Item orbit
        property bool front: false

        ScanBubble {
            scene: half.orbit.scene
            geo: half.orbit.centre.flat
            front: half.front
            age: half.orbit.scanAgeA
            dim: half.orbit.dim
        }
        ScanBubble {
            scene: half.orbit.scene
            geo: half.orbit.centre.flat
            front: half.front
            age: half.orbit.scanAgeB
            dim: half.orbit.dim
        }
        ScanBubble {
            scene: half.orbit.scene
            geo: half.orbit.centre.flat
            front: half.front
            still: true
            visible: half.orbit.scene.discovering && !half.orbit.scene.motion
            dim: half.orbit.dim
        }
    }

    Item {
        id: tetherLayerItem
        anchors.fill: parent
    }

    // Aerial perspective: while a group has the centre, a frosted veil of the
    // sky's colour lies between the host's system (its planets, their names) and
    // the group, so all of it falls back, over any sky (a wallpaper cannot be
    // blurred). It sorts just under the group and moves with it, never animated
    Loader {
        objectName: "farVeil"
        readonly property var group: world.centre.group
        width: world.scene.width
        height: world.scene.height
        x: group.x - width / 2
        y: group.y - height / 2
        z: world.centre.groupZ - 3
        active: Depth.farVeilAlpha(world.deep) > 0
        sourceComponent: Atmosphere {
            anchors.fill: parent
            night: world.scene.night
            tint: 0.2
            strength: Depth.farVeilAlpha(world.deep)
        }
    }

    // The copies' trajectory of a Listen together (CentreOrbit): its far half
    // behind the source, under the beams, and its near half in front of the
    // source but under every copy (a copy is at least 0.25 over the source's
    // order: Centre.bodyZ)
    Loader {
        id: farOrbitLoader
        anchors.fill: parent
        z: world.centre.groupZ - 3
        active: world.centre.shown
        opacity: world.dim
        sourceComponent: CentreOrbit {
            centre: world.centre
            near: false
        }
    }
    Loader {
        id: nearOrbitLoader
        anchors.fill: parent
        z: world.centre.groupZ + 0.2
        active: world.centre.shown
        opacity: world.dim
        sourceComponent: CentreOrbit {
            centre: world.centre
            near: true
        }
    }
    // A Listen together at the centre (OrbitCentre): the beams under the
    // planets, and the volume ring above the far side of the orbit; both sort
    // around the group's own stacking order (the source's is groupZ, a copy's
    // a little over it, the near ones first: Centre.bodyZ)
    Loader {
        id: beamsLoader
        anchors.fill: parent
        z: world.centre.groupZ - 2
        active: world.centre.shown
        opacity: world.dim
        sourceComponent: CentreBeams {
            centre: world.centre
        }
    }
    Loader {
        id: ringLoader
        anchors.fill: parent
        z: world.centre.groupZ - 0.01
        active: world.centre.shown
        opacity: world.dim
        sourceComponent: CentreRing {
            centre: world.centre
        }
    }
    // Above every planet: a device passing in front must not hide what the
    // group listens on
    Loader {
        anchors.fill: parent
        z: 5000
        active: world.centre.shown
        opacity: world.dim
        sourceComponent: CentreLabel {
            centre: world.centre
        }
    }

    // The group the scene proposes (OrbitGhost): a dotted planet on the host's ring,
    // only while there is a proposal. It sorts among the planets as a device does.
    Loader {
        id: ghostLoader
        anchors.fill: parent
        z: world.scene.ghost.stack
        active: world.scene.ghost.shown
        opacity: world.dim
        sourceComponent: GhostGroup {
            ghost: world.scene.ghost
        }
    }

    // The invitation to listen together, only while a device that could is carried
    Loader {
        id: inviteLoader
        readonly property var targets: world.scene.together.candidates(world.scene.dragBody)
        anchors.fill: parent
        z: 9000
        active: targets.length > 0
        sourceComponent: OrbitInvite {
            scene: world.scene
            targets: inviteLoader.targets
        }
    }

    // The known devices' ghosts while Bluetooth is off, under everything else
    Loader {
        anchors.fill: parent
        active: world.scene.onOff.ghosts > 0
        opacity: world.dim
        sourceComponent: OffGhosts {
            scene: world.scene
        }
    }

    // Host core
    OrbitCore {
        id: core
        scene: world.scene
        world: world
        z: world.centre.hostZ
    }

    // The big bang's light, out of the core over it (and a glint as the
    // implosion ends); only while it shows. One fixed gradient, only scaled
    // and faded, so it is a node update per frame and no new geometry
    Loader {
        active: world.scene.onOff.flash > 0
        z: world.centre.hostZ + 1
        sourceComponent: LabelGlow {
            readonly property real span: world.scene.coreSize * 1.6
            x: world.centre.host.x - span / 2
            y: world.centre.host.y - span / 2
            spanX: span
            spanY: span
            color: world.scene.night.primary
            strength: 0.85
            scale: world.scene.onOff.flashScale
            opacity: world.scene.onOff.flash
        }
    }

    LabelGlow {
        x: hostName.x + hostName.width / 2 - width / 2
        y: hostName.y + hostName.height / 2 - height / 2
        z: world.centre.hostZ - 1
        spanX: hostName.width + 26
        spanY: hostName.height + 12
        color: world.scene.night.primary
        strength: 0.16
        opacity: hostName.opacity
        // Only on the glass desktop, like the devices' names
        visible: hostName.text !== "" && world.scene.glass
    }

    // The label spread keeps the devices' names off it (OrbitPhysics)
    readonly property alias hostLabel: hostName
    StyledText {
        id: hostName
        anchors.horizontalCenter: core.horizontalCenter
        // Under the host. It fades as the group takes the centre: the sun is small
        // then, and a name half hidden behind the group reads as a glitch
        y: world.centre.host.y + core.height / 2 * world.centre.host.scale + 4
        z: world.centre.hostZ
        text: UserInfoService.hostname || ""
        color: world.scene.night.ink(0.72)
        font.pixelSize: Math.max(9, Math.round(world.scene.coreSize * 0.14))
        font.letterSpacing: 0.6
        opacity: world.scene.cardOpen ? 0 : 1 - world.centre.away
    }

    Repeater {
        id: bodyRepeater
        model: world.model
        delegate: DeviceBody {
            scene: world.scene
        }
    }

    // The group's wired members, drawn among the planets they listen with
    WiredMembers {
        id: wiredRepeater
        scene: world.scene
    }

    // Black hole contents, slides up like the focus card
    CardSlide {
        scene: world.scene
        shown: world.scene.hiddenOpen
        z: 15000
        width: world.scene.focusCardWidth
        height: Math.min(hiddenCard.implicitHeight, world.scene.height - Theme.spacingM * 2)

        HiddenCard {
            id: hiddenCard
            anchors.fill: parent
            scene: world.scene
        }
    }

    // Focus card (bodies are siblings, so the focused glyph can sit above it)
    // Over the focused glyph: click to mute, wheel for the volume
    PlanetControl {
        scene: world.scene
        z: 20001
    }

    CardSlide {
        id: focusSlide
        scene: world.scene
        shown: world.scene.detailOpen
        pullable: true
        z: 15000
        width: world.scene.focusCardWidth
        height: Math.min(focusCardItem.implicitHeight, world.scene.height - world.scene.focusHeadroom - Theme.spacingM)

        FocusCard {
            id: focusCardItem
            anchors.fill: parent
            scene: world.scene
            slide: focusSlide
        }
    }

    // The volume radar of a listening group, in the same rise as the detail card
    // (it is made while it is open or on its way out, and not otherwise)
    CardSlide {
        id: radarSlide
        scene: world.scene
        shown: world.scene.radar.open
        z: 15000
        width: world.scene.focusCardWidth
        height: Math.min(radarLoader.wanted, world.scene.height - world.scene.focusHeadroom - Theme.spacingM)

        Loader {
            id: radarLoader
            readonly property real wanted: item ? item.wantedHeight : 0
            anchors.fill: parent
            active: world.scene.radar.open || radarSlide.visible
            sourceComponent: RadarView {
                radar: world.scene.radar
            }
        }
    }
}
