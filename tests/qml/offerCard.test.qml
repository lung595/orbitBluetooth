import QtQuick
import "components/scene"
import "components/pairing"

// Test of the new-device card's icon (3.0): it shows the icon Orbit guesses
// from the device's name and class (slim headphones for a WH-1000XM5 that
// only says "audio-headset"), a kind the user chose wins, and the icon stays the
// same while the card fades out. The real card, a stand-in scene with only
// what the card reads. Run with tests/qml/run.sh.
Item {
    id: h
    width: 520
    height: 300

    NightColors {
        id: night
    }
    QtObject {
        id: fake
        property bool glass: false
        property real width: h.width
        property real height: h.height
        property bool cardOpen: false
        property var dragBody: null
        property string offerAddress: ""
        property var deviceMap: ({
                "02:00:00:00:30:01": {
                    "address": "02:00:00:00:30:01",
                    "name": "WH-1000XM5",
                    "icon": "audio-headset",
                    "connected": false,
                    "paired": false,
                    "bonded": false
                }
            })
        readonly property var night: night
        property var prefs: QtObject {
            property var glyphOverrides: ({})
            function imageFor(device) {
                return "";
            }
        }
        function acceptOffer() {
        }
        function dismissOffer() {
        }
    }
    OfferCard {
        id: card
        scene: fake
    }
    Tally {
        id: tally
    }
    function glyph() {
        for (const item of card.children[0].children)
            if (item.objectName === "offerGlyph")
                return item;
        return null;
    }

    Component.onCompleted: {
        tally.check("no offer: the card is hidden", card.shown, false);
        fake.offerAddress = "02:00:00:00:30:01";
        tally.check("the card shows", card.shown, true);
        tally.check("with the icon guessed from the name", h.glyph().kind, "headphonesSlim");
        tally.check("in the text's ink, before it", [String(h.glyph().color) === String(night.ink(0.85)), card.children[0].children[0] === h.glyph()], [true, true]);
        fake.prefs.glyphOverrides = {
            "02:00:00:00:30:01": "speaker"
        };
        tally.check("a kind the user chose wins", h.glyph().kind, "speaker");
        fake.offerAddress = "";
        tally.check("the card fades out", card.shown, false);
        tally.check("with its icon and text kept", [h.glyph().kind, card.lastText], ["speaker", "WH-1000XM5 can be paired"]);
        tally.finish();
    }
}
