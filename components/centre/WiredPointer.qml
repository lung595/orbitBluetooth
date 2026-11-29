import QtQuick
import "../scene/Physics.js" as Physics
import "../scene/Hold.js" as Hold
import "../scene"
import "../volume"
import "WiredSign.js" as Sign

// The mouse and the wheel over a wired member of the group, on the rounded
// square it is drawn with. A click opens the volume radar on its level, since
// there is no detail card for an output that is not Bluetooth (D271); a
// right-click, or a press held 500 ms, opens its menu, and a drag past 5 px
// pulls it out of the group like a Bluetooth member (the scene owns the drag), so a group of wired outputs alone
// stays in hand and no gesture on it is met with silence (value 10). The wheel
// sets its level (over the source, the general one), as on any member.
MouseArea {
    id: pointer
    required property var body

    // At least the body, as the scene's own click search sees it
    // (Physics.hitDiameter): a member drawn small still has a usable zone
    anchors.centerIn: parent
    width: Physics.hitDiameter(pointer.body)
    height: width
    hoverEnabled: true
    preventStealing: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    enabled: !pointer.body.scene.cardOpen
    cursorShape: pointer.body.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
    // The shape itself: the box's corners belong to what lies behind. The wheel
    // below is held to the same zone.
    containmentMask: QtObject {
        function contains(point: point): bool {
            return Sign.inside(point.x - pointer.width / 2, point.y - pointer.height / 2, pointer.width);
        }
    }

    property point pressPoint
    property point menuPoint
    // This press has carried the body: once the drag is over (Escape puts
    // it back) the press neither picks it up again nor ends as a click
    property bool _dragged: false

    HoldRing {
        id: hold
        night: pointer.body.scene.night
        onHeld: pointer.body.scene.openMenu(pointer.body, pointer.menuPoint)
    }
    // A card opened in the middle of a press: nothing is left to hold
    onEnabledChanged: if (!enabled)
        hold.cancel()

    function worldPoint(m) {
        return mapToItem(pointer.body.scene.world, m.x, m.y);
    }

    onPressed: m => {
        pressPoint = worldPoint(m);
        menuPoint = mapToItem(pointer.body.scene, m.x, m.y);
        _dragged = false;
        if (m.button === Qt.RightButton)
            pointer.body.scene.openMenu(pointer.body, menuPoint);
        else
            hold.begin();
    }
    onPositionChanged: m => {
        if (!pressed || pressedButtons & Qt.RightButton || hold.fired || (_dragged && !pointer.body.dragging))
            return;
        const p = worldPoint(m);
        if (!pointer.body.dragging && Hold.moved(pressPoint, p)) {
            hold.cancel();
            _dragged = true;
            pointer.body.scene.beginDrag(pointer.body, p);
        }
        if (pointer.body.dragging)
            pointer.body.scene.updateDrag(p);
    }
    onReleased: m => {
        if (m.button === Qt.RightButton)
            return;
        // The release of the press that opened the menu is no click; settle()
        // first, for a release past HOLD_MS the Timer has not seen yet
        hold.settle();
        const spent = hold.fired;
        hold.cancel();
        if (spent)
            return;
        if (pointer.body.dragging)
            pointer.body.scene.endDrag();
        else if (!_dragged)
            pointer.body.scene.focusOn(pointer.body);
    }
    onCanceled: {
        hold.cancel();
        if (pointer.body.dragging)
            pointer.body.scene.endDrag();
    }
    onContainsMouseChanged: pointer.body.scene.wake()

    NotchWheel {
        onTurned: notches => pointer.body.centre.volume.turn(pointer.body.address, notches > 0 ? 1 : -1)
    }
}
