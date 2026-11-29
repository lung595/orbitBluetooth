import QtQuick
import Quickshell.Io
import "components/card"

// Test of the card's star (CardActions: shown for a paired device, lit when it
// is a favourite, a click asks the scene to flip it) and of its "make it ring"
// button (CardActions, RingTone): hidden
// without the headset's output, dimmed with its reason while the level the
// beep goes through is muted or too low (a click then plays nothing), and the
// exact pw-play command otherwise: the headset's own output, no fallback, the
// sounds' volume. Nothing is played: the processes are the stand-ins listed in
// ProcessLog. One step every 100 ms. Run with tests/qml/run.sh.
Item {
    id: h

    // An output as PipeWire lists it, its level as PipeWire reports it
    component Node: QtObject {
        property string name
        property QtObject audio: QtObject {
            property bool muted: false
            property real volume: 0.5
        }
    }
    Node {
        id: sinkNode
        name: "bluez_output.AA_BB_CC_DD_EE_01.1"
    }
    Node {
        id: pcNode
        name: "orbit_pc_AA_BB_CC_DD_EE_01"
    }

    // A fake AudioRoute, with its two level rules
    QtObject {
        id: route
        property var devices: ({})
        function known(address) {
            return devices[address] || null;
        }
        function deviceNode(dev) {
            return dev && dev.absolute === 1 ? dev.sink : null;
        }
        function pcNode(dev) {
            return dev.pc ? dev.pc : dev.absolute === 1 ? null : dev.sink;
        }
    }

    // What CardActions reads of its card
    Item {
        id: card
        readonly property PaperColors paper: PaperColors {}
        property bool picking: false
        property bool confirmForget: false
        property var device: ({})
        property var body: ({
                "address": "AA:BB:CC:DD:EE:01",
                "connected": true,
                "paired": true,
                "phase": ""
            })
        property QtObject scene: QtObject {
            property var audioRoute: route
            property QtObject sounds: QtObject {
                property real volume: 0.4
            }
            function clearFocus() {
            }
            function hideBody(b) {
            }
            property var favs: ({})
            readonly property QtObject prefs: QtObject {
                function isFavourite(address) {
                    return !!card.scene.favs[address];
                }
            }
            property var starred: []
            function setFavourite(b, on) {
                starred = starred.concat([[b.address, on]]);
                favs = on ? {
                    [b.address]: true
                } : {};
            }
        }
        width: 360
        height: 400
        CardActions {
            id: actions
            card: card
        }
    }

    Tally {
        id: tally
    }

    function find(item, name) {
        if (item.objectName === name)
            return item;
        for (const c of item.children) {
            const f = find(c, name);
            if (f)
                return f;
        }
        return null;
    }
    readonly property var button: find(actions, "ringButton")
    readonly property var star: find(actions, "starButton")
    function click() {
        // The button's own MouseArea, so its reason gate is what is tested
        h.button.children.find(c => "pressAndHoldInterval" in c).clicked(null);
    }
    function plays() {
        return ProcessLog.live.filter(p => p.command[0] === "pw-play");
    }
    function plug(dev) {
        route.devices = dev ? {
            "AA:BB:CC:DD:EE:01": dev
        } : ({});
    }

    property var steps: [() => {
            tally.check("paired: the star, not lit", [h.star.visible, h.star.active], [true, false]);
            h.star.children.find(c => "pressAndHoldInterval" in c).clicked(null);
            tally.check("a click stars it, lit", [card.scene.starred, h.star.active], [[["AA:BB:CC:DD:EE:01", true]], true]);
            h.star.children.find(c => "pressAndHoldInterval" in c).clicked(null);
            tally.check("again: unstarred", [card.scene.starred.slice(-1), h.star.active], [[["AA:BB:CC:DD:EE:01", false]], false]);
            card.body = Object.assign({}, card.body, {
                "paired": false
            });
            tally.check("not paired: no star", h.star.visible, false);
            card.body = Object.assign({}, card.body, {
                "paired": true
            });
            tally.check("no output: no button", h.button.visible, false);
            tally.check("nothing runs", plays().length, 0);
            // The device follows this PC: its output holds the PC's level
            h.plug({
                "sink": sinkNode,
                "pc": null,
                "absolute": 0
            });
        }, () => {
            tally.check("its output: the button, usable", [h.button.visible, h.button.reason], [true, ""]);
            h.click();
            const p = plays();
            tally.check("one beep", p.length, 1);
            tally.check("the exact command: the headset only, no fallback, the sounds' volume", p[0].command.slice(0, 6), ["pw-play", "--target=bluez_output.AA_BB_CC_DD_EE_01.1", "-P", "{ node.dont-fallback = true }", "--volume", "0.4"]);
            tally.check("the ring sound", /\/sounds\/ring\.wav$/.test(p[0].command[6]), true);
            tally.check("no default output named", /DEFAULT/i.test(p[0].command.join(" ")), false);
            tally.check("lit while it rings", h.button.active, true);
            h.click();
            tally.check("one beep at a time", plays().length, 1);
            p[0].started();
            p[0].exited(0);
            tally.check("done", h.button.active, false);
        }, () => {
            sinkNode.audio.muted = true;
            tally.check("muted: dimmed, with the reason", h.button.reason, "Unmute to ring");
            const before = plays().map(p => p.busy);
            h.click();
            tally.check("a click plays nothing", plays().map(p => p.busy), before);
            sinkNode.audio.muted = false;
            sinkNode.audio.volume = 0.05;
            tally.check("too low: the reason", h.button.reason, "Turn the volume up to ring");
            sinkNode.audio.volume = 0.1;
            tally.check("10 % rings", h.button.reason, "");
        }, () => {
            // A device with its own volume and the PC filter: the PC's level is the filter's
            h.plug({
                "sink": sinkNode,
                "pc": pcNode,
                "absolute": 1
            });
            pcNode.audio.muted = true;
            tally.check("the PC's level muted: the reason", h.button.reason, "Unmute to ring");
            pcNode.audio.muted = false;
            sinkNode.audio.volume = 0.02;
            tally.check("the headset's own level too low: the reason", h.button.reason, "Turn the volume up to ring");
            sinkNode.audio.volume = 0.6;
            tally.check("both fine", h.button.reason, "");
            // pw-play not installed: Quickshell only sets running back to false
            h.click();
            const p = plays().filter(x => x.running);
            p[p.length - 1].running = false;
            tally.check("no pw-play: dimmed, says what to install", [h.button.active, h.button.reason], [false, "Needs pipewire-utils"]);
            card.body = {
                "address": "AA:BB:CC:DD:EE:01",
                "connected": false,
                "paired": true,
                "phase": ""
            };
            tally.check("disconnected: no button", h.button.visible, false);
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
