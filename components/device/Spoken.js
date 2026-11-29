.pragma library

// What a screen reader says for the orbit's parts: a device by its name, then
// its state and battery ("WH-1000XM6, connected, 72 %"), the same words on the
// orbit and in the list view, and the black hole by what it holds.

function device(name, connected, paired, battery, charging) {
    const parts = [name, connected ? "connected" : paired ? "not connected" : "not paired"];
    if (battery >= 0)
        parts.push(battery + " %" + (charging ? ", charging" : ""));
    return parts.join(", ");
}

function hidden(count) {
    return count > 0 ? "Hidden, " + count + (count === 1 ? " device" : " devices") : "Hidden, none";
}
