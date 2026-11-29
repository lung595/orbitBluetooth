// The words and the command of the system notifications
// (components/common/Notify.js). Run: gjs tests/notify.test.js
imports.searchPath.unshift(imports.system.programPath ? imports.system.programPath.replace(/\/[^\/]*$/, "") : "tests");
const { load, eq, done } = imports.lib;

const N = load("Notify.js");

const head = ["dms", "notify", "-a", "Orbit"];
eq("connected: silent, transient, the kind's icon", N.connection("WH-1000XM6", "headphonesPremium", true),
    head.concat(["-i", "material:headphones", "-h", "boolean:suppress-sound:true", "-e", "--", "WH-1000XM6", "Connected"]));
eq("disconnected", N.connection("MX Master", "mouseErgo", false).slice(-3), ["--", "MX Master", "Disconnected"]);
eq("low battery stays in the center (no -e), rounded", N.lowBattery("Pods", 14.6),
    head.concat(["-i", "material:battery_alert", "-h", "boolean:suppress-sound:true", "--", "Pods", "Battery low: 15 % left"]));

eq("every kind has an icon", ["headset", "earbudsCase", "soundbar", "trackpad", "gamepad", "phone", "desktop"].map(N.iconOf),
    ["material:headset_mic", "material:earbuds", "material:speaker_group", "material:touch_app", "material:sports_esports", "material:smartphone", "material:computer"]);
eq("an unknown kind gets the Bluetooth icon", [N.iconOf("bluetooth"), N.iconOf(undefined), N.iconOf("toString")], ["material:bluetooth", "material:bluetooth", "material:bluetooth"]);

eq("markup in a name is shown, never read", N.title("<b>Big</b> & <img src=x>"), "‹b›Big‹/b› & ‹img src=x›");
eq("a name is one line, cut to 40 characters", N.title("A\nB‮" + "x".repeat(60)), "A B " + "x".repeat(36));
eq("no name gets a plain title", [N.title(""), N.title(undefined), N.title(" ​ ")], ["Bluetooth device", "Bluetooth device", "Bluetooth device"]);
const flag = N.connection("-e --help", "speaker", true);
eq("a name that looks like a flag comes after --", flag.slice(flag.indexOf("--")), ["--", "-e --help", "Connected"]);

done();
