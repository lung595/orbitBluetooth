import QtQuick
import qs.Common
import qs.Widgets
import "../centre/Perspective.js" as Perspective
import "../centre/Sun.js" as Sun
import "../device"
import "../device/DeviceCatalog.js" as Catalog
import "../device/Spoken.js" as Spoken
import "../common/Hidden.js" as Hidden

// The "Hidden" planet: a small black hole parked in a corner of the scene.
// Devices dragged into it disappear from the orbit (they stay connected);
// clicking it lists them so they can be brought back. Its "Hidden · N" always
// shows, and on hover the icons of what it holds orbit in its disk.
//
// The look is one fragment shader that lenses the starfield behind it, in
// one of two styles picked in the settings: shaders/gargantua.frag
// (realistic, with an accretion disk) or shaders/tesseract.frag. Cost: the sky patch is re-sampled only when the stars
// change, and the tesseract only turns while the scene is awake, so a still
// scene renders nothing.
Item {
    id: hole
    readonly property NightColors night: NightColors {}

    required property var scene
    // The starfield item to bend (a sibling below this one)
    required property Item sky
    property int count: 0
    // 0 .. 1: how close a dragged device is (the hole "feeds" on it)
    property real feed: 0
    property real spin: 0
    // 0 .. 1: brief glow after swallowing a shooting star
    property real flash: 0
    // A device is carried towards it from a list (the group chooser): it shows an eye
    property bool eye: false

    // Seen in profile it is as near or as far as the belt slot it floats in, and as
    // big or small as a body there (Perspective.leanAt), and it shrinks with the host's
    // system while a group has the centre (Sun.holeScale); the scene's own view leaves it as it was
    readonly property real lean: Perspective.leanAt(scene, scene.holeY, scene.centre.profile) * Sun.holeScale(scene.centre.away)
    readonly property real horizon: Math.round(scene.bodySize * 0.2 * lean)
    readonly property real lensRadius: horizon * 3
    readonly property bool hovered: area.containsMouse

    signal clicked

    width: lensRadius * 2
    height: width

    // Sky patch under the hole, re-rendered only when the stars change
    ShaderEffectSource {
        id: patch
        sourceItem: hole.sky
        sourceRect: Qt.rect(hole.x - hole.sky.x, hole.y - hole.sky.y, hole.width, hole.height)
        textureSize: Qt.size(Math.ceil(hole.width), Math.ceil(hole.height))
        live: !hole.scene.glass
        hideSource: false
        visible: false
    }

    ShaderEffect {
        Accessible.ignored: true
        anchors.fill: parent
        readonly property var source: patch
        readonly property real sizePx: hole.width
        property real horizon: hole.horizon * (hole.hovered ? 1.06 : 1) * (1 + 0.12 * hole.feed)
        readonly property real strength: 1 + 0.45 * hole.feed + (hole.hovered ? 0.1 : 0) + 0.6 * hole.flash
        readonly property real spin: hole.spin
        readonly property color rimA: hole.night.primary
        readonly property color rimB: hole.night.tertiary
        // Lensing needs an opaque sky to redraw; the desktop's sky is
        // see-through (redrawing it would leave a grey disc), so it is off there
        readonly property real lens: hole.scene.glass ? 0 : 1
        readonly property color backdrop: hole.night.sky
        // Both shaders share one uniform block: switching style is just this
        fragmentShader: hole.scene.prefs.holeStyle === "tesseract" ? Qt.resolvedUrl("../../shaders/tesseract.frag.qsb") : Qt.resolvedUrl("../../shaders/gargantua.frag.qsb")

        Behavior on horizon {
            enabled: hole.scene.motion
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    // Dust falling in while it holds devices: three grains placed from spin
    // alone, which step() only advances while awake, so they cost a binding
    // and stop with the scene; no model at all when off
    Repeater {
        model: hole.scene.motion && hole.count > 0 ? 3 : 0
        Rectangle {
            required property int index
            readonly property real u: (hole.spin * 0.08 + index / 3) % 1
            readonly property real angle: hole.spin * 1.2 + index * 2.1 + 4 * u * u
            readonly property real dist: hole.lensRadius * (1 - u)
            x: hole.width / 2 + Math.cos(angle) * dist - width / 2
            y: hole.height / 2 + Math.sin(angle) * dist - height / 2
            width: 1.2
            height: 1.2
            radius: 0.6
            color: hole.night.tertiary
            opacity: 0.35 * u * (1 - u) * 4
        }
    }

    // Name + how many devices it holds
    LabelGlow {
        x: holeName.x + holeName.width / 2 - width / 2
        y: holeName.y + holeName.height / 2 - height / 2
        spanX: holeName.width + 26
        spanY: holeName.height + 12
        color: hole.night.primary
        strength: 0.14
        // Only on the glass desktop, like the devices' names
        visible: hole.scene.glass
    }

    // The label spread keeps the devices' names off it (OrbitPhysics)
    readonly property alias label: holeName
    StyledText {
        id: holeName
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + hole.horizon + 6
        text: hole.count > 0 ? "Hidden · " + hole.count : "Hidden"
        color: Qt.rgba(1, 1, 1, hole.hovered || hole.feed > 0.3 ? 0.88 : 0.7)
        font.pixelSize: Math.max(9, Math.round(hole.scene.bodySize * 0.2 * hole.lean))
        font.letterSpacing: 0.4
        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }
    }

    // On hover, what it holds: up to six icons orbiting in the disk, placed from
    // spin alone like the dust (it only turns while awake, and the hover wakes
    // the scene), dimmer and smaller on the far side. Not behind the shader:
    // the lensed sky it draws is opaque and would hide that half
    Item {
        id: preview
        anchors.fill: parent
        opacity: hole.hovered ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: hole.scene.motion
            NumberAnimation {
                duration: 180
            }
        }

        Repeater {
            id: held
            model: preview.visible && hole.count > 0 ? Hidden.preview(hole.scene.prefs.hiddenDevices, hole.scene.deviceMap, 6) : []
            DeviceGlyph {
                required property var modelData
                required property int index
                readonly property real angle: hole.spin * 0.9 + index * 2 * Math.PI / held.count
                // -1 far (up) .. 1 near (down)
                readonly property real near: Math.sin(angle)
                x: hole.width / 2 + Math.cos(angle) * hole.horizon * 2.3 - width / 2
                y: hole.height / 2 + near * hole.horizon * 0.7 - height / 2
                width: hole.scene.bodySize * 0.32 * hole.lean * (0.85 + 0.15 * near)
                height: width
                z: near
                kind: Catalog.resolve(modelData.device ?? { "name": modelData.name }, hole.scene.prefs.glyphOverrides)
                color: Qt.rgba(1, 1, 1, 0.9)
                stroke: 1.4
                opacity: 0.7 + 0.3 * near
            }
        }
    }

    // What a device carried here is going to do: it is hidden
    DankIcon {
        anchors.centerIn: parent
        name: "visibility_off"
        size: Math.max(12, Math.round(hole.horizon * 1.5))
        color: Qt.rgba(1, 1, 1, 1)
        opacity: hole.eye ? 0.3 + 0.7 * hole.feed : 0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: hole.scene.motion
            NumberAnimation {
                duration: 160
            }
        }
    }

    MouseArea {
        id: area
        anchors.centerIn: parent
        // Comfortable target even though the hole itself is tiny
        width: Math.max(hole.horizon * 3.2, hole.scene.bodySize)
        height: width
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        Accessible.role: Accessible.Button
        Accessible.name: Spoken.hidden(hole.count)
        Accessible.description: "Opens the hidden devices"
        Accessible.onPressAction: hole.clicked()
        onClicked: hole.clicked()
        onContainsMouseChanged: hole.scene.wake()
    }
}
