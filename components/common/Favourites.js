.pragma library
.import "Address.js" as Address

// The card's star: the devices Orbit connects by itself when Bluetooth turns
// on (FavouriteConnect.qml, in the daemon). A map from a Bluetooth address
// (AA:BB:CC:DD:EE:FF) to true, kept in the plugin's own settings
// (favouriteDevices). BlueZ's Trusted cannot hold it: every device paired
// through DMS or Orbit is trusted already. Pure, tested by
// tests/favourites.test.js.

// More stars than this is a hand-edited file, not a choice
var MAX = 64;

function _map(store) {
    return store && typeof store === "object" && !Array.isArray(store) ? store : {};
}

function isFavourite(store, address) {
    const k = Address.colon(address);
    return k !== "" && Object.prototype.hasOwnProperty.call(_map(store), k) && _map(store)[k] === true;
}

// The store with `address` starred (`on`) or not; a new object, `store` is
// never changed. Not an address, or a full store, leaves it as it was.
function set(store, address, on) {
    const next = Object.assign({}, _map(store));
    const k = Address.colon(address);
    if (!k)
        return next;
    if (!on)
        delete next[k];
    else if (isFavourite(next, k) || Object.keys(next).length < MAX)
        next[k] = true;
    return next;
}

// Should Orbit ask BlueZ to connect `device` now? A starred device that is
// paired, not connected, not blocked and not in the middle of pairing.
function wanted(device, store) {
    return !!device && isFavourite(store, device.address) && !!(device.paired || device.bonded) && !device.connected && !device.blocked && !device.pairing;
}
