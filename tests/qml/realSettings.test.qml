import QtQuick
import qs.Common
import "."

// Test of the real settings page (NAK-261): the pages load with no QML
// error (run.sh fails on any warning), the page opens on Getting started
// while no Orbit widget is placed (the stand-in layout is empty), and the
// Orbit category's habit rows follow the search filter: they show while
// browsing, and a search that matches another setting hides them. A rare
// setting waits under the "Advanced" fold, a search finds it anyway, and
// "Reset this page" takes two clicks and writes only what differs. The other tests use
// stand-ins; this one loads OrbitBluetoothSettings.qml itself, so a page that
// refers to something that no longer exists cannot pass unseen. Run with
// tests/qml/run.sh.
Item {
    id: h
    width: 600
    height: 800

    OrbitBluetoothSettings {
        id: settings
    }

    Tally {
        id: tally
    }
    // The first item below `from` that `test` accepts, looking everywhere
    function find(from, test) {
        for (const item of from.children) {
            if (test(item))
                return item;
            const inside = find(item, test);
            if (inside)
                return inside;
        }
        return null;
    }
    function row(key) {
        return find(settings, i => i.settingKey === key);
    }
    function page(id) {
        return find(settings, i => i.category === id && i.advanced !== undefined);
    }
    function pill(key) {
        return find(settings, i => i.forKey === key);
    }
    readonly property var field: find(settings, i => i.focusField && i.view)
    // The "Learn my groups" row sits in the first child of the habit row
    readonly property var habits: find(settings, i => i.remembered !== undefined && i.owner)

    readonly property var steps: [
        {
            "then": 50,
            "run": () => {
                tally.check("the search field is there", h.field !== null, true);
                tally.check("so is the habit row, wired to its page", h.habits !== null, true);
                tally.check("no widget placed: it opens on Getting started", h.field.view.current, "start");
                tally.check("which shows its three places", h.find(settings, i => i.kind === "desktop" && i.steps !== undefined) !== null, true);
                h.field.view.open("orbit", "");
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("browsing shows the habit switch", h.habits.children[0].visible, true);
                h.field.view.query = "wired delay";
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("a search for another setting hides the habit switch", h.habits.children[0].visible, false);
                h.field.view.query = "learn my groups";
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("a search for it shows it", h.habits.children[0].visible, true);
                h.field.view.query = "";
                h.field.view.open("scanning", "");
            }
        },
        {
            "then": 50,
            "run": () => {
                // A scan lasts as long as the view is open (3.0): the pill moved to the switch
                tally.check("the Scanning page shows the battery pill of automatic scans", h.pill("autoScan").visible, true);
                tally.check("and no scan duration row any more", h.find(settings, i => i.settingKey === "scanSeconds"), null);
                h.field.view.query = "wired delay";
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("a search for another setting hides the pill", h.pill("autoScan").visible, false);
                h.field.view.query = "";
                h.field.view.current = "headphones";
            }
        },
        {
            "then": 50,
            "run": () => {
                // P7: the rare settings wait under "Advanced"
                tally.check("browsing, the engine choice waits under the fold", [h.row("ancEngine").visible, h.find(h.page("headphones"), i => i.Accessible.name === "Advanced").visible], [false, true]);
                h.page("headphones").advancedOpen = true;
                tally.check("opening the fold shows it", h.row("ancEngine").visible, true);
                h.page("headphones").advancedOpen = false;
                h.field.view.query = "engine";
            }
        },
        {
            "then": 50,
            "run": () => {
                tally.check("a search shows it with the fold closed", h.row("ancEngine").visible, true);
                h.field.view.query = "";
                // P7: "Reset this page", in two clicks, writes only what differs
                settings.stored = {
                    "ancEnabled": false,
                    "ancEngine": "live",
                    "wearPause": true
                };
                h.row("ancEnabled").value = false;
                h.row("ancEngine").value = "live";
                settings.saves = [];
                const button = h.find(h.page("headphones"), i => i.text === "Reset this page");
                button.clicked();
                tally.check("the first click only arms the reset", [button.text, settings.saves.length], ["Click again to reset", 0]);
                button.clicked();
                tally.check("the second puts back only what differs", JSON.stringify(settings.saves), JSON.stringify([["ancEnabled", true], ["ancEngine", "demand"]]));
                tally.check("and the rows show the defaults", [h.row("ancEnabled").value, h.row("ancEngine").value, button.text], [true, "demand", "Reset this page"]);
                tally.check("a page with nothing to reset has no button", h.page("reset").resettable, false);
                tally.check("the preview stops while its page is hidden", h.find(h.page("orbit"), i => i.previewOnly === true).active, false);
                h.field.view.current = "orbit";
            }
        },
        {
            "then": 50,
            "run": () => {
                // P7: a live mini-orbit on top of the Orbit page, made-up devices only
                const scene = h.find(h.page("orbit"), i => i.previewOnly === true);
                tally.check("the Orbit page runs its preview", scene.active, true);
                tally.check("which shows its made-up devices only", h.find(scene, i => i.address === "02:00:00:00:00:01" && "focusScale" in i) !== null, true);
            }
        }
    ]

    property int step: 0
    // A step that throws must fail the test, not leave it waiting for ever
    Timer {
        interval: 20000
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
        if (step >= steps.length) {
            tally.finish();
            return;
        }
        const s = steps[step++];
        s.run();
        clock.interval = s.then;
        clock.start();
    }
    Component.onCompleted: Qt.callLater(next)
}
