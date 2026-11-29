import QtQuick
import qs.Common
import qs.Services
import "components/scene"
import "mock"
import "mock/Devices.js" as Devices
import "mock/State.js" as State

// Test of the devices' names in the real scene (BodyLabel, the label spread of
// OrbitPhysics): in a small view crowded with devices no name covers another
// or the host's, the spread's side and shift are what the name shows, and the
// line under the name says what the settings ask by default. Run with tests/qml/run.sh.
Item {
    id: h
    width: 360
    height: 240

    FakeRoute {
        id: route
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        previewDevices: Devices.list(false, 0)
        audioRoute: route
    }

    Tally {
        id: tally
    }

    function bodies() {
        const out = [];
        for (let i = 0; i < scene.world.bodies.count; i++)
            out.push(scene.world.bodies.itemAt(i));
        return out.filter(b => !!b);
    }
    function rectOf(item) {
        const p = item.mapToItem(scene.world, 0, 0);
        return Qt.rect(p.x, p.y, item.width, item.height);
    }
    function overlaps(a, b) {
        return Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x) > 4 && Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y) > 4;
    }

    Component.onCompleted: {
        SettingsData.reduceMotion = true;
        PluginService.globalVars = State.globals("orbit", Date.now());
    }

    Timer {
        interval: 3000
        running: true
        onTriggered: {
            const shown = h.bodies().filter(b => b.caption.shown);
            const rects = shown.map(b => h.rectOf(b.caption));
            let clash = 0;
            for (let i = 0; i < rects.length; i++)
                for (let j = i + 1; j < rects.length; j++)
                    if (h.overlaps(rects[i], rects[j]))
                        clash++;
            tally.check("several names are shown", shown.length > 3, true);
            tally.check("no name covers another", clash, 0);
            tally.check("no name covers the host's", rects.filter(r => h.overlaps(r, h.rectOf(scene.world.hostLabel))).length, 0);
            tally.check("no name leaves the view", rects.every(r => r.x >= 0 && r.y >= 0 && r.x + r.width <= h.width + 0.5 && r.y + r.height <= h.height + 0.5), true);
            print("     (" + shown.length + " names, " + shown.filter(b => b.labelFlip || b.labelDx || b.labelDy).length + " moved)");

            // Under the headset's name, by default: its battery and its noise mode, no codec
            const headset = h.bodies().find(x => x.address === "02:00:00:00:10:06");
            const info = headset.caption.children.find(c => c.visible && String(c.text).indexOf("%") > 0);
            tally.check("the line under the name says the battery and the noise mode, not the codec", info?.text, headset.battery + "% · Silence");

            // The spread's shift and side are what the name shows
            const b = shown[0];
            const before = h.rectOf(b.caption);
            b.labelDx += 13;
            b.labelDy += 7;
            const after = h.rectOf(b.caption);
            tally.check("labelDx and labelDy move the name", [Math.round(after.x - before.x), Math.round(after.y - before.y)], [13, 7]);
            const side = b.caption.above;
            b.labelFlip = !b.labelFlip;
            tally.check("labelFlip sends it to the other side of its device", [b.caption.above, h.rectOf(b.caption).y < b.py], [!side, !side]);
            tally.finish();
        }
    }
    Timer {
        interval: 20000
        running: true
        onTriggered: {
            print("FAIL timed out");
            Qt.exit(1);
        }
    }
}
