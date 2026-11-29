.pragma library
.import "Text.js" as Text

// The words and the command of Orbit's system notifications (Notifier.qml
// sends them through `dms notify`, which DMS shows like any other). Pure,
// tested by tests/notify.test.js. A device's name is the only text that comes
// from outside: it is cut to one line and put in the title only, with "<"
// and ">" swapped for look-alikes since DMS reads the title as rich text; the
// body is always Orbit's own words. "--" ends the options, so a name that
// starts with "-" stays a title and never becomes a flag.

var APP = "Orbit";
// A connection change is told only once the links held still this long, so
// a flapping link says nothing until it settles (DMS also drops a popup
// identical to the one before it)
var SETTLE_MS = 2000;
// Orbit's first seconds: BlueZ may report devices that were already
// connected as they load, which is no news
var STARTUP_MS = 5000;

// A Material Symbols name per kind (DeviceCatalog), in DMS's "material:" form
var ICONS = {
    "headphones": "headphones", "headphonesSlim": "headphones", "headphonesPremium": "headphones",
    "headset": "headset_mic",
    "earbudsStem": "earbuds", "earbudsRound": "earbuds", "earbudsCase": "earbuds",
    "speaker": "speaker", "speakerTall": "speaker", "soundbar": "speaker_group",
    "mouse": "mouse", "mouseErgo": "mouse", "mouseGaming": "mouse", "trackpad": "touch_app",
    "keyboard": "keyboard", "gamepad": "sports_esports",
    "phone": "smartphone", "laptop": "laptop", "desktop": "computer"
};

// Own keys only: a kind comes from the saved overrides, and "toString" is not one
function iconOf(kind) {
    return "material:" + (Object.prototype.hasOwnProperty.call(ICONS, kind) ? ICONS[kind] : "bluetooth");
}

function title(name) {
    return Text.line(name, Text.MAX_NAME).replace(/</g, "‹").replace(/>/g, "›") || "Bluetooth device";
}

// The argv: silent always; `transient` leaves nothing in the notification center
function command(icon, heading, body, transient) {
    var argv = ["dms", "notify", "-a", APP, "-i", icon, "-h", "boolean:suppress-sound:true"];
    if (transient)
        argv.push("-e");
    return argv.concat(["--", heading, body]);
}

function connection(name, kind, connected) {
    return command(iconOf(kind), title(name), connected ? "Connected" : "Disconnected", true);
}

// Kept in the notification center: a warning missed while away still shows there
function lowBattery(name, percent) {
    return command("material:battery_alert", title(name), "Battery low: " + Math.round(percent) + " % left", false);
}
