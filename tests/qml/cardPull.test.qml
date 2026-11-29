import QtQuick
import QtTest
import qs.Common
import qs.Services
import "components/scene"
import "mock"

// Test of pulling the detail card down to close it (CardSlide, PullHandler),
// on the real scene with real mouse events (QtTest), off screen: 100 px down
// from the top strip closes it; 30 px springs back and keeps it open; the
// name pulls too, shows a pencil when pointed at, and a click on it still
// renames; the card's buttons still
// click; the hidden-devices card cannot be pulled. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 440

    readonly property string headset: "02:00:00:00:10:06"

    FakeRoute {
        id: route
    }
    Component {
        id: dev
        Device {}
    }
    OrbitScene {
        id: scene
        anchors.fill: parent
        active: true
        autoScan: false
        audioRoute: route
    }

    TestCase {
        id: mouse
        name: "cardPull"
        when: false
    }
    Tally {
        id: tally
    }

    function find(item, test) {
        if (test(item))
            return item;
        for (const c of item.children) {
            const f = find(c, test);
            if (f)
                return f;
        }
        return null;
    }
    readonly property var slide: find(scene.world, i => i.pullable === true)
    function body() {
        return scene.world.bodyList().find(b => b.address === h.headset) ?? null;
    }
    function open() {
        scene.focusOn(body());
        mouse.wait(700);
    }
    // A slow pull from (x, y) of the card, `dy` px down in steps of 10 px.
    // 40 ms a step (250 px/s): at 16 ms a busy run measured over 800 px/s,
    // the flick that closes the card
    function drag(x, y, dy) {
        mouse.mousePress(h.slide, x, y);
        for (let d = 10; d <= dy; d += 10)
            mouse.mouseMove(h.slide, x, y + d, 40);
        mouse.mouseRelease(h.slide, x, y + dy, Qt.LeftButton, Qt.NoModifier, 40);
    }

    function run() {
        const d = dev.createObject(h, {
            "address": h.headset,
            "name": "WH-1000XM6",
            "deviceName": "WH-1000XM6",
            "icon": "audio-headset",
            "paired": true,
            "bonded": true,
            "connected": true
        });
        scene.previewDevices = [d];
        scene.refresh();
        mouse.wait(300);
        tally.check("the detail card's slide is the one that pulls", [!!h.slide, h.slide === scene.world.cardSlide], [true, true]);

        // Between the left buttons and the glyph, under the buttons
        const sx = 125, sy = 50;
        h.open();
        const rest = h.slide.y;
        const glyphRest = h.body().py;
        drag(sx, sy, 30);
        tally.check("30 px: let go, it stays open", scene.detailOpen, true);
        mouse.wait(600);
        tally.check("30 px: sprung back to its place", [h.slide.pull, Math.round(h.slide.y)], [0, Math.round(rest)]);

        mouse.mousePress(h.slide, sx, sy);
        for (let y = 10; y <= 60; y += 10)
            mouse.mouseMove(h.slide, sx, sy + y, 16);
        tally.check("held: the card follows the pointer", h.slide.pull > 40 && h.slide.y > rest + 40, true);
        mouse.wait(400);
        tally.check("held: the glyph rides down with it", h.body().py > glyphRest + 35, true);
        mouse.mouseRelease(h.slide, sx, sy + 60, Qt.LeftButton, Qt.NoModifier, 16);
        mouse.wait(600);

        drag(sx, sy, 100);
        tally.check("100 px: closed", scene.detailOpen, false);
        mouse.wait(600);

        // The name: a pull closes, a click still renames
        h.open();
        const name = find(h.slide, i => i.hasOwnProperty("canRename"));
        const p = name.mapToItem(h.slide, name.width / 2, name.height / 2);
        const pencil = find(name, i => i.objectName === "renamePencil");
        tally.check("the pencil waits for the pointer", pencil.visible, false);
        mouse.mouseMove(h.slide, p.x, p.y);
        tally.check("pointed at, the name shows its pencil", pencil.visible, true);
        mouse.mouseClick(h.slide, p.x, p.y);
        tally.check("renaming: no pencil", pencil.visible, false);
        tally.check("a click on the name renames", scene.renaming, true);
        scene.renaming = false;
        drag(p.x, p.y, 100);
        tally.check("the name pulled 100 px: closed", scene.detailOpen, false);
        mouse.wait(600);

        // A button under a pull's start still clicks: the palette
        h.open();
        const card = scene.world.focusCard;
        const palette = find(h.slide, i => i.icon === "palette");
        const q = palette.mapToItem(h.slide, palette.width / 2, palette.height / 2);
        mouse.mouseClick(h.slide, q.x, q.y);
        tally.check("a button still clicks", [card.picking, scene.detailOpen], [true, true]);
        scene.clearFocus();
        mouse.wait(600);

        // The hidden card: no pull
        scene.openHidden();
        mouse.wait(700);
        const hidden = scene.world.children.find(c => c.pullable === false && c.shown);
        tally.check("the hidden card is open and cannot be pulled", [!!hidden, hidden ? hidden.pullable : true], [true, false]);
        if (hidden) {
            const y0 = hidden.y;
            hidden.pullBy(100);
            hidden.letGo(0);
            mouse.wait(100);
            tally.check("asked anyway, it stays", [hidden.pull, hidden.y === y0, hidden.shown], [0, true, true]);
        }
        tally.finish();
    }
    Timer {
        interval: 100
        running: true
        onTriggered: {
            try {
                h.run();
            } catch (e) {
                tally.failures++;
                print("FAIL threw: " + e);
                tally.finish();
            }
        }
    }
}
