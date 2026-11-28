pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import "../card"
import "../together/Choice.js" as Choice
import "MenuEntries.js" as Entries
import "Physics.js" as Physics

// Right-click menu of an orbiting device: connect/disconnect, the headset's
// noise-control modes when it has them, "Create a group…" (or "Add to the
// group…") for a device outside the group that can play sound, "Remove from
// group" for a member (a wired one reads "Disconnect": it leaves and stays
// plugged in), "Hide" (into the black hole) and "Forget" (unpair), which asks
// for a second click. Which entries, in which order, is MenuEntries.js; adding
// a device to the group and stopping it are the group's, not a member's.
// It lives inside the scene (no extra window) and closes on any choice,
// a click elsewhere or Escape. "Create a group…" does not close it: the
// group chooser takes the place of the entries until a group is made.
// The keys work as in the group chooser: Up and Down move a highlight along
// the entries, Return or Space choose the highlighted one.
Item {
    id: menu
    readonly property PaperColors paper: PaperColors {}

    required property var scene
    property var body: null
    readonly property bool open: !!body
    // "Forget" was clicked once: the next click on it unpairs
    property bool confirmForget: false
    // The group chooser is open in place of the entries
    property bool choosing: false
    // The entry under the pointer or the arrow keys (-1: none yet)
    property int current: -1
    property point _at

    readonly property var entries: {
        const b = body;
        if (!b)
            return [];
        const info = b.ancCapable ? scene.ancFor(b.address) : null;
        const member = scene.together.isMember(b.address);
        return Entries.list({
            "device": !!b.device,
            "wired": !!b.wired,
            "phase": b.phase,
            "connected": b.connected,
            "modes": info?.features?.modes,
            "mode": info?.state?.mode ?? "",
            "member": member,
            "groupEntry": scene.together.canGroup(b) ? Choice.labels(scene.together.members(), member).entry : "",
            "paired": !!(b.device && b.paired),
            "confirmForget": confirmForget
        });
    }

    function popup(b, point) {
        confirmForget = false;
        choosing = false;
        current = -1;
        _at = point;
        body = b;
        if (b.ancCapable)
            scene.ancWatch(b.address, true);   // fetch the current mode
        _watching = b.ancCapable ? b.address : "";
        _service = scene.ancService;
        panel.forceActiveFocus();   // takes the keys from the host, for the arrows
    }

    // Arrows move, never past the first or the last entry (from none, Down
    // starts at the first and Up at the last); Return or Space choose. True
    // when the key was for the menu.
    function press(key) {
        const n = entries.length;
        if (!n)
            return false;
        if (key === Qt.Key_Up || key === Qt.Key_Down) {
            const by = key === Qt.Key_Down ? 1 : -1;
            current = current < 0 || current >= n ? (by > 0 ? 0 : n - 1) : Math.max(0, Math.min(n - 1, current + by));
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (current >= 0 && current < n)
                choose(entries[current].id);
        } else {
            return false;
        }
        return true;
    }

    // The group chooser on its own, for the group's radar ("Add a device…"): the
    // page "Create a group…" opens, without the entries before it
    function addDevices(b, point) {
        popup(b, point);
        choosing = true;
    }

    property string _watching: ""
    // The daemon's AncService, kept from the popup: it outlives the scene,
    // which may already be half gone when the menu is destroyed
    property var _service: null
    // The popout or the Control Center closed with the menu open: the view
    // it took is given back, or the helper would keep running for nobody
    // (audit 2026-11)
    Component.onDestruction: {
        if (_watching && _service)
            _service.watch(_watching, false);
    }
    function close() {
        if (_watching)
            scene.ancWatch(_watching, false);
        _watching = "";
        if (choosing || panel.activeFocus) {
            choosing = false;
            scene.forceActiveFocus();   // the chooser or the entries had the keyboard
        }
        body = null;
    }

    function choose(id) {
        // Forgetting unpairs: the first click only arms it
        if (id === "forget" && !confirmForget) {
            confirmForget = true;
            return;
        }
        // A group is made on its own page: the menu stays until it is done
        if (id === "group") {
            choosing = true;
            return;
        }
        const b = body;
        close();
        if (!b)
            return;
        if (id === "connect")
            scene.startConnect(b);
        else if (id === "disconnect")
            scene.startDisconnect(b);
        else if (id === "cancel")
            scene.cancelConnect(b);
        else if (id === "leave")
            scene.together.leave(b.address);
        else if (id === "hide")
            scene.hideBody(b);
        else if (id === "forget")
            scene.forget(b);
        else if (id.startsWith("anc:"))
            scene.ancSend(b.address, "mode", id.slice(4));
    }

    anchors.fill: parent
    visible: open

    // Click anywhere else closes it
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.close()
    }

    Rectangle {
        id: panel
        objectName: "menuPanel" // found by the tests
        visible: !menu.choosing
        // Keep the menu inside the scene
        x: Physics.keepInside(menu._at.x, width, menu.scene.width, Theme.spacingS)
        y: Physics.keepInside(menu._at.y, height, menu.scene.height, Theme.spacingS)
        width: 168
        height: menu.entries.length * 32 + 10   // known before layout, for placement
        radius: 14
        color: menu.paper.fill(0.95)
        border.width: 1
        border.color: menu.paper.fg(0.08)
        transformOrigin: Item.TopLeft
        scale: menu.open ? 1 : 0.92
        opacity: menu.open ? 1 : 0
        Behavior on scale {
            enabled: menu.scene.motion
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
        Keys.onPressed: event => event.accepted = menu.press(event.key)

        Column {
            id: col
            x: 5
            y: 5
            width: parent.width - 10

            Repeater {
                model: menu.entries

                Rectangle {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool danger: entry.modelData.danger ?? false
                    width: col.width
                    height: 32
                    radius: 10
                    color: entry.danger && menu.confirmForget ? Theme.withAlpha(Theme.error, 0.16) : menu.current === entry.index ? menu.paper.fg(0.08) : "transparent"

                    // A hairline before the entries that start a section (MenuEntries.ruled)
                    Rectangle {
                        visible: entry.modelData.rule
                        x: 8
                        width: parent.width - 16
                        height: 1
                        color: menu.paper.fg(0.07)
                    }
                    DankIcon {
                        id: icon
                        x: 9
                        anchors.verticalCenter: parent.verticalCenter
                        name: entry.modelData.icon
                        size: 16
                        color: entry.modelData.checked ? Theme.primary : entry.danger ? Theme.error : menu.paper.fg(0.75)
                    }
                    StyledText {
                        anchors.left: icon.right
                        anchors.leftMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.label
                        color: entry.modelData.checked ? Theme.primary : entry.danger ? Theme.error : menu.paper.ink
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: entry.modelData.checked ? Font.DemiBold : Font.Normal
                    }
                    DankIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.modelData.checked ?? false
                        name: "check"
                        size: 14
                        color: Theme.primary
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // The pointer and the keys share one highlight, so they never show two rows
                        onEntered: menu.current = entry.index
                        onExited: if (menu.current === entry.index)
                            menu.current = -1
                        onClicked: menu.choose(entry.modelData.id)
                    }
                }
            }
        }
    }

    // The group chooser, built when "Create a group…" is chosen and gone with it
    Loader {
        active: menu.choosing
        sourceComponent: GroupChooser {
            scene: menu.scene
            paper: menu.paper
            address: menu.body?.address ?? ""
            origin: Qt.point(panel.x, panel.y)
            onConfirmed: list => {
                menu.close();
                menu.scene.together.groupFrom(list);
            }
            onRefused: (why, who) => menu.scene.together.refuse(why, who)
        }
    }
}
