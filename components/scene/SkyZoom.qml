import QtQuick
import "WheelRoute.js" as WheelRoute

// The wheel over the scene: on the sky it zooms the planets and the core
// (scene.zoom, never saved); over what has a volume (a group member, the
// gauge, the card, the radar, the menu) it lets the event through to it.
// WheelRoute keeps each gesture on the target it started on. It sits above
// the sky and the chrome but takes no button and no hover, so clicks and the
// pointer still reach what lies below.
MouseArea {
    id: sky
    required property var scene

    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    // The gesture so far (WheelRoute.route)
    property var _gesture: null

    onWheel: w => handle(w)

    function handle(w) {
        _gesture = WheelRoute.route(_gesture, Date.now(), scene.wheelTaken(w.x, w.y), w.angleDelta.y);
        w.accepted = _gesture.target === "zoom";
        if (!w.accepted || _gesture.notches === 0)
            return;
        scene.zoom = WheelRoute.zoomStep(scene.zoom, _gesture.notches);
        scene.wake();
    }
}
