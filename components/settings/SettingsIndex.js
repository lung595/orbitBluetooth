.pragma library

// The data SettingsSearch.js searches: one entry per setting of the plugin's
// settings page, with the words a user may type for it that its label does
// not say (synonyms go in `keywords`, the help text is searched too).
// The pages show `label` and `help` from here, so a search never matches a
// line the page does not show.
// `id` is the settings key (or, for a row without one, a stable name),
// `category` the page (see CATEGORIES) the setting sits in. Kept in step with
// the real pages by tests/settingsSearch.test.js: it fails when a page has a
// setting that is missing here, or this file lists one the pages no longer have.

function _entry(id, category, label, help, keywords) {
    return { "id": id, "category": category, "label": label, "help": help, "keywords": keywords };
}

// The audio facts the audio details page can show on the card line and in the detail
// view (the same keys as Audiophile.INFOS, checked by the test)
var FACTS = [
    ["connection", "Connection", ["cable", "wired", "usb", "hdmi", "analog", "optical"]],
    ["profile", "Profile", ["a2dp", "hfp", "headset", "mode"]],
    ["codec", "Codec", ["ldac", "aac", "aptx", "sbc", "format", "quality"]],
    ["bitrate", "Bit rate", ["bitrate", "kbps", "speed", "quality"]],
    ["rate", "Sample rate", ["frequency", "hz", "khz", "quality"]],
    ["bits", "Bit depth", ["resolution", "24 bit", "quality"]],
    ["channels", "Channels", ["stereo", "mono", "surround"]],
    ["latency", "Latency", ["delay", "lag", "sync"]],
    ["quantum", "Quantum", ["buffer", "pipewire", "delay"]],
    ["chain", "PC to device", ["path", "route", "pipewire", "volume"]]
];

// The categories of the settings page, in the order of the rail (what is
// changed most first, the rare ones last): the id that
// entries name in `category`, the Material icon and the one-line help of the title
var CATEGORIES = [
    { "id": "start", "icon": "rocket_launch", "name": "Getting started", "help": "Where Orbit shows up" },
    { "id": "orbit", "icon": "bluetooth", "name": "Orbit", "help": "What the orbit shows" },
    { "id": "look", "icon": "palette", "name": "Look", "help": "Black hole, stars and images" },
    { "id": "scanning", "icon": "bluetooth_searching", "name": "Scanning", "help": "When Orbit looks for devices" },
    { "id": "headphones", "icon": "headphones", "name": "Headphones", "help": "Noise control and the wearing sensor" },
    { "id": "battery", "icon": "battery_full", "name": "Battery", "help": "Battery life and notifications" },
    { "id": "volume", "icon": "volume_up", "name": "Volume", "help": "Levels, steps and keys" },
    { "id": "sounds", "icon": "graphic_eq", "name": "Sounds", "help": "Snap, connect, disconnect and scan" },
    { "id": "desktop", "icon": "desktop_windows", "name": "Desktop", "help": "The desktop widget" },
    { "id": "audio", "icon": "info", "name": "Audio details", "help": "What the output is, read from PipeWire" },
    { "id": "reset", "icon": "restart_alt", "name": "Reset & help", "help": "Put things back, report a problem" }
];

