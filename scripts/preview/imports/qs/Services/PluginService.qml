pragma Singleton
import QtQuick
import qs.Common

QtObject {
    id: service
    signal pluginDataChanged(string pluginId)
    property var globalVars: ({})
    property var pluginDaemonInstances: ({})
    // The live preview keeps what the plugin saves, in memory, like DMS keeps
    // it in its settings (a device hidden in the black hole leaves the orbit);
    // the shots drop it, so a save made while staging never changes a picture
    property bool remember: false
    function setGlobalVar(id, k, v) {
    }
    // DMS's plugin state file: the previews start with every first-use tip
    // seen (Coach.js bits), so no bubble covers a screenshot
    signal pluginStateChanged(string pluginId)
    property var state: ({
            "tipsSeen": 31
        })
    function loadPluginState(id, k, def) {
        return state[k] ?? def;
    }
    function savePluginState(id, k, v) {
        if (!remember)
            return;
        state = Object.assign({}, state, {
            [k]: v
        });
        service.pluginStateChanged(id);
    }
    function savePluginData(id, k, v) {
        if (!remember)
            return;
        SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
            [k]: v
        });
        service.pluginDataChanged(id);
    }
}
