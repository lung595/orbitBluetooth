import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import "components/card"
import "components/volume"

// Test of the card's codec switch (CodecSwitcher in the daemon, CodecSwitch on
// the card): the cards are listed only when the switch shows, only codecs the
// headset offers are switched to with the exact command, the players that were
// playing resume once the output PipeWire re-creates is back (the others stay
// paused), a card closed meanwhile does not stop that, and a failure or an
// output that never comes back leaves a note and plays nothing. Nothing reaches
// pactl: the processes are the stand-ins listed in ProcessLog, the players and
// PipeWire's nodes are made up. One step every 100 ms. Run with tests/qml/run.sh.
Item {
    id: h

    readonly property string addr: "AA:BB:CC:DD:EE:01"

    // A fake AudioRoute: the device and its output
    QtObject {
        id: route
        property var devices: ({})
        function known(address) {
            return devices[address] || null;
        }
    }
    CodecSwitcher {
        id: sw
        route: route
    }

    Component {
        id: cardType
        CodecSwitch {
            width: 300
            switcher: sw
            address: h.addr
            shown: true
        }
    }
    Component {
        id: playerType
        Player {}
    }

    Tally {
        id: tally
    }

    // The output as PipeWire lists it; a re-created one is a new object
    function output(codec) {
        return {
            "name": "bluez_output.AA_BB_CC_DD_EE_01.1",
            "isSink": true,
            "isStream": false,
            "properties": {
                "api.bluez5.profile": "a2dp-sink",
                "api.bluez5.codec": codec
            }
        };
    }
    function plug(node) {
        Pipewire.extraSinks = node ? [node] : [];
        route.devices = node ? {
            [h.addr]: {
                "sink": node
            }
        } : ({});
    }
    // What pactl would answer, active on `active`
    function cards(active) {
        const prof = d => ({
                "description": d,
                "sinks": 1,
                "sources": 0,
                "priority": 1,
                "available": true
            });
        return JSON.stringify([
            {
                "index": 71,
                "name": "bluez_card.AA_BB_CC_DD_EE_01",
                "profiles": {
                    "off": prof("Off"),
                    "a2dp-sink": prof("High Fidelity Playback (A2DP Sink)"),
                    "a2dp-sink-sbc": prof("High Fidelity Playback (A2DP Sink, codec SBC)"),
                    "a2dp-sink-aac": prof("High Fidelity Playback (A2DP Sink, codec AAC)"),
                    "headset-head-unit": prof("Headset Head Unit (HSP/HFP)")
                },
                "active_profile": active
            }
        ]);
    }
    function proc(word) {
        return ProcessLog.live.find(p => p.command.indexOf(word) >= 0) ?? null;
    }
    function running() {
        return ProcessLog.live.filter(p => p.busy).map(p => p.command.join(" "));
    }
    function answer(p, code, text) {
        if (text !== undefined)
            p.stdout.text = text;
        p.started();
        p.exited(code);
    }
    function labels() {
        const o = sw.offerFor(h.addr);
        return o ? o.options.map(x => x.label + (x.active ? "*" : "")) : null;
    }

    property var card: null
    property var playing: null
    property var paused: null
    property var steps: [() => {
            h.playing = playerType.createObject(h, {
                "identity": "Spotify"
            });
            h.paused = playerType.createObject(h, {
                "identity": "mpv",
                "playbackState": MprisPlaybackState.Paused
            });
            Mpris.players.values = [h.playing, h.paused];
            h.plug(h.output("aac"));
            tally.check("nothing runs at rest", running(), []);
            tally.check("nothing to offer before a listing", sw.offerFor(h.addr), null);
            h.card = cardType.createObject(h);
        }, () => {
            tally.check("a shown switch lists the cards once", running(), ["pactl --format=json list cards"]);
            answer(proc("cards"), 0, h.cards("a2dp-sink-aac"));
            tally.check("the codecs it offers, the one in use lit", labels(), ["Auto", "SBC", "AAC*"]);
            tally.check("the card offers them", h.card.offered, true);
            tally.check("a call profile is never switched to", sw.switchTo(h.addr, "headset-head-unit"), false);
            tally.check("nor the codec in use", sw.switchTo(h.addr, "a2dp-sink-aac"), false);
            tally.check("nor another device", sw.switchTo("AA:BB:CC:DD:EE:09", "a2dp-sink-sbc"), false);
            tally.check("nothing ran for them", running(), []);
            tally.check("a codec it offers", sw.switchTo(h.addr, "a2dp-sink-sbc"), true);
            tally.check("the exact command", proc("set-card-profile").command, ["pactl", "set-card-profile", "bluez_card.AA_BB_CC_DD_EE_01", "a2dp-sink-sbc"]);
            tally.check("what was playing is noted", sw.held, [h.playing]);
            tally.check("one switch at a time", sw.switchTo(h.addr, "a2dp-sink"), false);
            tally.check("the card says it is switching", h.card.busy, true);
            // The card goes away mid-switch: the daemon's switcher goes on
            h.card.destroy();
        }, () => {
            // PipeWire removes the output, WirePlumber pauses the player
            h.playing.playbackState = MprisPlaybackState.Paused;
            h.plug(null);
            answer(proc("set-card-profile"), 0);
            tally.check("still waiting for the output", [sw.busy, h.playing.plays], [true, 0]);
            tally.check("a device without an output is not switched", sw.switchTo("AA:BB:CC:DD:EE:01", "a2dp-sink"), false);
        }, () => {
            h.plug(h.output("sbc"));
        }, () => {}, () => {}, () => {}, () => {}, () => {}, () => {}, () => {
            tally.check("once the output is back, what was playing plays again", h.playing.plays, 1);
            tally.check("what was paused stays paused", h.paused.plays, 0);
            tally.check("done, no note", [sw.busy, sw.held, sw.note.text], [false, [], ""]);
            tally.check("the cards are listed again", running(), ["pactl --format=json list cards"]);
            answer(proc("cards"), 0, h.cards("a2dp-sink-sbc"));
            tally.check("the new codec is lit", labels(), ["Auto", "SBC*", "AAC"]);
            // pactl refuses
            sw.switchTo(h.addr, "a2dp-sink");
            answer(proc("set-card-profile"), 1);
            tally.check("a refusal says so and plays nothing", [sw.busy, sw.note, sw.held, h.playing.plays], [false, {
                        "address": h.addr,
                        "text": "The codec could not be changed"
                    }, [], 1]);
            answer(proc("cards"), 0, h.cards("a2dp-sink-sbc"));
            // The output never comes back: a shorter deadline for the test
            sw.resources.find(o => o.interval === 5000).interval = 300;
            tally.check("a new switch clears the note", [sw.switchTo(h.addr, "a2dp-sink"), sw.note.text], [true, ""]);
            h.playing.playbackState = MprisPlaybackState.Paused;
            h.plug(null);
            answer(proc("set-card-profile"), 0);
        }, () => {}, () => {}, () => {}, () => {
            tally.check("too long: a note, nothing resumed", [sw.busy, sw.note.text, h.playing.plays], [false, "The headset took too long to come back. Press play to resume", 1]);
            h.card = cardType.createObject(h);
            tally.check("the card shows the note", h.card.note, "The headset took too long to come back. Press play to resume");
            answer(proc("cards"), 0, h.cards("a2dp-sink"));
        }]
    property int i: 0
    // A step that throws is a failure, not a test that never ends
    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            try {
                h.steps[h.i++]();
            } catch (e) {
                tally.failures++;
                print("FAIL step " + h.i + " threw: " + e);
            }
            if (h.i >= h.steps.length)
                tally.finish();
        }
    }
}
