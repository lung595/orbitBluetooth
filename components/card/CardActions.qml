import QtQuick
import qs.Common

// The two rows of corner buttons on the detail card. Left: the card itself
// (back, look) and the star; right: the device (connect, ring, hide, forget).
// Two sides keep the header balanced around the glyph.
Item {
    id: actions
    required property var card
    readonly property PaperColors paper: card.paper

    anchors.fill: parent
    // Over the card's content: a button's reason opens over the name
    z: 1

    RingTone {
        id: ringTone
        route: actions.card.scene.audioRoute
        address: actions.card.body && actions.card.body.connected ? actions.card.body.address : ""
        volume: actions.card.scene.sounds.volume
    }

    Row {
        x: Theme.spacingM
        y: Theme.spacingM
        spacing: Theme.spacingXS

        CardButton {
            paper: actions.paper
            icon: "arrow_back"
            label: "Back"
            onClicked: actions.card.scene.clearFocus()
        }
        CardButton {
            paper: actions.paper
            icon: "palette"
            label: "Colour"
            toggle: true
            active: actions.card.picking
            onClicked: actions.card.picking = !actions.card.picking
        }
        // Favourite: Orbit connects it when Bluetooth turns on
        CardButton {
            objectName: "starButton" // found by the tests
            readonly property bool on: actions.card.scene.prefs.isFavourite(actions.card.body?.address ?? "")
            paper: actions.paper
            visible: !!actions.card.device && (actions.card.body?.paired ?? false)
            icon: "star"
            label: "Favourite"
            toggle: true
            active: on
            onClicked: actions.card.scene.setFavourite(actions.card.body, !on)
        }
    }

    Row {
        x: parent.width - width - Theme.spacingM
        y: Theme.spacingM
        spacing: Theme.spacingXS

        CardButton {
            paper: actions.paper
            visible: !!actions.card.device
            icon: actions.card.body?.phase === "connecting" ? "close" : actions.card.body?.connected ? "link_off" : "link"
            label: actions.card.body?.phase === "connecting" ? "Cancel" : actions.card.body?.connected ? "Disconnect" : "Connect"
            onClicked: {
                if (actions.card.body.phase === "connecting")
                    actions.card.scene.cancelConnect(actions.card.body);
                else if (actions.card.body.connected)
                    actions.card.scene.startDisconnect(actions.card.body);
                else
                    actions.card.scene.startConnect(actions.card.body);
            }
        }
        // Make it ring, to find it by ear
        CardButton {
            objectName: "ringButton" // found by the tests
            paper: actions.paper
            visible: !!ringTone.sink
            icon: "notifications_active"
            label: "Ring"
            active: ringTone.ringing
            reason: ringTone.reason
            onClicked: ringTone.play()
        }
        // Into the black hole: gone from the orbit, still connected
        CardButton {
            paper: actions.paper
            icon: "visibility_off"
            label: "Hide"
            onClicked: actions.card.scene.hideBody(actions.card.body)
        }
        CardButton {
            paper: actions.paper
            visible: actions.card.body?.paired ?? false
            icon: actions.card.confirmForget ? "delete_forever" : "delete"
            label: actions.card.confirmForget ? "Forget, press again to confirm" : "Forget"
            danger: true
            active: actions.card.confirmForget
            onClicked: {
                if (!actions.card.confirmForget) {
                    actions.card.confirmForget = true;
                    return;
                }
                actions.card.scene.forget(actions.card.body);
            }
        }
    }
}
