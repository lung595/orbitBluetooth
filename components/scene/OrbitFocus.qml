import QtQuick

// The detail card's focus and the rename of a device from it, and the
// Escape key that steps back one level. The state (focusBody, renaming)
// stays on the scene, where the bodies and the cards read it.
Item {
    id: focusCtl
    required property var scene
    // The right-click menu, closed first by Escape
    required property var menu

    // `card` asks for the detail card even for a member of a listening group
    function on(b, card) {
        if (!b || b.leaving)
            return;
        // The listening group stepped back to give the centre to the host: a
        // click on it takes the centre back
        if (scene.centre.recalled && scene.centre.holds(b)) {
            scene.centre.release();
            return;
        }
        // A member of the listening group is tuned on the volume radar, which has
        // its own way to this card (Details)
        if (card !== true && scene.centre.holds(b)) {
            scene.radar.show(b.address);
            return;
        }
        scene.focusBody = b;
        scene.wake();
        scene.forceActiveFocus();
    }

    function clear() {
        scene.renaming = false;
        if (!scene.focusBody)
            return;
        scene.focusBody = null;
        scene.wake();
    }

    // A click on the empty sky steps back one level: the detail card or the
    // hidden list that is open, then Fedora's view while a group has the centre
    function stepBack() {
        if (scene.radar.open) {
            scene.radar.close();
            return;
        }
        if (scene.focusBody || scene.hiddenOpen) {
            clear();
            scene.closeHidden();
            return;
        }
        scene.centre.recall();
    }

    // The new name is the BlueZ alias: shown everywhere on the system, kept
    // by BlueZ itself (Orbit stores nothing). An empty name gives the device
    // its own name back.
    function rename(b, text) {
        scene.renaming = false;
        if (!b || !b.device)
            return;
        const next = text.trim();
        if (next === b.name)
            return;
        b.device.name = next;
    }

    // Escape steps back one level (a drag, rename, menu, radar, hidden list,
    // detail card, the keys' legend) before it may close the host. A Shortcut
    // runs before the host's own key handler (the bar popout and Control
    // Center keep keyboard focus for themselves), and it is only enabled while
    // there is something to step back from.
    Shortcut {
        sequence: "Escape"
        enabled: focusCtl.scene.active && (focusCtl.scene.menuOpen || focusCtl.scene.cardOpen || !!focusCtl.scene.dragBody || focusCtl.scene.helpOpen)
        onActivated: focusCtl.escapeKey()
    }

    function escapeKey() {
        const s = scene;
        // A drag let go of: the device springs back to its place, nothing happens
        if (s.dragBody)
            s.cancelDrag();
        else if (s.renaming)
            s.renaming = false;
        else if (s.menuOpen)
            menu.close();
        else if (s.radar.open)
            s.radar.close();
        else if (s.hiddenOpen)
            s.closeHidden();
        else if (s.focusBody)
            clear();
        else
            s.helpOpen = false;
    }

    // The orbit's own keys, whenever it is open: S scans, B switches
    // Bluetooth, H opens the hidden list, ? the legend of keys and gestures.
    // Not while a name is typed, while the menu has the keyboard (its own
    // keys, OrbitMenu), in the narrow list, which is no orbit, or while a
    // device is carried: B would take the bodies away from under the drag.
    readonly property bool keysOn: scene.active && !scene.renaming && !scene.menuOpen && !scene.listMode && !scene.dragBody

    function key(k) {
        const s = scene;
        if (!keysOn)
            return false;
        if (k === "S")
            s.discovering ? s.stopScan() : s.startScan();
        else if (k === "B") {
            // As the core and the ring: one switch at a time, never under a card
            if (!s.onOff.busy && !s.cardOpen)
                s.onOff.turn(!s.btOn);
        }
        else if (k === "H")
            s.hiddenOpen ? s.closeHidden() : s.openHidden();
        else if (k === "?")
            s.helpOpen = !s.helpOpen;
        return true;
    }

    Shortcut {
        sequence: "S"
        enabled: focusCtl.keysOn
        onActivated: focusCtl.key("S")
    }
    Shortcut {
        sequence: "B"
        enabled: focusCtl.keysOn
        onActivated: focusCtl.key("B")
    }
    Shortcut {
        sequence: "H"
        enabled: focusCtl.keysOn
        onActivated: focusCtl.key("H")
    }
    // "?" is Shift and another key on most layouts, and platforms report it
    // with or without the Shift, or as the US key (Shift+/)
    Shortcut {
        sequences: ["?", "Shift+?", "Shift+/"]
        enabled: focusCtl.keysOn
        onActivated: focusCtl.key("?")
    }
}
