import QtQuick
import QtTest
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/State.js" as State
import "mock/Devices.js" as Devices

// Test of the small parts a body loads in an inline Loader: the volume keys'
// dot (TargetMark) and a copy's own level arc (MemberLevel, on a Bluetooth
// copy and on a wired one) reach the body they belong to. Named "body", the
// property bound to itself and read undefined (a TypeError in the shell, the
// default colours, no arc). Made-up devices on the real scene, the pointer
// moved with QtTest. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    readonly property string headset: "02:00:00:00:10:06"
    readonly property string one: "02:00:00:00:20:01"
    readonly property string dac: "alsa_output.usb-Fictional_Audio-DAC-00.analog-stereo"

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 2)
        audioRoute: route
    }
    TestCase {
        id: mouse
        name: "bodyMarks"
        when: false
    }
    Tally {
        id: tally
    }

    function named(item, name) {
        for (const child of item.children) {
            if (child.objectName === name)
                return child;
            const found = named(child, name);
            if (found)
                return found;
        }
        return null;
    }
    // A hover at the middle of a body's disc
    function hover(b) {
        mouse.mouseMove(b.pointer, b.pointer.width / 2, b.pointer.height / 2);
    }

    readonly property var steps: [
        {
            "then": 300,
            "run": () => {
                SettingsData.reduceMotion = true;
                route.marked = h.headset;
            }
        },
        {
            "then": 200,
            "until": () => scene.centre.grouping === 1 && !scene.centre.travelling && scene.world.wiredMembers.count === 1,
            "run": () => {
                const b = scene.world.bodyList().find(x => x.address === h.headset);
                const mark = h.named(b, "targetMark");
                tally.check("the marked device shows the keys' dot", !!mark, true);
                tally.check("the dot belongs to its body, in its colours", [mark?.owner === b, String(mark?.children[0].color) === String(b.night.primary)], [true, true]);
                route.marked = "";
                route.sharing = [h.headset, h.one, h.dac];
            }
        },
        {
            "then": 300,
            "run": () => {
                const copy = scene.centre.bodyOf(h.one);
                h.hover(copy);
                tally.check("the pointer is on the Bluetooth copy", copy.hovered, true);
                const arc = h.named(copy, "memberLevel");
                tally.check("its own level arc belongs to it", [!!arc, arc?.owner === copy, arc?.radius === copy.diameter / 2 + 12], [true, true, true]);
            }
        },
        {
            "then": 300,
            "run": () => {
                const w = scene.world.wiredMembers.list()[0];
                h.hover(w);
                tally.check("the pointer is on the wired copy", w.hovered, true);
                const arc = h.named(w, "memberLevel");
                tally.check("its own level arc belongs to it", [!!arc, arc?.owner === w], [true, true]);
            }
        }
    ]

    property int step: 0
    property int waited: 0
    // A step that throws must fail the test, not leave it waiting for ever
    Timer {
        interval: 60000
        running: true
        onTriggered: {
            print("FAIL timed out at step " + h.step);
            Qt.exit(1);
        }
    }
    Timer {
        id: clock
        onTriggered: h.next()
    }
    function next() {
        const prev = step > 0 ? steps[step - 1] : null;
        if (prev && prev.until && !prev.until() && waited < 20000) {
            waited += 50;
            clock.interval = 50;
            clock.start();
            return;
        }
        waited = 0;
        if (step >= steps.length) {
            tally.finish();
            return;
        }
        const s = steps[step++];
        s.run();
        clock.interval = s.then;
        clock.start();
    }
    Component.onCompleted: {
        PluginService.globalVars = State.globals("orbit", Date.now());
        Qt.callLater(next);
    }
}
