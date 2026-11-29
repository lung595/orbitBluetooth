import QtQuick
import qs.Common

// The rise every card of the scene shares: it rests on the bottom edge, centred,
// slides up (480 ms OutCubic) while it fades in (300 ms), and goes back down the
// same way. The detail card, the hidden list and the volume radar all sit in
// one, so they move alike and the rule lives here only. The size is the host's
// to give; what it holds is its child.
// The detail card's one can be pulled down to close it (`pullable`, through
// PullHandler.qml): it follows the pointer, closes when let go past 72 px or
// flicked down, and springs back otherwise.
Item {
    id: slide

    required property var scene
    property bool shown: false
    property bool pullable: false
    // How far it is pulled down, 0 at rest
    property real pull: 0
    readonly property real closeAt: 72
    property bool _held: false
    property bool _springBack: false

    x: (scene.width - width) / 2
    y: (shown ? scene.height - height - Theme.spacingM : scene.height + 20) + pull
    opacity: shown ? 1 : 0
    visible: opacity > 0.01

    // dy: the pointer's way down since the press (up does not lift it)
    function pullBy(dy) {
        if (!pullable || !shown)
            return;
        _held = true;
        _springBack = false;
        pull = Math.max(0, dy);
        // The focused glyph rides the card: the physics must step again
        scene.wake();
    }
    // vy: the pointer's speed down when let go, px/s
    function letGo(vy) {
        if (!_held)
            return;
        _held = false;
        const close = pull > closeAt || (pull > 16 && vy > 800);
        _springBack = !close;
        pull = 0;
        scene.wake();
        if (close)
            scene.clearFocus();
    }

    Behavior on y {
        enabled: slide.scene.motion && !slide._held
        NumberAnimation {
            duration: 480
            easing.type: slide._springBack ? Easing.OutBack : Easing.OutCubic
        }
    }
    Behavior on opacity {
        enabled: slide.scene.motion
        NumberAnimation {
            duration: 300
        }
    }
}
