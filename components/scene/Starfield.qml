import QtQuick
import QtQuick.Shapes
import qs.Common
import "Sky.js" as Sky

// Deep-space backdrop. The stars are painted once into two Canvases, a far
// and a near plane (re-painted only on resize/theme change); everything that
// moves is a few cheap items driven by the scene clock and a timer: the
// biggest stars twinkle, the nebulae breathe, the near plane drifts, a
// satellite passes now and then, and the shooting stars.
Item {
    id: root
    readonly property NightColors night: NightColors {}

    property real clock: 0
    property bool animate: true
    property bool shootingStars: true
    property string density: "normal"
    property color tint: root.night.primary
    property color tint2: root.night.tertiary
    // Desktop glass: no opaque fill, everything fades out toward the edges
    property bool vignette: false
    // Rounded frame: the visible area sits `inset` px inside (parallax margin)
    property real radius: 0
    property real inset: 0
    // How far the sky leans away from a dragged device (OrbitBackdrop moves it
    // by that much); the near plane leans as far again
    property point lean: Qt.point(0, 0)
    // How far `lean` can reach (px): the near plane keeps that far, and its drift, inside the frame
    // shortcut: the canvases do not repaint when reach changes alone (today it only changes with
    // the scene's size, which repaints them), repaint on reachChanged once it can change by itself
    property real reach: 0

    readonly property real _densityFactor: density === "low" ? 0.55 : density === "high" ? 1.6 : 1
    readonly property bool _framed: radius > 0 && !vignette
    // Every star, in paint order; the live ones (the twinkling stars) are items, not paint
    readonly property var _stars: Sky.stars(width, height, _densityFactor, vignette)
    // The near plane moves against the frame, which only clips a canvas: its
    // stars and the live ones on it are taken from that far inside the frame
    readonly property real _nearInset: !_framed ? 0 : inset + Math.hypot(Sky.DRIFT_X, Sky.DRIFT_Y) + reach
    readonly property var _live: Sky.live(_stars, width, height, _nearInset, _framed ? radius : 0)

    function _near(s) {
        return s.big && Sky.inFrame(s.x, s.y, width, height, _nearInset, _framed ? radius : 0);
    }

    // Paints the stars that `keep` keeps and that are not live, clipped like the sky
    function _paintStars(ctx, keep) {
        const skip = new Set(root._live.map(s => s.i));
        for (const s of root._stars) {
            if (skip.has(s.i) || !keep(s))
                continue;
            ctx.fillStyle = s.tinted ? Qt.rgba(root.tint.r, root.tint.g, root.tint.b, s.a) : Qt.rgba(1, 1, 1, s.a);
            ctx.beginPath();
            ctx.arc(s.x, s.y, s.r, 0, Math.PI * 2);
            ctx.fill();
        }
    }
    // Keep the painted stars inside the rounded frame (the nebulae are clipped by their own PathRectangle)
    function _clip(ctx, w, h) {
        if (root._framed) {
            const i = root.inset;
            ctx.beginPath();
            ctx.roundedRect(i, i, w - 2 * i, h - 2 * i, root.radius, root.radius);
            ctx.clip();
        }
    }

    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.radius > 0 ? root.inset : 0
        radius: root.radius
        visible: !root.vignette
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.tint(root.night.sky, Theme.withAlpha(root.tint2, 0.06))
            }
            GradientStop {
                position: 1
                color: Qt.tint(root.night.skyDeep, Theme.withAlpha(root.tint, 0.05))
            }
        }
    }

    // The nebulae as gradient fills under the stars, over the whole frame (so
    // they keep its rounded corners): the opacity breathes and the middle
    // drifts, which changes the fill's material but neither its geometry nor a paint
    Repeater {
        model: Sky.nebulae(root.vignette)
        Shape {
            id: blob
            Accessible.ignored: true
            required property var modelData
            required property int index
            readonly property color tone: modelData[3] === 2 ? root.tint2 : root.tint
            readonly property var breath: root.animate ? Sky.breath(index, root.clock) : ({
                    "opacity": Sky.REST,
                    "dx": 0
                })
            readonly property real edge: root._framed ? root.inset : 0
            function stop(k) {
                return Qt.rgba(tone.r, tone.g, tone.b, modelData[4] * Sky.PEAK * k);
            }
            anchors.fill: parent
            opacity: breath.opacity
            preferredRendererType: Shape.GeometryRenderer

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                // A smooth falloff (1 - smoothstep): no rim where it ends
                fillGradient: RadialGradient {
                    centerX: blob.modelData[0] * blob.width + blob.breath.dx
                    centerY: blob.modelData[1] * blob.height
                    centerRadius: blob.modelData[2] * Math.max(blob.width, blob.height)
                    focalX: centerX
                    focalY: centerY
                    GradientStop {
                        position: 0
                        color: blob.stop(1)
                    }
                    GradientStop {
                        position: 0.2
                        color: blob.stop(0.896)
                    }
                    GradientStop {
                        position: 0.4
                        color: blob.stop(0.648)
                    }
                    GradientStop {
                        position: 0.6
                        color: blob.stop(0.352)
                    }
                    GradientStop {
                        position: 0.8
                        color: blob.stop(0.104)
                    }
                    GradientStop {
                        position: 1
                        color: blob.stop(0)
                    }
                }
                PathRectangle {
                    x: blob.edge
                    y: blob.edge
                    width: blob.width - 2 * blob.edge
                    height: blob.height - 2 * blob.edge
                    radius: root._framed ? root.radius : 0
                }
            }
        }
    }

    // The far plane: the small stars
    Canvas {
        id: canvas
        Accessible.ignored: true
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: root
            function onTintChanged() {
                canvas.requestPaint();
            }
            function onDensityChanged() {
                canvas.requestPaint();
            }
            function onVignetteChanged() {
                canvas.requestPaint();
            }
            function onRadiusChanged() {
                canvas.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height;
            if (w <= 0 || h <= 0)
                return;
            root._clip(ctx, w, h);
            root._paintStars(ctx, s => !root._near(s));
        }
    }

    // The near plane, the big stars and the live ones, painted once and only
    // carried: it leans away from a dragged device as far again as the whole sky
    // (eased like it), and drifts slowly on the clock (no Behavior on the clock)
    Item {
        width: root.width
        height: root.height
        x: root.lean.x
        y: root.lean.y
        Behavior on x {
            enabled: root.animate
            NumberAnimation {
                duration: 500
                easing.type: Easing.OutCubic
            }
        }
        Behavior on y {
            enabled: root.animate
            NumberAnimation {
                duration: 500
                easing.type: Easing.OutCubic
            }
        }

        Item {
            readonly property var drift: root.animate ? Sky.drift(root.clock) : Qt.point(0, 0)
            width: root.width
            height: root.height
            x: drift.x
            y: drift.y

            Canvas {
                id: nearCanvas
                Accessible.ignored: true
                anchors.fill: parent
                renderStrategy: Canvas.Cooperative
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()

                Connections {
                    target: root
                    function onTintChanged() {
                        nearCanvas.requestPaint();
                    }
                    function onDensityChanged() {
                        nearCanvas.requestPaint();
                    }
                    function onVignetteChanged() {
                        nearCanvas.requestPaint();
                    }
                    function onRadiusChanged() {
                        nearCanvas.requestPaint();
                    }
                }

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = width, h = height;
                    if (w <= 0 || h <= 0)
                        return;
                    root._clip(ctx, w, h);
                    root._paintStars(ctx, s => root._near(s));
                }
            }

            // The biggest stars twinkle, at their painted place, size and tint;
            // still, each is at its painted alpha (the painted sky)
            // A fixed count, so a resize moves them instead of making them again
            Repeater {
                model: Sky.LIVE
                Rectangle {
                    required property int index
                    readonly property var star: root._live[index] ?? null
                    visible: star !== null
                    x: star ? star.x - star.r : 0
                    y: star ? star.y - star.r : 0
                    width: star ? star.r * 2 : 0
                    height: width
                    radius: width / 2
                    antialiasing: true
                    color: star?.tinted ? root.tint : "white"
                    opacity: star ? star.a * (root.animate ? Sky.twinkle(star, root.clock) : 1) : 0
                }
            }
        }
    }

    // A satellite now and then, a pure function of the clock (no timer), only
    // with the shooting stars; never with Reduce motion
    Rectangle {
        readonly property var pass: root.shootingStars && root.animate ? Sky.satellite(root.clock, root.width, root.height) : null
        // Seen only inside the frame, and faded with the glass's vignette
        readonly property real seen: !pass ? 0 : root.vignette ? Sky.fade(pass.x, pass.y, root.width, root.height, true) : root._framed && !Sky.inFrame(pass.x, pass.y, root.width, root.height, root.inset, root.radius) ? 0 : 1
        visible: seen > 0
        x: pass ? pass.x - 0.75 : 0
        y: pass ? pass.y - 0.75 : 0
        width: 1.5
        height: 1.5
        radius: 0.75
        antialiasing: true
        color: "white"
        opacity: pass ? pass.a * seen : 0
    }

    // Shooting star: a head and a tail of short segments laid along its last
    // positions, so the trail really follows the path when it bends
    Item {
        anchors.fill: parent
        visible: meteorAnim.running

        Repeater {
            id: trail
            model: meteorAnim.segments
            Rectangle {
                transformOrigin: Item.Left
                height: 1.5
                radius: 0.75
                color: "white"
                opacity: 0
            }
        }

        Rectangle {
            id: meteorHead
            width: 3
            height: 3
            radius: 1.5
            color: "white"
            opacity: 0
        }
    }

    // Where the black hole sits in this item's coordinates (radius 0 = none):
    // passing stars are pulled in, and swallowed inside the horizon
    property real holeX: 0
    property real holeY: 0
    property real holeR: 0
    signal swallowed

    // Shooting star flight, driven by a plain 60 Hz timer rather than a QML
    // animation: a running animation makes every shell window (bars,
    // wallpaper) redraw at the display rate, a timer only repaints this one.
    // Always from the top left toward the bottom right (15° to 60° below the
    // horizontal), with a random start, angle, length and speed; it speeds up along the way
    // (like the old InQuad), and near the black hole its path bends toward it
    // (thin-lens gravity, a ∝ 1/r²) or ends inside the horizon.
    Timer {
        id: meteorAnim
        readonly property int segments: 16
        property real hx: 0
        property real hy: 0
        property real dx: 1        // unit direction of travel
        property real dy: 0
        property real base: 0      // px/s, mean speed
        property real life: 0.64   // s, flight time
        property real t: 0
        property double last: 0
        property bool captured: false
        property real fade: 1      // envelope once captured or out of view
        property var pts: []       // head positions, newest first
        interval: 16
        repeat: true

        function launch() {
            const w = root.width, h = root.height;
            const ang = (15 + Math.random() * 45) * Math.PI / 180;
            dx = Math.cos(ang);
            dy = Math.sin(ang);
            const len = w * (root.vignette ? 0.22 + Math.random() * 0.14 : 0.3 + Math.random() * 0.25);
            life = 0.5 + Math.random() * 0.3;
            base = len / life;
            // About one star in four is aimed past the black hole, at a random
            // distance from it: some just bend, some are swallowed. The others
            // start anywhere in the top-left part of the sky.
            if (root.holeR > 0 && Math.random() < 0.25) {
                const b = root.holeR * (0.6 + Math.random() * 3) * (Math.random() < 0.5 ? -1 : 1);
                hx = root.holeX - dy * b - dx * len / 2;
                hy = root.holeY + dx * b - dy * len / 2;
            } else {
                const m = root.vignette ? 0.2 : 0.05;   // desktop: keep to the middle
                hx = w * (m + Math.random() * (0.55 - m));
                hy = h * (m + Math.random() * (0.45 - m));
            }
            t = 0;
            captured = false;
            fade = 1;
            pts = [];
            last = Date.now();
            draw(0);
            restart();
        }

        function tick() {
            const now = Date.now();
            const dt = Math.min(0.05, (now - last) / 1000);
            last = now;
            t += dt;
            const p = Math.min(1, t / life);
            if (!captured) {
                const v = base * (0.5 + p);   // accelerates: 0.5 → 1.5 × mean
                let vx = dx * v, vy = dy * v;
                if (root.holeR > 0) {
                    const rx = root.holeX - hx, ry = root.holeY - hy;
                    const r2 = rx * rx + ry * ry;
                    const r = Math.sqrt(r2);
                    if (r < root.holeR * 1.05) {
                        captured = true;
                        root.swallowed();
                    } else {
                        // Deflection ≈ 1 rad at one horizon radius, fading as 1/r²
                        const g = 0.5 * base * base * root.holeR / (r2 + root.holeR * root.holeR * 0.1);
                        vx += rx / r * g * dt;
                        vy += ry / r * g * dt;
                        const n = Math.hypot(vx, vy);
                        dx = vx / n;
                        dy = vy / n;
                    }
                }
                if (!captured) {
                    hx += dx * v * dt;
                    hy += dy * v * dt;
                }
            }
            if (captured || p >= 1)
                fade = Math.max(0, fade - dt / (captured ? 0.15 : 0.25));
            draw(p);
            if (fade <= 0)
                stop();
        }

        function draw(p) {
            if (!captured)
                pts = [Qt.point(hx, hy)].concat(pts).slice(0, segments + 1);
            // Fade in over the first 18 %, then held; out at the end
            const env = (p < 0.18 ? p / 0.18 : 1) * fade;
            // A little brighter close to the hole: the light is focused
            let boost = 1;
            if (root.holeR > 0) {
                const d = Math.hypot(hx - root.holeX, hy - root.holeY) / (root.holeR * 3);
                boost = 1 + 0.5 * Math.exp(-d * d);
            }
            meteorHead.x = hx - 1.5;
            meteorHead.y = hy - 1.5;
            meteorHead.opacity = captured ? 0 : Math.min(1, 0.95 * env * boost);
            for (let i = 0; i < segments; i++) {
                const seg = trail.itemAt(i);
                if (!seg)
                    continue;
                const a = pts[i], b = pts[i + 1];
                if (!a || !b) {
                    seg.opacity = 0;
                    continue;
                }
                seg.x = a.x;
                seg.y = a.y - seg.height / 2;
                seg.width = Math.hypot(b.x - a.x, b.y - a.y) + 0.5;
                seg.rotation = Math.atan2(b.y - a.y, b.x - a.x) * 180 / Math.PI;
                seg.opacity = Math.min(1, 0.85 * (1 - i / segments) * env * boost);
            }
        }

        onTriggered: tick()
    }

    // Rare: one every 12 to 32 s, only while the scene is awake
    Timer {
        running: root.animate && root.shootingStars && root.visible
        repeat: true
        interval: 10000
        onTriggered: {
            interval = 12000 + Math.random() * 20000;
            meteorAnim.launch();
        }
    }
}
