import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "../common"
import "../wear/Wear.js" as Wear
import "CodecProfiles.js" as CodecProfiles
import "Route.js" as Route

// The card's codec switch (A2DP only). Lists the codecs a headset offers with
// `pactl --format=json list cards` when a card asks, and switches with `pactl
// set-card-profile`. PipeWire then removes the headset's output and makes it
// again under the same name, and WirePlumber pauses the players in that gap:
// the ones that were playing are resumed once the output is back. One
// instance, in the daemon, so a card or Control Center detail closed in the
// middle of a switch does not lose the resume. Nothing runs at rest.
Item {
    id: root

    // AudioRoute: the headset's output, for the codec Auto picked
    property var route: null

    // The last listing of the cards; every address is read from it
    property string _listing: ""
    // A switch in progress (its address), until the output is back
    property string switching: ""
    readonly property bool busy: switching !== ""
    // Why the last switch did not go through, for the card of that address
    property var note: ({
            "address": "",
            "text": ""
        })
    // The players that were playing when the switch began
    property var held: []

    // What the switch shows for `address` (CodecProfiles.parse), or null. A
    // binding that calls it follows the listing and the codec of the output.
    function offerFor(address) {
        const sink = route ? route.known(address)?.sink : null;
        return _listing ? CodecProfiles.parse(_listing, address, sink?.properties?.["api.bluez5.codec"] ?? "") : null;
    }

    // A card shows the switch: read the cards once. One listing covers them all
    function list() {
        if (!reader.busy)
            reader.launch(["pactl", "--format=json", "list", "cards"]);
    }

    function switchTo(address, profile) {
        const offer = offerFor(address);
        if (busy || !route?.known(address)?.sink || !offer || offer.active === profile || !offer.options.some(o => o.profile === profile) || !CodecProfiles.valid(profile))
            return false;
        held = Mpris.players.values.filter(p => p.isPlaying && p.canPlay);
        note = {
            "address": "",
            "text": ""
        };
        _before = Route.deviceSink(Pipewire.nodes.values, address);
        switching = address;
        setter.launch(["pactl", "set-card-profile", offer.card, profile]);
        deadline.restart();
        return true;
    }

    // The output of the headset being switched; a new node once it is back
    readonly property var _sink: switching ? Route.deviceSink(Pipewire.nodes.values, switching) : null
    property var _before: null
    on_SinkChanged: {
        if (_sink && _sink !== _before && deadline.running) {
            deadline.stop();
            settle.restart();
        }
    }

    function _finish(text) {
        const address = switching;
        switching = "";
        _before = null;
        if (text) {
            held = [];
            note = {
                "address": address,
                "text": text
            };
        }
        list();
    }

    ToolProcess {
        id: reader
        stdout: StdioCollector {
            id: listing
        }
        onFinished: code => root._listing = code === 0 ? listing.text : ""
    }

    ToolProcess {
        id: setter
        onFinished: code => {
            if (code !== 0 && root.busy) {
                deadline.stop();
                root._finish("The codec could not be changed");
            }
        }
    }

    // The output did not come back: nothing is resumed, it would play elsewhere
    Timer {
        id: deadline
        interval: 5000
        onTriggered: root._finish("The headset took too long to come back. Press play to resume")
    }

    // shortcut: a fixed wait for the streams to re-link before playing again,
    // and a player paused by hand during the gap is resumed too; follow the
    // players (WearHeadset does) if that is ever reported
    Timer {
        id: settle
        interval: 500
        onTriggered: {
            const back = Wear.resumable(root.held, Mpris.players.values, MprisPlaybackState.Paused);
            root.held = [];
            root._finish("");
            back.forEach(p => p.play());
        }
    }
}
