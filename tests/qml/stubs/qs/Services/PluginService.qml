pragma Singleton
import QtQuick

QtObject {
    signal pluginDataChanged(string pluginId)
    signal pluginStateChanged(string pluginId)
    property var globalVars: ({})
    // Plugin id -> manifest, as the plugin list; a test adds "smartTimer" to fake Sands
    property var availablePlugins: ({})
    property var pluginDaemonInstances: ({})
    // What the plugin saved last, by key: the real service writes it to DMS's settings
    property var saved: ({})
    // DMS's plugin state file, as a map. Every first-use tip starts seen
    // (Coach.js bits), so no bubble lies over what a test clicks;
    // firstTips.test.qml brings its own
    property var state: ({
            "tipsSeen": 31
        })
    function loadPluginState(id, k, def) {
        return state[k] ?? def;
    }
    function savePluginState(id, k, v) {
        const next = Object.assign({}, state);
        next[k] = v;
        state = next;
        pluginStateChanged(id);
    }
    function savePluginData(id, k, v) {
        const next = Object.assign({}, saved);
        next[k] = v;
        saved = next;
    }
}
