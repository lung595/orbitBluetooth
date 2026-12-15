.pragma library
.import "../components/volume/Codecs.js" as Codecs

// What THIS plugin may say. It is the only diagnostics file that differs from
// one plugin to the next; the others are copied as they are. Every code is
// explained in docs/DEBUGGING.md (a test fails when one is missing there).
//
// A code is PREFIX-<level><number>: E error, W warning, I info, D debug.
// Errors and warnings also go to the DMS journal (console.error/warn, the only
// calls DMS keeps); info and debug stay in the memory buffer.

var LABEL = "orbit";
var PLUGIN = "OrbitBluetooth";

// Every key an event may carry, with the only values it may hold ("int",
// "bool", or a list of words). No key takes free text.
var FIELDS = {
    "action": ["connect", "disconnect", "pair", "trust", "forget", "scan", "power"],
    "reason": ["timeout", "refused", "no_adapter", "blocked", "not_found", "bad_data", "offline", "killed", "unknown"],
    // pw_loopback: the loopback process (pipewire -c since 2.0; the name stays so old reports read the same)
    // pw_play: the volume tick's player, removed in 2.0; kept so reports from 1.x still read
    "tool": ["pw_loopback", "pw_play", "cava", "wl_copy", "dms", "pactl", "python", "bluetoothctl"],
    "state": ["off", "on", "missing", "ready", "waiting", "stuck", "hidden", "visible", "ambient"],
    // popup: Orbit's OSD, removed in 2.0; kept so reports from 1.x still read
    "surface": ["widget", "desktop", "daemon", "settings", "popup"],
    "via": ["button", "ipc", "script"],
    "code": "int",
    "count": "int",
    "ms": "int"
};

var CODES = {
    "ORB-E001": { "text": "A Bluetooth action failed", "fields": ["action", "reason"] },
    "ORB-E002": { "text": "Pairing failed", "fields": ["reason"] },
    "ORB-E003": { "text": "A helper program stopped unexpectedly", "fields": ["tool", "code"] },
    // ORB-E004 was the picture lookup (removed after 1.15): never reused, so old reports keep their meaning
    "ORB-E005": { "text": "Noise control (ANC) could not be changed", "fields": ["reason"] },
    "ORB-W010": { "text": "No usable Bluetooth adapter", "fields": ["state"] },
    "ORB-W011": { "text": "A helper program is missing", "fields": ["tool"] },
    "ORB-I020": { "text": "A surface was loaded", "fields": ["surface"] },
    "ORB-I021": { "text": "A surface was unloaded", "fields": ["surface"] },
    "ORB-I030": { "text": "A diagnostic report was requested", "fields": ["via"] },
    "ORB-D040": { "text": "The scene changed state", "fields": ["state", "count"] }
};

// The surfaces a report may list as active (popup only in 1.x reports)
var SURFACES = FIELDS.surface;

// The settings a report may show: the ones that choose a behaviour. Anything
// that can hold a name, a path or a number of the user's own is left out.
var SETTINGS = {
    "showUnnamed": "bool",
    "showLabels": "bool",
    "labelBattery": "bool",
    "labelAnc": "bool",
    "labelCodec": "bool",
    "maxDevices": "int",
    "offerNew": "bool",
    "autoScan": "bool",
    "quickDisconnect": "bool",
    "sounds": "bool",
    "shootingStars": "bool",
    "starDensity": ["low", "normal", "high"],
    "desktopAmbient": "bool",
    "togetherCentre": "bool",
    "learnHabits": "bool",
    "ancEnabled": "bool",
    "ancEngine": ["demand", "live"],
    "ancChatOff": "bool",
    "wearPause": "bool",
    "holeStyle": ["blackhole", "tesseract"],
    "chargeBeamStyle": ["pulse", "filament", "chain", "horizon"],
    "separatePc": "bool",
    "scopeFps": "int",
    "scopeStyle": ["points", "rays", "waves", "none"],
    "volumeSteps": ["smart", "fixed"],
    "groupKeys": ["follow", "group", "device"],
    "volumeSpeed": ["gentle", "balanced", "fast"],
    "keysOrbit": "bool",
    "keysReturned": "bool",
    "desktopBackdrop": "int",
    "hostGlyph": ["auto", "headphonesSlim", "headphones", "headphonesPremium", "headset", "earbudsStem", "earbudsRound", "earbudsCase", "speaker", "speakerTall", "soundbar", "mouse", "mouseErgo", "mouseGaming", "trackpad", "keyboard", "gamepad", "pen", "phone", "tablet", "watch", "watchRound", "glasses", "vr", "tv", "car", "laptop", "desktop", "bluetooth"],
    "soundVolume": "int",
    "togetherFineDelay": "int",
    "volumeStep": "int",
    "lowBattery": ["off", "10", "15", "20", "30"],
    "notifyConnections": "bool",
    "autoOff": "bool",
    "autoOffMinutes": "int"
};

// What the plugin reports about itself at the moment of the report (counts of
// what is alive), never about its surroundings
var FACTS = {
    "devices": "int",
    "timersRunning": "int",
    "processesRunning": "int",
    "sceneVisible": "bool",
    "reduceMotion": "bool"
};

// What a report may say about one device. Its name, its model and its address
// are not here and so can never be written: a device is told apart by the
// alias Redact gives it. A kind is a glyph of the "hostGlyph" setting, less
// "auto", which is a choice and not a kind. The codecs are PipeWire's own
// words, read from the list the plugin keeps (Codecs.js).
var DEVICE = {
    "kind": SETTINGS.hostGlyph.filter(function (glyph) {
        return glyph !== "auto";
    }),
    "connected": "bool",
    "paired": "bool",
    "trusted": "bool",
    "codec": Object.keys(Codecs.CODECS),
    "battery": "int",
    "batteryLeft": "int",
    "batteryRight": "int",
    "batteryCase": "int",
    "charging": "bool"
};
