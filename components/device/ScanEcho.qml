import QtQuick
import "../scene/ScanWave.js" as ScanWave

// A device's radar echo: when a scan wave reaches it, a soft halo flashes
// round it and a thin ring opens out as it fades; its name and icon keep
// their colors. A binding on the effects clock (ScanWave.echo), not an
// animation: DeviceBody creates it only while the scan sphere shows, with
// motion on. The first device each wave reaches rings the scene's ping.
Item {
    id: echo
    objectName: "scanEcho"
    // The body it belongs to: not named body, as a Loader's inline
    // "body: body" would bind the property to itself
    required property var owner
    anchors.fill: parent

    readonly property var scene: echo.owner.scene
    // Where the sphere is seen to touch the device, in ring radii (the size
    // the wave has then, ScanWave.scale), before the clamp below
    readonly property real seen: {
        const g = echo.scene.centre.sunGeometry();
        const r = g.rx * g.innerNorm, dx = echo.owner.px - g.cx, dy = echo.owner.py - g.cy;
        // On the ring: the equator lies on it, it touches the device at size 1
        if (echo.owner.inSlot)
            return Math.hypot(dx / r, (echo.owner.py - g.ringCy) / g.ringRy);
        // Out on the belt: the rim touches the far half, the bright near
        // equator the near half (in the belt's own plane).
        // shortcut: n jumps when inSlot flips mid-scan (a partial flash, an early ping), upgrade if it shows
        return dy < 0 ? Math.hypot(dx, dy) / r : Math.hypot(dx / r, dy / (g.ry * g.innerNorm));
    }
    // The farthest slot sits just inside REACH (scanEcho.test.qml); one pushed
    // past it answers at the end of the trip
    readonly property real reach: Math.min(ScanWave.REACH, seen)
    readonly property real start: ScanWave.start(echo.scene.coreSize, echo.scene.rx * echo.scene.innerNorm)
    readonly property real flash: ScanWave.echo(echo.scene.fxTime, echo.scene.scanFrom, echo.scene.scanUntil, reach, start)

    // One ping per wave: the birth of the last wave that reached it. Taken
    // as heard when created, so an echo made mid-scan does not ring for a
    // wave that passed before.
    readonly property real born: ScanWave.lastHit(echo.scene.fxTime, echo.scene.scanFrom, echo.scene.scanUntil, reach, start)
    property real heard: -1
    Component.onCompleted: heard = born
    onBornChanged: if (born > heard) {
        heard = born;
        echo.scene.scanEcho(born);
    }

    visible: flash > 0.01

    LabelGlow {
        anchors.centerIn: parent
        color: echo.owner.night.primary
        strength: 0.35
        spanX: echo.owner.diameter * 1.9
        spanY: spanX
        opacity: echo.flash
    }
    // The ring opens out 6 px as it fades
    Rectangle {
        anchors.centerIn: parent
        width: parent.width + 8
        height: width
        radius: width / 2
        color: "transparent"
        border.width: 1.5
        border.color: echo.owner.night.primary
        scale: 1 + 12 * (1 - echo.flash) / width
        opacity: 0.5 * echo.flash
    }
}
