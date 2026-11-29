import QtQuick
import "ScanStop.js" as ScanStop

// Bluetooth discovery for one Orbit view: it runs for as long as the view is
// open and stops when it closes (or on a click on the Scan chip).
Item {
    id: discovery
    required property var scene

    readonly property var adapter: discovery.scene.adapter
    property bool _ownsDiscovery: false
    // This view wants a scan: from start() until stop()
    property bool _wants: false

    function start() {
        if (!adapter || !discovery.scene.btOn)
            return;
        _wants = true;
        ScanStop.byUser = false;
        // A scan someone else started (DMS's panel) is theirs to stop
        if (!adapter.discovering) {
            _ownsDiscovery = true;
            adapter.discovering = true;
        }
    }

    function stop() {
        _wants = false;
        if (adapter && _ownsDiscovery && adapter.discovering)
            adapter.discovering = false;
        _ownsDiscovery = false;
    }

    // The Scan chip's Stop: the user means the radio, whoever started the scan
    function userStop() {
        ScanStop.byUser = true;
        if (adapter && adapter.discovering)
            adapter.discovering = false;
        stop();
    }

    // With the autoScan preference off, only the center or the Scan chip start
    // discovery; a manual scan is still stopped when the view closes.
    function update() {
        const s = discovery.scene;
        if (s.active && s.btOn && s.autoScan && s.prefs.autoScan)
            start();
        else if (!s.active || !s.btOn || !s.autoScan)
            stop();
    }

    // Another view stopped the scan this one still wants (the desktop
    // widget's linger ends while the popout is open): this one takes it over,
    // once every view has heard of the stop
    function _takeOver() {
        if (!discovery.scene.discovering && _wants && !ScanStop.byUser)
            start();
    }
    Connections {
        target: discovery.scene
        function onDiscoveringChanged() {
            if (!discovery.scene.discovering)
                Qt.callLater(discovery._takeOver);
        }
    }
}
