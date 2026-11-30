import QtQuick

// What the daemon's CodecSwitcher gives the card, made up: the headset
// (02:00:00:00:10:06) offers Auto, SBC, AAC and LDAC and plays LDAC, as
// State.fakeSinks says. The preview runs no command: a click switches nothing.
QtObject {
    property var route: null
    property string switching: ""
    property var note: ({
            "address": "",
            "text": ""
        })
    function offerFor(address) {
        if (address !== "02:00:00:00:10:06")
            return null;
        const o = (profile, label, active) => ({
                "profile": profile,
                "label": label,
                "detail": "",
                "active": active
            });
        return {
            "card": "bluez_card.02_00_00_00_10_06",
            "active": "a2dp-sink-ldac",
            "options": [o("a2dp-sink", "Auto", false), o("a2dp-sink-sbc", "SBC", false), o("a2dp-sink-aac", "AAC", false), o("a2dp-sink-ldac", "LDAC", true)]
        };
    }
    function list() {
    }
    function switchTo(address, profile) {
        return false;
    }
}
