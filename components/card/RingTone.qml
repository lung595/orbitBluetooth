import QtQuick
import qs.Common
import "../common"
import "../volume/Route.js" as Route

// The card's "make it ring", to find a headset by ear: plays sounds/ring.wav
// on the headset's own output only, at the sounds' volume. PipeWire is told
// never to fall back to another output, so a headset that goes away mid-beep
// never rings in the speakers. Refused, with a reason the card's button shows,
// while the level the beep goes through is muted or too low to hear. One short
// process per click, nothing at rest.
Item {
    id: ring

    // AudioRoute, the connected device's address ("" otherwise), 0..1
    property var route: null
    property string address: ""
    property real volume: 0.6

    readonly property var _dev: route && address !== "" ? route.known(address) : null
    // The headset's output: no output, no button
    readonly property var sink: _dev?.sink ?? null
    // This PC's level for it, the inner half circle of the card's scope
    readonly property var _level: _dev ? Route.shownLevels(route.deviceNode(_dev), route.pcNode(_dev)).pc : null
    readonly property var _nodes: [sink, _level].filter(n => !!n?.audio)
    // pw-play comes with pipewire-utils, which not every system installs.
    // shortcut: known missing until the shell restarts, probe again on a click
    // if someone installs it mid-session and reports it
    property bool _missing: false
    readonly property string reason: !sink ? "" : _missing ? "Needs pipewire-utils" : _nodes.some(n => n.audio.muted) ? "Unmute to ring" : _nodes.some(n => n.audio.volume < 0.1) ? "Turn the volume up to ring" : ""
    readonly property bool ringing: player.busy

    readonly property string _file: Paths.strip(Qt.resolvedUrl("../../sounds/ring.wav"))

    function play() {
        if (!sink || reason !== "" || player.busy)
            return false;
        player.launch(["pw-play", "--target=" + sink.name, "-P", "{ node.dont-fallback = true }", "--volume", String(volume), _file]);
        return true;
    }

    ToolProcess {
        id: player
        onFinished: code => ring._missing = code === -1
    }
}
