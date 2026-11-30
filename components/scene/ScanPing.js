// The shell's last scan ping, shared by every Orbit view (this library
// is loaded once per QML engine). Discovery is shared, so two views awake at
// once (the popout and a hovered desktop widget) both show the waves, each
// on its own clock: this keeps them to one ping per wave between them.
.pragma library

// A little under a wave's period (ScanWave.EVERY, 1.3 s): one view's next
// wave always rings, another view's echo of the same wave does not
var GAP_MS = 1000;
var lastAt = -Infinity;

// Whether a ping at `at` (ms, the wall clock when left out) is heard; if it
// is, it becomes the last one
function due(at) {
    var t = at === undefined ? Date.now() : at;
    if (t - lastAt < GAP_MS)
        return false;
    lastAt = t;
    return true;
}
