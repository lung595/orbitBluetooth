import QtQuick
import qs.Common
import qs.Widgets

// The contextual hint under the orbit: what releasing a dragged device will
// do, or how to find devices when there are none.
StyledText {
    id: hint
    required property var scene
    required property int bodyCount   // device bodies in the orbit

    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(implicitWidth, parent.width - 96)
    horizontalAlignment: Text.AlignHCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: hint.scene.glass ? Math.round(hint.scene.height * 0.1) : Theme.spacingS
    opacity: hint.scene.cardOpen ? 0 : hint.live ? 0.6 : 0
    color: "white"
    font.pixelSize: Theme.fontSizeSmall - 1
    font.letterSpacing: 0.4
    // The last hint shown, so it fades out with its words on
    property string last: ""
    onLiveChanged: if (live)
        last = live
    Component.onCompleted: last = live
    text: live || last
    readonly property string live: {
        const b = hint.scene.dragBody;
        if (b && b.hideArmed)
            return hint.scene.together.isMember(b.address) ? "It listens together: pull it out of the group first" : "Release to hide";
        if (b && hint.scene.togetherDrop)
            return hint.scene.together.hint(b, hint.scene.togetherDrop);
        if (b) {
            if (b.phase === "connecting")
                return b.armed ? "Release to cancel" : "Pull away to cancel";
            if (b.connected) {
                const what = hint.scene.together.isMember(b.address) ? "leave the group" : "disconnect";
                if (!b.armed && hint.scene.together.candidates(b).length)
                    return "Drop it on another device to listen together, or pull away to " + what;
                return (b.armed ? "Release to " : "Pull away to ") + what;
            }
            return b.armed ? "Release to connect" : "Bring it closer to connect";
        }
        if (hint.scene.btOn && hint.bodyCount === 0)
            return hint.scene.discovering ? "Looking for devices..." : "Click the center to scan";
        return "";
    }
    Behavior on opacity {
        NumberAnimation {
            duration: 200
        }
    }
}