// Within a page, the rare settings come last, as the page folds them under "Advanced"
var ENTRIES = [
    // --- getting started --------------------------------------------------------
    _entry("gettingStarted", "start", "Add Orbit's widget", "Orbit shows up once its widget is in the Control Center, the bar or on the desktop", ["getting started", "tutorial", "guide", "help", "how", "add", "widget", "place", "install", "setup", "control center", "bar", "desktop", "replace", "missing", "where", "onboarding"]),

    // --- orbit ------------------------------------------------------------------
    _entry("maxDevices", "orbit", "Devices in orbit", "Connected devices always show", ["count", "number", "how many", "limit", "max"]),
    _entry("showLabels", "orbit", "Always show names", "Otherwise on hover", ["labels", "text", "title", "hover"]),
    _entry("labelBattery", "orbit", "Battery under the name", "The level in percent", ["battery", "percent", "charge", "level", "label", "info"]),
    _entry("labelAnc", "orbit", "Noise control under the name", "Silence, Ambient or Adaptive, when the headset says", ["noise", "ambient", "transparency", "label", "info"]),
    _entry("labelCodec", "orbit", "Codec under the name", "SBC, AAC, LDAC... while it plays", ["codec", "ldac", "aac", "sbc", "quality", "label", "info"]),
    _entry("quickDisconnect", "orbit", "Quick disconnect button", "An × on connected devices, on hover", ["close", "cross", "remove", "unplug"]),
    _entry("hostGlyph", "orbit", "Center device", "The icon in the middle of the orbit", ["computer", "laptop", "desktop", "pc", "icon", "host", "middle"]),
    _entry("togetherCentre", "orbit", "The listening source takes the center", "While Listen together plays, the source sits in the middle and the other outputs orbit it", ["group", "middle", "share", "centre"]),
    _entry("learnHabits", "orbit", "Learn my groups", "The suggested group is the one you listen to most, remembered on this computer only", ["habits", "memory", "suggestion", "history", "privacy", "remember"]),
    _entry("togetherHabits", "orbit", "Forget what Orbit learned", "Erases the groups Orbit remembers", ["habits", "clear", "delete", "erase", "reset", "history", "privacy"]),
    _entry("showUnnamed", "orbit", "Show unnamed devices", "Devices with only an address", ["hidden", "unknown", "mac", "anonymous", "nameless"]),
    _entry("togetherFineDelay", "orbit", "Wired delay", "Nudge the automatic wait that lines up wired outputs with Bluetooth ones", ["cable", "sync", "lag", "offset", "latency", "echo", "group"]),

    // --- look -------------------------------------------------------------------
    _entry("holeStyle", "look", "Black hole", "Where hidden devices go", ["hide", "hidden", "shadow", "bubble", "style", "space"]),
    _entry("chargeBeamStyle", "look", "Charging beam", "How power flows to charging devices", ["battery", "power", "pulse", "filament", "chain", "horizon", "animation", "plug"]),
    _entry("shootingStars", "look", "Shooting stars", "Streaks that cross the night sky now and then", ["meteor", "comet", "animation", "sky", "falling"]),
    _entry("starDensity", "look", "Stars", "How many stars the night sky has", ["sky", "background", "low", "normal", "high", "density", "count"]),
    _entry("imageFolder", "look", "Custom images folder", "PNGs named after devices replace their icons", ["pictures", "icons", "png", "directory", "path", "theme", "photos"]),

    // --- scanning ---------------------------------------------------------------
    _entry("autoScan", "scanning", "Scan automatically", "For as long as a view is open; otherwise click the center", ["search", "discover", "find", "start", "duration", "battery"]),
    _entry("offerNew", "scanning", "Offer new devices", "A card with Connect inside the view when new headphones, earbuds or a speaker show up", ["pair", "unpaired", "discover", "card", "connect", "headphones", "speaker"]),

    // --- headphones -------------------------------------------------------------
    _entry("ancEnabled", "headphones", "Noise control", "Supported headphones, 13 brands (needs python3)", ["anc", "ambient", "transparency", "cancelling", "cancellation", "sony", "bose", "airpods"]),
    _entry("wearPause", "headphones", "Pause when you take the headset off", "Pauses what plays when you take the headset off, resumes when you put it back on", ["wear", "sensor", "music", "media", "player", "resume", "ears", "earbuds"]),
    _entry("ancEngine", "headphones", "Engine", "\"Always connected\" shows headset button presses live", ["anc", "connection", "button", "battery", "demand"]),
    _entry("ancChatOff", "headphones", "Turn off conversation awareness on disconnect", "A disconnected headset would stay in conversation mode with no way to leave it", ["speak to chat", "talk", "voice", "anc", "sony", "chat"]),

    // --- battery ----------------------------------------------------------------
    _entry("lowBattery", "battery", "Low battery warning", "A notification when a device drops to this level, once per discharge", ["notification", "notify", "alert", "warning", "low", "percent", "threshold", "popup"]),
    _entry("notifyConnections", "battery", "Connection popups", "A silent notification when a device connects or disconnects", ["notification", "notify", "popup", "toast", "connected", "disconnected", "alert", "message"]),
    _entry("autoOff", "battery", "Turn Bluetooth off when unused", "Saves battery when nothing has been connected for a while; never turns it back on", ["power", "save", "saving", "idle", "auto", "sleep", "timeout", "radio", "adapter", "disable"]),
    _entry("autoOffMinutes", "battery", "Turn off after", "Minutes with nothing connected; a scan or a pairing holds it back", ["delay", "minutes", "timer", "idle", "timeout", "power"]),
    _entry("batteryHistory", "battery", "Battery history", "The last 7 days of each device's discharges, kept on this computer only", ["history", "chart", "graph", "battery life", "week", "hours", "estimate", "discharge", "drain"]),

    // --- volume -----------------------------------------------------------------
    _entry("separatePc", "volume", "Separate PC volume", "For devices with a volume of their own: the device's level and what this PC sends to it, set apart", ["two", "double", "pipewire", "level", "device volume"]),
    _entry("volumeSteps", "volume", "Steps", "Smart: slow notches move by 1 %, a quick run builds up speed. Fixed: the same step every time", ["volume", "wheel", "keys", "scroll", "smart", "fixed", "acceleration", "notch"]),
    _entry("volumeStep", "volume", "Step", "The fixed volume step, in percent", ["percent", "increment", "keys", "wheel", "size"]),
    _entry("volumeKeys", "volume", "Volume keys", "Off by default: the keys are DMS's. On: they use Orbit's smart steps", ["keyboard", "shortcut", "keybind", "bindings", "media keys", "hotkey", "dms"]),
    _entry("scopeStyle", "volume", "Visualizer", "How the sound is drawn inside the half circles: points, rays or waves", ["spectrum", "cava", "analyzer", "equalizer", "animation", "graphics", "music"]),
    _entry("volumeSpeed", "volume", "Speed-up", "How far a quick run can go per notch: Gentle, Balanced or Fast", ["acceleration", "wheel", "scroll", "keys", "fast", "slow", "step"]),
    _entry("groupKeys", "volume", "Volume keys with a group", "What the volume keys change while a group plays: the last change, the group, or the last device", ["keyboard", "shortcut", "listen together", "members", "follow", "device"]),
    _entry("scopeFps", "volume", "Visualizer motion", "While a card shows, nothing otherwise; Smooth draws twice as often", ["fps", "frame rate", "smooth", "light", "battery", "animation", "cpu"]),

    // --- sounds -----------------------------------------------------------------
    _entry("sounds", "sounds", "Sounds", "On snap, connect, disconnect and when a scan finds a device", ["sound", "audio", "effects", "mute", "silent", "noise", "beep", "click", "ping"]),
    _entry("soundVolume", "sounds", "Volume", "How loud the sounds are", ["sound", "loudness", "level", "quiet"]),

    // --- desktop ----------------------------------------------------------------
    _entry("desktopBackdrop", "desktop", "Veil opacity", "How dark the veil behind the widget is", ["background", "backdrop", "dim", "darkness", "opacity", "transparency", "blur", "veil"]),
    _entry("desktopAmbient", "desktop", "Ambient motion", "Keep moving when the pointer is away", ["animation", "idle", "battery", "cpu", "drift", "wallpaper"])
].concat(FACTS.map(f => _entry("factCard_" + f[0], "audio", f[1] + ": on the line", "Shown under the device's name on its card", ["audio details", "line", "card", "pipewire"].concat(f[2]))),
         FACTS.map(f => _entry("factMore_" + f[0], "audio", f[1] + ": more info", "Shown when the info button unfolds the card", ["audio details", "more", "detail", "pipewire"].concat(f[2]))),
         [
    // --- reset ------------------------------------------------------------------
    _entry("glyphOverrides", "reset", "Reset device icons", "Puts back the icon Orbit picks for each device", ["reset", "restore", "default", "pictures", "glyph"]),
    _entry("hiddenDevices", "reset", "Show hidden devices", "Brings back the devices sent to the black hole", ["reset", "restore", "unhide", "black hole"]),
    _entry("report", "reset", "Report a problem", "Copies a report with nothing personal in it", ["bug", "issue", "diagnostic", "debug", "log", "support", "copy"])
]);
