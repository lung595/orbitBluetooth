// The card's codec switch: which A2DP codecs a headset offers, from a made-up
// `pactl --format=json list cards` (CodecProfiles.js).
// Run from the plugin root: gjs tests/codecProfiles.test.js (or every file: sh tests/run.sh)
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, read, done } = imports.lib;

const C = load("CodecProfiles.js");
const cards = read("tests/fixtures/pactl-cards.json");
const buds = "AA:BB:CC:DD:EE:01";

const got = C.parse(cards, buds, "aac");
eq("the card of the address", got.card, "bluez_card.AA_BB_CC_DD_EE_01");
eq("Auto first, then the codecs it offers", got.options.map(o => o.label), ["Auto", "SBC", "SBC-XQ", "AAC"]);
eq("duplex and unavailable profiles are not offered", got.options.some(o => /duplex|ldac/.test(o.profile)), false);
eq("the active one is marked", got.options.filter(o => o.active).map(o => o.profile), ["a2dp-sink-aac"]);
eq("Auto names no codec while it is not in use", got.options[0].detail, "");
eq("either address form, any case", C.parse(cards, "aa_bb_cc_dd_ee_01", "").card, got.card);

// Auto in use: it shows the codec the sink really runs
const auto = JSON.parse(cards);
auto[1].active_profile = "a2dp-sink";
const a = C.parse(JSON.stringify(auto), buds, "sbc_xq");
eq("Auto shows the real codec", [a.options[0].active, a.options[0].detail], [true, "SBC-XQ"]);

eq("a headset in a call (HSP/HFP) has no switch", C.parse(cards, "AA:BB:CC:DD:EE:02", "msbc"), null);
eq("one real codec is nothing to choose", C.parse(cards, "AA:BB:CC:DD:EE:03", "sbc"), null);
eq("another address has no card", C.parse(cards, "AA:BB:CC:DD:EE:09", ""), null);
eq("not an address", [C.parse(cards, "x; reboot", ""), C.parse(cards, "", "")], [null, null]);
eq("broken or empty output", [C.parse("[{", buds, ""), C.parse("", buds, ""), C.parse("{}", buds, "")], [null, null, null]);
auto[1].active_profile = "off";
eq("a card that is off", C.parse(JSON.stringify(auto), buds, ""), null);
auto[1].active_profile = "a2dp-sink";
auto[1].profiles["a2dp-sink-sbc"].available = "no";
eq("an older pactl's \"no\" reads as unavailable", C.parse(JSON.stringify(auto), buds, "").options.map(o => o.label), ["Auto", "SBC-XQ", "AAC"]);

// Only these names ever reach `pactl set-card-profile`
eq("valid profiles", ["a2dp-sink", "a2dp-sink-aac", "a2dp-sink-sbc_xq"].map(C.valid), [true, true, true]);
eq("refused profiles", ["headset-head-unit", "a2dp-sink-faststream_duplex", "a2dp-sink-aac; reboot", "a2dp-sink-", "off", "", null].map(C.valid), [false, false, false, false, false, false, false]);
eq("card names", [C.cardName(buds), C.cardName("nope")], ["bluez_card.AA_BB_CC_DD_EE_01", ""]);
eq("an unknown codec is shown as PipeWire names it", C.label("a2dp-sink-opus_g"), "OPUS_G");

done();
