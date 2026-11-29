import QtQuick
import "../scene"

// A small live orbit on top of the Orbit and Look pages, so a change shows at
// once. It draws three made-up paired devices only (never this computer's
// real ones, so no offer and no tip writes), takes no input, and its scene
// stops whenever the page is hidden.
Item {
    id: preview

    width: parent ? parent.width : 0
    height: 200
    // A picture: the scene's buttons are not for a screen reader here
    Accessible.ignored: true

    readonly property alias scene: scene

    function device(address, name, icon, connected, battery) {
        return {
            "address": address,
            "name": name,
            "connected": connected,
            "paired": true,
            "bonded": true,
            "blocked": false,
            "batteryAvailable": battery > 0,
            "battery": battery,
            "icon": icon
        };
    }

    OrbitScene {
        id: scene
        anchors.fill: parent
        enabled: false
        // Effective visibility: false while the page, or the settings, are hidden
        active: preview.visible
        autoScan: false
        previewOnly: true
        // As on the desktop at rest: the coach tips wait for a pointer that never comes
        glass: true
        freezeWhenIdle: true
        previewDevices: [preview.device("02:00:00:00:00:01", "Headphones", "audio-headphones", true, 0.54), preview.device("02:00:00:00:00:02", "Game controller", "input-gaming", true, 0.18), preview.device("02:00:00:00:00:03", "Mouse", "input-mouse", false, 0)]
    }
}
