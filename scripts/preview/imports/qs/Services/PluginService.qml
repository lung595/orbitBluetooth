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
    function savePluginData(id, k, v) {
        if (!remember)
            return;
        SettingsData.pluginSettings = Object.assign({}, SettingsData.pluginSettings, {
            [k]: v
        });
        service.pluginDataChanged(id);
    }
}
