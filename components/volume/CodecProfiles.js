.pragma library
.import "../common/Address.js" as Address
.import "Codecs.js" as Codecs

// The A2DP codecs a connected headset offers, read from `pactl --format=json
// list cards`, for the card's codec switch. PipeWire gives a Bluetooth card one
// profile per codec ("a2dp-sink-aac") and a bare "a2dp-sink" that lets the
// headset and PipeWire pick (shown as "Auto"). Pure: the switch itself is
// CodecSwitcher.qml. Tested by tests/codecProfiles.test.js.

// The only profile names ever handed to `pactl set-card-profile`
var PROFILE = /^a2dp-sink(-[a-z0-9_]+)?$/;

// The card PipeWire makes for a Bluetooth address, "bluez_card.AA_BB_...", or ""
function cardName(address) {
    const key = Address.key(address);
    return key ? "bluez_card." + key : "";
}

function valid(profile) {
    return PROFILE.test(String(profile || "")) && !/_duplex$/.test(profile);
}

// A profile's codec as people write it: "a2dp-sink-sbc_xq" -> "SBC-XQ"
function label(profile) {
    return profile === "a2dp-sink" ? "Auto" : Codecs.name(String(profile).slice("a2dp-sink-".length));
}

// What the switch shows for `address`: { card, active, options: [{ profile,
// label, detail, active }] }, Auto first, then the codecs in PipeWire's order.
// `sinkCodec` is the sink's "api.bluez5.codec", the codec Auto picked. Null when
// there is nothing to choose: no such card, a call profile (HSP/HFP) or off, or
// fewer than two codecs the headset really offers (duplex and unavailable
// profiles are not offered).
function parse(text, address, sinkCodec) {
    const name = cardName(address);
    let cards;
    try {
        cards = JSON.parse(text);
    } catch (e) {
        return null;
    }
    const card = name && Array.isArray(cards) ? cards.find(c => c && c.name === name) : null;
    if (!card || !card.profiles || typeof card.profiles !== "object" || !valid(card.active_profile))
        return null;
    const options = [];
    for (const profile of Object.keys(card.profiles)) {
        const p = card.profiles[profile] || {};
        if (!valid(profile) || p.available === false || p.available === "no")
            continue;
        const active = profile === card.active_profile;
        options.push({
            "profile": profile,
            "label": label(profile),
            "detail": active && profile === "a2dp-sink" ? Codecs.name(sinkCodec || "") : "",
            "active": active
        });
    }
    if (options.filter(o => o.profile !== "a2dp-sink").length < 2)
        return null;
    options.sort((x, y) => (y.profile === "a2dp-sink") - (x.profile === "a2dp-sink"));
    return {
        "card": name,
        "active": card.active_profile,
        "options": options
    };
}
