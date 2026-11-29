import QtQuick
import "../device/DeviceCatalog.js" as Catalog
import "../pairing/Offers.js" as Offers

// Offer to connect a new device: named headphones, earbuds or a speaker that
// show up while scanning, neither paired nor connected, are offered right in
// the view (a small card with Connect), like a nearby-device prompt. Devices
// already around when the view opens are not news: they are marked as seen
// after a short settling delay. What the user waved away, and what is only a
// neighbour's, is remembered as short hashes (Offers.js, prefs.offerMemory)
// so the card does not come back every day. Nothing leaves the machine.
Item {
    id: offer
    required property var scene
    required property Repeater bodies   // the device bodies
    property string address: ""
    property var _seen: ({})
    property bool _primed: false
    // The last device list, looked at again when an offer ends
    property var _last: []
    // Today, as Offers counts days; a test replaces it.
    // shortcut: read once per list or close, so a view left open across
    // midnight counts the old day until the list changes; good enough for days
    property var today: () => Offers.dayOf(Date.now())
    // The card stayed in sight and untouched since it showed: only then does
    // its timeout count as waved away (closing the view, opening a card or a
    // drag do not)
    property bool _untouched: false
    readonly property bool _inSight: scene.active && !scene.cardOpen && !scene.dragBody
    on_InSightChanged: {
        if (!_inSight)
            _untouched = false;
    }

    // Headphones, earbuds or a speaker with a name, not the user's yet
    function _stranger(d) {
        return !d.connected && !(d.paired || d.bonded) && !Catalog.isUnnamed(d) && Catalog.families[Catalog.resolve(d, offer.scene.prefs.glyphOverrides)] === "audio";
    }

    // Called with every fresh device list (OrbitDevices.listed), and when a scan starts
    function update(list) {
        const s = offer.scene;
        _last = list;
        if (!s.prefs.offerNew)
            return;
        // Listed outside a scan: not news
        if (!s.discovering) {
            if (_primed)
                for (const d of list)
                    _seen[d.address] = true;
            return;
        }
        // The memory is written at most once per list
        const day = today();
        const mine = list.filter(d => d.connected || d.paired || d.bonded).map(d => d.address);
        const memory = Offers.seen(Offers.forget(s.prefs.offerMemory, mine, day), list.filter(_stranger).map(d => d.address), day);
        _remember(memory, day);
        _pick(list, memory, day);
    }
    // The first device not seen yet that may be offered gets the card; the
    // others wait for it to end (they are not marked seen meanwhile)
    function _pick(list, memory, day) {
        if (!_primed || address !== "")
            return;
        for (const d of list) {
            if (_seen[d.address])
                continue;
            _seen[d.address] = true;
            if (_stranger(d) && !Offers.quiet(memory, d.address, day)) {
                address = d.address;
                _untouched = _inSight;
                offerTimer.restart();
                return;
            }
        }
    }
    function _end() {
        address = "";
        offerTimer.stop();
        Qt.callLater(() => {
            const s = offer.scene;
            if (s.prefs.offerNew && s.discovering)
                offer._pick(offer._last, s.prefs.offerMemory, offer.today());
        });
    }
    // Only when it changed: a write rewrites DMS's settings and reloads every surface
    function _remember(memory, day) {
        const prefs = offer.scene.prefs;
        if (JSON.stringify(memory) !== JSON.stringify(Offers.clean(prefs.offerMemory, day)))
            prefs.set("offerMemory", memory);
    }
    // The × of the card: not again for a week, then a month
    function dismiss() {
        const day = today();
        if (address)
            _remember(Offers.closed(offer.scene.prefs.offerMemory, address, day), day);
        _end();
    }
    function accept() {
        const wanted = address;
        const day = today();
        // Wanted: whatever was counted against it is dropped
        _remember(Offers.forget(offer.scene.prefs.offerMemory, [wanted], day), day);
        _end();
        for (let i = 0; i < offer.bodies.count; i++) {
            const b = offer.bodies.itemAt(i);
            if (b && b.address === wanted) {
                offer.scene.startConnect(b);
                return;
            }
        }
    }
    // Whether the device at `address` is not offered for now (paler in the orbit)
    function quiet(address) {
        return offer.scene.prefs.offerNew && Offers.quiet(offer.scene.prefs.offerMemory, address, today());
    }
    Connections {
        target: offer.scene
        function onDiscoveringChanged() {
            if (offer.scene.discovering)
                offer.update(offer._last);
        }
        // Off, the device falls into the core with the others: the card goes
        // with it and its timeout does not count as waved away
        function onBtOnChanged() {
            if (!offer.scene.btOn && offer.address)
                offer._end();
        }
    }
    Timer {
        interval: 3000
        running: offer.scene.active
        onTriggered: {
            for (const a in offer.scene.deviceMap)
                offer._seen[a] = true;
            offer._primed = true;
        }
    }
    Timer {
        id: offerTimer
        interval: 12000
        onTriggered: {
            if (offer._untouched)
                offer.dismiss();
            else
                offer._end();
        }
    }
}
