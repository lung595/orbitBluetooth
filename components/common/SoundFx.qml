import QtQuick
import QtMultimedia

// Short UI sounds. The multimedia backend is only instantiated when sounds
// are enabled, so a silent setup pays nothing for it.
Item {
    id: root

    // Not "enabled": that would shadow Item.enabled (Qt warns at load)
    property bool active: false
    property real volume: 0.6

    visible: false

    function play(name) {
        if (loader.item)
            loader.item.play(name);
    }

    Loader {
        id: loader
        active: root.active
        sourceComponent: Item {
            function play(name) {
                const fx = {
                    "connect": connectFx,
                    "disconnect": disconnectFx,
                    "snap": snapFx,
                    "error": errorFx,
                    "ping": pingFx
                }[name];
                if (fx)
                    fx.play();
            }

            SoundEffect {
                id: connectFx
                source: Qt.resolvedUrl("../../sounds/connect.wav")
                volume: root.volume
            }
            SoundEffect {
                id: disconnectFx
                source: Qt.resolvedUrl("../../sounds/disconnect.wav")
                volume: root.volume
            }
            SoundEffect {
                id: snapFx
                source: Qt.resolvedUrl("../../sounds/snap.wav")
                volume: root.volume * 0.8
            }
            SoundEffect {
                id: errorFx
                source: Qt.resolvedUrl("../../sounds/error.wav")
                volume: root.volume
            }
            // The scan's ping comes back every 1.3 s: kept under the rest
            SoundEffect {
                id: pingFx
                source: Qt.resolvedUrl("../../sounds/ping.wav")
                volume: root.volume * 0.7
            }
        }
    }
}
