import QtQuick
import qs.Common
import qs.Widgets
import "Coach.js" as Coach

// The three bubbles of a first launch, once each and in order (Coach.js):
// drag a device to the center, turn the ring, the black hole. Each points
// at its place in the scene; a click on it shows the next, and a bubble
// clicked is never shown again, on any surface (Prefs.seeTips).
Item {
    id: bubbles

    required property var scene
    required property var facts   // what Coach.calm reads, from OrbitChrome

    readonly property var night: scene.night
    readonly property int which: Coach.bubble(scene.prefs.tipsSeen, facts)
    readonly property int step: Coach.BUBBLES.indexOf(which) + 1
    // Its words and the scene point it points at, from above
    readonly property var tip: {
        const s = scene;
        if (which === Coach.CENTER)
            return { "text": "Drag a device to the center to connect it", "x": s.cx, "y": s.cy - s.coreSize / 2 };
        if (which === Coach.RING)
            return { "text": "Turn the ring to OFF to switch Bluetooth off", "x": s.cx, "y": s.ringCy - s.ringRy };
        if (which === Coach.HOLE)
            return { "text": "Drop a device in the black hole to hide it", "x": s.holeX, "y": s.holeY - s.bodySize * 0.6 };
        return null;
    }
    // The last one shown, so it keeps its words while it fades out
    property var last: null
    onTipChanged: if (tip)
        last = tip

    anchors.fill: parent
    z: 19500
    visible: opacity > 0.01
    opacity: tip ? 1 : 0
    Behavior on opacity {
        enabled: bubbles.scene.motion
        NumberAnimation {
            duration: 200
        }
    }

    // The tail, pointing down at the place
    Rectangle {
        width: 10
        height: 10
        rotation: 45
        x: (bubbles.last ? bubbles.last.x : 0) - width / 2
        y: card.y + card.height - height / 2 - 1
        color: card.color
        border.width: 1
        border.color: card.border.color
    }
    Rectangle {
        id: card
        readonly property real pad: 12
        width: Math.min(words.implicitWidth, bubbles.width - 48) + pad * 2
        height: words.height + count.implicitHeight + 16
        x: Math.max(8, Math.min(bubbles.width - width - 8, (bubbles.last ? bubbles.last.x : 0) - width / 2))
        y: Math.max(8, (bubbles.last ? bubbles.last.y : 0) - 10 - height)
        radius: 12
        color: bubbles.night.smoke(0.96)
        border.width: 1
        border.color: Theme.withAlpha(bubbles.night.primary, 0.5)

        StyledText {
            id: words
            x: card.pad
            y: 7
            width: card.width - card.pad * 2
            wrapMode: Text.WordWrap
            text: bubbles.last ? bubbles.last.text : ""
            color: bubbles.night.ink(0.9)
            font.pixelSize: Theme.fontSizeSmall
        }
        StyledText {
            id: count
            x: card.pad
            anchors.top: words.bottom
            anchors.topMargin: 2
            text: bubbles.step + " of " + Coach.BUBBLES.length + (bubbles.step < Coach.BUBBLES.length ? " · click for the next" : " · click to close")
            color: bubbles.night.ink(0.5)
            font.pixelSize: Theme.fontSizeSmall - 2
        }
        MouseArea {
            anchors.fill: parent
            enabled: !!bubbles.tip
            cursorShape: Qt.PointingHandCursor
            onClicked: bubbles.next()
        }
    }

    function next() {
        if (which)
            scene.prefs.seeTips(which);
    }
}
