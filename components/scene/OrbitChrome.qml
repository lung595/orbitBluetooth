import QtQuick
import "../pairing"

// What floats above the world: the contextual hint, the keys' legend, the
// first-use tips (the arrow over a device, the bubbles of a first launch),
// the offer to connect a new device, the scan chip, the note on what did not
// work and the notice when Bluetooth is off. Each one only exists on screen
// while it has something to say.
Item {
    id: chrome
    required property var scene
    required property int bodyCount

    anchors.fill: parent

    // What the first-use tips read of the scene (Coach.calm): only while
    // someone looks (on glass, while the widget is in use)
    readonly property var coachFacts: ({
            "awake": scene.awake && (!scene.glass || scene.interacting),
            "btOn": scene.btOn,
            "dragging": !!scene.dragBody,
            "cardOpen": scene.cardOpen,
            "menuOpen": scene.menuOpen,
            "helpOpen": scene.helpOpen
        })

    OrbitHint {
        id: hint
        scene: chrome.scene
        bodyCount: chrome.bodyCount
    }
    GestureHint {
        scene: chrome.scene
        facts: chrome.coachFacts
    }
    FirstBubbles {
        scene: chrome.scene
        facts: chrome.coachFacts
    }
    KeyLegend {
        scene: chrome.scene
        quiet: hint.live !== ""
    }
    OfferCard {
        scene: chrome.scene
    }
    // On glass it is centered, carries its own smoky pill so it reads on any
    // wallpaper, and only shows while the widget is in use
    ScanChip {
        scene: chrome.scene
    }
    // With a link to the guide
    OrbitNote {
        scene: chrome.scene
    }
    AdapterNotice {
        scene: chrome.scene
    }
}
