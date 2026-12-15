<div align="center">

<img src="screenshots/hero.png" alt="Orbit Bluetooth, a plugin for DankMaterialShell: Bluetooth devices orbit the computer in the Control Center, with battery, charging and noise control" width="100%">

**A planetary Bluetooth manager for [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell).**

Your machine sits at the center of a small star system and nearby devices float around it.
Drag a device to the center to connect it, pull it away to disconnect it.

[Getting started](#getting-started) · [Usage](#usage) · [Settings](#settings) · [Troubleshooting](#troubleshooting) · [User guide](docs/GUIDE.md) · [Changelog](CHANGELOG.md)

</div>

## Getting started

### Requirements

| Dependency | Version | Needed for |
| --- | --- | --- |
| DankMaterialShell | 2.0.0 or newer | Everything |
| BlueZ | Any recent version, adapter powered on | Everything |
| UPower | Any | *Optional*: real charging states |
| PipeWire | Any (WirePlumber 0.5+) | *Optional*: the two volumes of audio devices and Listen together (the stock `pipewire` and WirePlumber's `wpexec`; `cava` for the picture of the sound). pipewire-utils is not needed; with it, the audio details also show the quantum and the card's bell can make a headset ring (`pw-play`) |
| Python 3 | Standard library only | *Optional*: headphone noise control |

### 1. Install

From the plugin browser: **Settings → Plugins**, search for **Orbit Bluetooth**, click *Install*. Or from a terminal:

```sh
dms plugins install orbitBluetooth
```

<details>
<summary>Manual install</summary>

```sh
git clone https://github.com/lung595/orbitBluetooth ~/.config/DankMaterialShell/plugins/orbitBluetooth
```

Then click **Settings → Plugins → *Scan for plugins***.
</details>

### 2. Enable

In **Settings → Plugins**, turn **Orbit Bluetooth** on.

### 3. Add a widget

> [!IMPORTANT]
> **Orbit Bluetooth does not replace the built-in DMS Bluetooth widget.** Nothing shows up until you **add at least one of its widgets** yourself.

| Where | How to add it |
| --- | --- |
| **Control Center** | Open the Control Center, press **Edit** (the pencil), then **Add widget** and pick **Orbit Bluetooth** |
| **Bar** | **Settings → Bar widgets → Add**, then pick **Orbit Bluetooth** |
| **Desktop** | **Settings → Desktop widgets → Add**, pick **Orbit Bluetooth**, then move and resize it |

Orbit's settings open on **Getting started** while no widget is placed: the same three ways, each with a small moving drawing, and a check on the places that already have Orbit. It only explains; it never changes your layout.

> [!TIP]
> DMS's own Bluetooth widget stays as it is: both live side by side. To avoid two Bluetooth tiles in the Control Center, remove the built-in one in edit mode.

### 4. First steps

1. **Open the orbit** from the widget you added. Discovery starts on its own.
2. **Drag a device into the inner ring** to pair and connect it; drag it back out to disconnect.
3. **Click a device** for its detail card: battery, charging, noise control, and the two volumes of audio devices.
4. **New headphones?** Put them in pairing mode with the orbit open: a small *Connect* card offers them.

## Features

| Drag to connect | Energy beam while charging |
| --- | --- |
| ![Dragging earbuds to the inner ring connects them](screenshots/connect.gif) | ![A beam of energy flowing to a charging headset](screenshots/beam.gif) |

| Charging beam: Chain | Charging beam: Horizon |
| --- | --- |
| ![Chain: a lit window runs along a string of dots to the device](screenshots/charging-beam-chain.gif) | ![Horizon: light bends into a thin ring round the device](screenshots/charging-beam-horizon.gif) |

- **Drag to connect** with a magnet snap, elastic tether to disconnect.
- **Names that never overlap**: when two device names would meet, one steps to the other side or a little away, and none leaves the view. Under each name, the battery and the noise-control mode (and the codec, if you like).
- **Two volumes**: open a connected audio device and its card shows the device's own level and this PC's as two half circles, with the sound itself moving inside. Drag or scroll each, and click the planet to mute.
- **Smart steps**: 1 % per slow notch, faster when you scroll or press fast; your volume keys can use them too (off by default, niri). DMS's own OSD shows the level.
- **Listen together**: drag one connected audio device onto another (halos and a thread of light show where it can go; over a device, one halo wraps both and says *Drop to listen together*) and both play the same sound; drag a third (up to four) onto any of them. The volumes' half circle splits into one arc per output, and **the source takes the center of the view** while the others circle it, with a gauge around it for the group's volume and its members' icons under it, and this computer circles the group like a sun. It comes apart by itself when one disconnects, and ends with the shell.
- **Group volume gauge**: a 270-degree arc around the source with drag, click-to-jump, wheel, mute and a floating percentage ([more](docs/GUIDE.md#the-volume-at-the-center)).
- **Keys follow the last member you touched**: with a Listen together group, the volume keys and `dms ipc call orbitBluetooth volume up|down` move the member whose level you adjusted last, in Orbit or with the headset's own buttons (its arc is lit in the scope); touching the group's level or the end of the group sends them back to the group ([more](docs/GUIDE.md#which-level-the-keys-move)). Outside a group they follow the last device or this PC level that changed, even one that does not play, and a small dot marks it while it is not the output you hear ([more](docs/GUIDE.md#outside-a-group)).
- **Volume radar**: tap the group's icons, or click one of its members, and that level opens big in the middle of the same card as a device's detail card, with every other level around it, each a tap from being the big one; drag, wheel and mute on any of them, over a faint night sky, with smooth motion that costs nothing at rest ([more](docs/GUIDE.md#the-volume-radar)).
- **Wired outputs in a group**: a USB interface, an HDMI screen or the headphone jack can listen together too. Inside the group it is a **rounded square** with the picto of its kind, tied to the source by a thin **cable** that tightens as it joins; Orbit lines it up with the Bluetooth outputs by itself and a *Wired delay* nudge covers the rest ([more](docs/GUIDE.md#wired-outputs-in-the-group)). Drag it out of the group like a Bluetooth planet ([more](docs/GUIDE.md#pull-a-wired-output-out-of-the-group)). Not yet tried on real hardware.
- **Create a group from the menu**: right-click a connected output, *Create a group…*, tick the wired outputs that are plugged in and the Bluetooth ones that are connected, then press *Listen together* ([more](docs/GUIDE.md#create-a-group-from-the-menu)).
- **Suggested groups**: when the sound goes to a wired output while a Bluetooth device is connected (or the other way round), a dotted *ghost planet* proposes a group; one click makes it real, a right-click turns it down until the shell restarts ([more](docs/GUIDE.md#suggested-groups)). It is the group you listen to most (Orbit learns it, [more](docs/GUIDE.md#learn-my-groups)), else a pair.
- **What really plays**: a short line under the device name, for example *Bluetooth · LDAC · 96 kHz · 24 bit*, and a button that unfolds the rest: channels, profile, the codec's bit rate, latency and the audio quantum, each only when it can be honestly read.
- **Live charging**: energy beam (four styles to choose from: Pulse, Filament, Chain, Horizon), time to full, charge speed, session chart. The battery arc's color follows the level, from red through amber to green, with a color of its own while charging, shared by the beam and the earbuds' bolt (a small bolt rides the arc in themes with no such color, like Blue and Cyan) ([more](docs/GUIDE.md#battery-arc-colours)).
- **Battery history**: Orbit remembers each device's discharges, draws its last 7 days in *Settings → Battery*, and the card says when it runs out (*Empty around 18:40*) from how long its own last charges lasted ([more](docs/GUIDE.md#battery-history)).
- **Notifications**: a silent popup when a device connects or disconnects, and a low-battery warning once per discharge (15 % by default) that waits for the end of Do not disturb ([more](docs/GUIDE.md#notifications)).
- **Earbuds trio**: the case and both buds in their own mini orbit, each with its battery.
- **The detail card**: switch a headset's codec (*Auto*, SBC, AAC, LDAC...) in one click and the players resume by themselves; ring a headset to find it by ear; star a device and Orbit connects it when Bluetooth turns on; the tech details fold away until clicked; a pencil shows where to rename; pull the card down to close it ([more](docs/GUIDE.md#the-detail-card)).
- **Noise control** for 13 headphone brands (Sony, Apple, Samsung, Bose, Huawei…).
- **Pause when you take the headset off** (Sony headsets with a wearing sensor): what plays on the headset pauses when you take it off and resumes when you put it back, only what Orbit paused, and it never starts music; in a Listen together group it pauses nothing, the others keep playing. It keeps one control connection open ([more](docs/GUIDE.md#pause-when-you-take-the-headset-off)).
- **How long a conversation lasts** (Sony): *Short*, *Standard*, *Long* or *Never*, right in the headset's card ([more](docs/GUIDE.md#how-long-a-conversation-lasts)).
- **Zoom and keys**: scroll over the sky to make the devices and this computer bigger or smaller (over a volume the wheel still moves the volume); <kbd>S</kbd> scans, <kbd>B</kbd> switches Bluetooth, <kbd>H</kbd> opens the hidden list, <kbd>Esc</kbd> puts a dragged device back, and <kbd>?</kbd> unfolds every key and gesture from the line at the bottom left ([more](docs/GUIDE.md#keys-and-zoom)).
- **First steps**: on a first launch three bubbles show the main gestures once, and an arrow over a device shows which way to drag it ([more](docs/GUIDE.md#first-steps)).
- **Switch Bluetooth from the sky**: hold this computer's core for half a second, or turn the connected ring like a radio knob from ON to OFF. Going off, the devices spiral into the core and the paired ones wait as dashed grey ghosts; coming back, they burst out to their places ([more](docs/GUIDE.md#bluetooth-is-off)).
- **Hide what you never use**: drop a device into the black hole (its *Hidden · N* always shows; point at it to see their icons orbit in its disk), or hide outputs from the group menu with an eye (or <kbd>H</kbd>) or by dragging a row onto the black hole ([more](docs/GUIDE.md#hiding-devices-the-black-hole)).
- **Scan while you look**: a view scans for as long as it is open, sending out a sphere of waves that lights up each device it reaches (with a soft ping when *Sounds* are on); the **Scan** chip counts the new devices found and stops the scan on a click, and a device found flies in like a comet with a "new" dot for 10 s ([more](docs/GUIDE.md#the-orbit)).
- **28 device icons** matched by name, or your own pictures.
- **A living scene**: twinkling stars, breathing nebulae, a halo around this computer, battery arcs that fill when the view opens, and a mini-orbit of the connected devices in the bar pill. The sky moves only while you look at it and stands still with *Reduce motion*; there is no new setting ([more](docs/GUIDE.md#the-orbit)).
- **At a glance**: the Control Center tile reads *WH-1000XM6 · 72% · ANC*, the bar pill shows the lowest battery and a middle click changes the noise-control mode. A small desktop widget turns into a still watch face, and a narrow view into a plain list with a connect button per device ([more](docs/GUIDE.md#widgets)).
- **Light and dark themes**; the sky always stays night.
- **Screen readers**: every device, the core, the black hole and the card's buttons have a name and a role; the drawn layers are skipped ([more](docs/GUIDE.md#screen-readers)).
- **Lightweight and private**: no frames drawn at rest, no telemetry, no network access, nothing leaves your machine.

## Usage

| Gesture | Result |
| --- | --- |
| Put new headphones in pairing mode, the orbit open | A *Connect* card in the view offers them |
| Drag a device inside the inner ring | Pair and connect |
| Drag a connected device outward | Disconnect (a device of a listening group only leaves the group) |
| Click a device | Open its detail card |
| Hold the press 500 ms on a device, a wired output of a group or the dotted *ghost planet* | Same as a right click (its menu; for the ghost planet, turn it down): a ring fills while you hold, moving past 5 px picks the device up instead; it works with touch ([more](docs/GUIDE.md#long-press)) |
| Scroll over a half circle, its icon or its percentage, or drag a moon | That level: the device's or this PC's, with smart steps ([more](docs/GUIDE.md#the-two-volumes)) |
| Click the planet of an open audio device | Mute or unmute |
| Drag a connected audio device onto another (or onto any device already in the group) | Listen together: the same sound on both, up to 4 outputs ([more](docs/GUIDE.md#listen-together)) |
| Tap the group's icons, or click a member of the group | The volume radar: that level big in the middle, the others around it, with *Disconnect*, *Remove from group*, *Hide*, *Details* ([more](docs/GUIDE.md#the-volume-radar)) |
| Right-click a connected output, **Create a group…** | A checklist of the wired and Bluetooth outputs to listen together, the one you clicked already ticked ([more](docs/GUIDE.md#create-a-group-from-the-menu)) |
| In **Create a group…**: the eye of a row (or <kbd>H</kbd>), or drag a row onto the black hole | Hide that output; the *Hidden* section at the bottom brings it back; it opens by itself the first time ([more](docs/GUIDE.md#hiding-devices-the-black-hole)) |
| Click the dotted *ghost planet* on the ring (right-click it, or its ✕, to turn it down) | Start the suggested group, or refuse it until the shell restarts ([more](docs/GUIDE.md#suggested-groups)) |
| Drag along the gauge around the center planet, click its track, or scroll over it or over the planet | The group's general volume, the gaps between outputs kept; the speaker at its start mutes ([more](docs/GUIDE.md#the-volume-at-the-center)) |
| Scroll over an output orbiting the center | That output's own volume |
| Right-click a wired output of the group (the rounded square) | Menu: leave or stop listening together, hide ([more](docs/GUIDE.md#wired-outputs-in-the-group)) |
| Drag a wired output of the group outward | It leaves the group when you let go; a plain click opens its menu ([more](docs/GUIDE.md#pull-a-wired-output-out-of-the-group)) |
| Scroll over a wired output of the group | Its own level; over a wired source, the group's general level ([more](docs/GUIDE.md#wired-outputs-in-the-group)) |
| Click this computer (the sun around the group), or the group | This computer's view, or the group's view; a click in the empty sky steps one view back ([more](docs/GUIDE.md#the-source-at-the-center)) |
| Right-click a device | Menu: connect, noise-control modes, leave or stop listening together, hide, forget |
| Forget a device (unpair) | Right-click → **Forget**, click again to confirm; or the 🗑 button of its detail card |
| Drag a device into the black hole | Hide it (it stays connected) |
| Click the black hole | List hidden devices, **Show** brings one back |
| Click the **Scan** chip | Stop the scan (a view scans for as long as it is open), or scan again; a click on the center scans again too |
| Scroll over the sky | Zoom the devices and the center in or out (not saved) ([more](docs/GUIDE.md#keys-and-zoom)) |
| <kbd>S</kbd>, <kbd>B</kbd>, <kbd>H</kbd>, <kbd>?</kbd> | Scan, Bluetooth on or off, hidden list, the keys and gestures ([more](docs/GUIDE.md#keys-and-zoom)) |
| <kbd>Esc</kbd> | Step back: menu, hidden list, detail card; during a drag, put the device back |

In the **Control Center**, the tile icon turns Bluetooth on or off and the arrow expands the orbit. In the **bar**, left click opens the orbit, right click turns Bluetooth on or off, middle click moves the headset to its next noise-control mode.

📖 Everything else (detail card, renaming, earbuds, noise control and supported models, charging data, custom icons) is in the **[user guide](docs/GUIDE.md)**.

## Settings

**Settings → Plugins → Orbit Bluetooth**, a search field on top and the categories down the left (Getting started, Orbit, Look, Scanning, Headphones, Battery, Volume, Sounds, Desktop, Audio details, Reset & help), one open at a time, a live mini-orbit on top of *Orbit* and *Look*, the rare settings of a page folded under *Advanced*, and a *Reset this page* button at the bottom of each. Type to filter the page in place (names, help lines and synonyms, a typo is forgiven); **Esc** gives the page back, **Ctrl+F** or **/** goes to the field, **Enter** opens the best match and lights it. A setting with a real battery cost carries a pill under it (*High battery use*, *Some battery use* or *Light on battery*) and one line saying why; options marked ⚡ below are the ones that have one.

| Section | Setting | Default |
| --- | --- | --- |
| Orbit | Devices in orbit | 8 |
| | Always show names | On |
| | Battery under the name | On |
| | Noise control under the name | On |
| | Codec under the name | Off |
| | Show unnamed devices (MAC address only) | Off |
| | Quick disconnect button (× on hover) | Off |
| | Center device | Automatic |
| | The listening source takes the center (Listen together) | On |
| | Wired delay (nudges the wait that lines wired outputs up with Bluetooth ones, −100 to +100 ms) | 0 ms |
| | Learn my groups (remember which outputs you listen to together, as short hashes, to suggest your usual group, [more](docs/GUIDE.md#learn-my-groups)) | On |
| | Forget what Orbit learned (erases it, [more](docs/GUIDE.md#forget-what-orbit-learned)) | |
| Scanning | Scan automatically (for as long as a view is open) ⚡ | On |
| | Offer new devices (a *Connect* card in the view) | On |
| Headphones | Noise control | On |
| | Turn off conversation awareness on disconnect | On |
| | Pause when you take the headset off (Sony with a wearing sensor; keeps a control connection open, [more](docs/GUIDE.md#pause-when-you-take-the-headset-off)) | On |
| | Engine: *On demand* or *Always connected* ⚡ | On demand |
| Battery | Low battery warning: Off, 10, 15, 20 or 30 % (a silent notification, once per discharge, [more](docs/GUIDE.md#notifications)) | 15 % |
| | Connection popups (silent) | On |
| | Turn Bluetooth off when unused (nothing connected; a scan or a pairing holds it back; never turned back on by Orbit) / after | On / 5 min (1 to 60) |
| | Battery history: the last 7 days of each device ([more](docs/GUIDE.md#battery-history)) | — |
| Volume | Separate PC volume (the device's level and this PC's, [more](docs/GUIDE.md#separate-pc-volume)) | On |
| | Steps: *Smart* or *Fixed* ([more](docs/GUIDE.md#smart-volume-steps)) / Speed-up / Step | Smart / Balanced / 5 % |
| | Volume keys: *Use smart steps* or *Give back to DMS* (niri, [more](docs/GUIDE.md#volume-keys)) | DMS's |
| | Volume keys with a group: *Follow the last change*, *Always the group volume* or *Always the last single device* ([more](docs/GUIDE.md#volume-keys-with-a-group)) | Follow the last change |
| | Visualizer: Points, Rays, Waves or None / motion: Smooth or Light | Points / Smooth |
| Audio details | Audio details: per fact (connection, profile, codec, bit rate, sample rate, bit depth, channels, latency, quantum, resampling), on the line / when unfolded ([more](docs/GUIDE.md#what-really-plays)) | Line: connection, codec, sample rate, bit depth; unfolded: all |
| Sounds | Sounds (short cues) / their volume | Off / 60 % |
| Desktop | Displays | All |
| | Veil opacity | 72 % |
| | Ambient motion ⚡ | Off |
| Look | Black hole: realistic or tesseract | Black hole |
| | Charging beam: Pulse, Filament, Chain or Horizon | Filament |
| | Shooting stars | On |
| | Stars: Low, Normal or High | Normal |
| | Custom images folder | — |
| Reset & help | Report a problem: *Copy report* (anonymous, [more](docs/GUIDE.md#report-a-problem)) | — |

## Command line and keybindings

```sh
dms ipc call orbitBluetooth anc nc       # nc, ambient, off or adaptive (first supported headset)
dms ipc call orbitBluetooth ancCycle     # next noise-control mode
dms ipc call orbitBluetooth ancStatus    # current noise-control state (JSON)
dms ipc call orbitBluetooth chatEnds standard  # how long a conversation lasts: short, standard, long or never (Sony)
dms ipc call orbitBluetooth wearStatus   # worn or removed, and what is held paused (Sony)
dms ipc call orbitBluetooth beamStyle pulse     # try a charging beam style until restart: pulse, filament, chain, horizon or reset (not saved)
dms ipc call orbitBluetooth hidden       # list hidden devices
dms ipc call orbitBluetooth unhideAll    # bring every hidden device back
dms ipc call orbitBluetooth volume up    # up or down, with smart steps
dms ipc call orbitBluetooth deviceVolume 40  # the device's own level: up, down or 0-100
dms ipc call orbitBluetooth pcVolume -- -10  # this PC's level for it (a negative step needs --)
dms ipc call orbitBluetooth togetherVolume 40  # the group's general volume (the ring at the center): up, down, 0-100 or +N / -N
dms ipc call orbitBluetooth volumeKeys on    # on, off or status: your volume keys use smart steps
dms ipc call orbitBluetooth together "AA:BB:CC:DD:EE:01 AA:BB:CC:DD:EE:02"  # listen together: 2 to 4 addresses, one quoted argument
dms ipc call orbitBluetooth togetherAdd AA:BB:CC:DD:EE:03     # add one more output to the group
dms ipc call orbitBluetooth togetherRemove AA:BB:CC:DD:EE:03  # take one out (the group ends below two)
dms ipc call orbitBluetooth togetherDelay AA:BB:CC:DD:EE:02 120  # hold one output back, 0 to 1000 ms, this session only
dms ipc call orbitBluetooth togetherStatus   # who listens together (JSON, with each member's latency)
dms ipc call orbitBluetooth disconnectIn AA:BB:CC:DD:EE:01 30  # disconnect this device in 30 minutes (1 to 1440)
dms ipc call orbitBluetooth cancelDisconnect AA:BB:CC:DD:EE:01  # drop that pending delay
dms ipc call orbitBluetooth togetherOutputs  # the wired outputs Listen together can take (JSON)
dms ipc call orbitBluetooth wiredDelay up    # nudge the wired outputs' wait: up, down, +10, -10, 20, reset or status
dms ipc call orbitBluetooth separate         # end listening together
dms ipc call orbitBluetooth diagnostics      # the anonymous report: the first call starts it, run it again 2 s later (or sh scripts/diagnose.sh)
```

In a device's menu: <kbd>↑</kbd> / <kbd>↓</kbd> move the highlight, <kbd>Enter</kbd> or <kbd>Space</kbd> choose, <kbd>Esc</kbd> closes.

In the group chooser (*Create a group…*): <kbd>↑</kbd> / <kbd>↓</kbd>, <kbd>Space</kbd>, <kbd>Enter</kbd> and <kbd>Esc</kbd>, and <kbd>H</kbd> hides or brings back the output under the cursor (<kbd>→</kbd> and <kbd>←</kbd> open and fold its *Hidden* section).

Bind the commands in your compositor, for example in niri: `Mod+N { spawn "dms" "ipc" "call" "orbitBluetooth" "ancCycle"; }`, or in Hyprland: `bind = SUPER, N, exec, dms ipc call orbitBluetooth ancCycle`.

## Troubleshooting

| Problem | Solution |
| --- | --- |
| Something else does not work | *Settings → Reset & help → Copy report*, then paste it in a [bug report](https://github.com/lung595/orbitBluetooth/issues/new?template=bug.yml); see [Report a problem](docs/GUIDE.md#report-a-problem) |
| Nothing changed after installing | Add one of its widgets, see [Add a widget](#3-add-a-widget) |
| Earbuds disconnect after a few seconds | Accept the pairing code dialog once |
| Something did not work | A short note says why; **Why?** opens the matching section of the guide, and a connection that failed has **Retry** |
| Bluetooth is off and **Turn on** does nothing | Airplane mode or a hardware switch blocks it: `rfkill unblock bluetooth`, see [Bluetooth is off](docs/GUIDE.md#bluetooth-is-off) |
| No devices appear while scanning | Put the device in pairing mode; turn on **Show unnamed devices** |
| A device charges but shows no lightning | Wait for its first level increase: the estimate starts then |
| The sound cuts or loses quality with two devices playing | They share one Bluetooth radio: a short note says so once; a second Bluetooth adapter gives each its own, see [Two outputs, one radio](docs/GUIDE.md#two-outputs-one-radio) |
| Noise control does not appear | Headset must be paired and supported, Python 3 installed; reopen the card |
| Music does not pause when I take the Sony headset off | `dms ipc call orbitBluetooth wearStatus` says why; the Sony app on a phone may hold the headset's control connection, see [Pause when you take the headset off](docs/GUIDE.md#pause-when-you-take-the-headset-off) |
| A device vanished | It is in the black hole: click it, or `dms ipc call orbitBluetooth unhideAll` |
| A device is hidden behind the group at the center | The group is always in front of this computer's devices: it comes out again on its next turn round (with *Reduce motion*, when nothing turns, it can stay behind); click this computer to see everything, see [Limits](docs/GUIDE.md#limits) |
| An output is missing from *Create a group…* | You may have hidden it: open the *Hidden* section at the bottom of the list (or click the black hole, **Show**), see [Hiding devices](docs/GUIDE.md#hiding-devices-the-black-hole) |
| The suggested group is not the one I use | It needs all its members connected or plugged in and not hidden; turn one down and the next best comes, or **Forget what Orbit learned** to start afresh, see [Learn my groups](docs/GUIDE.md#learn-my-groups) |
| Settings or widgets of Orbit left after removing it while DMS was not running | Install it again, then remove it from DMS while it runs: it cleans up after itself, see [Uninstalling](docs/GUIDE.md#uninstalling) |
| Volume keys still use smart steps after removing Orbit while DMS was not running | They still work (they fall back to DMS); give them back: `dms keybinds set niri XF86AudioRaiseVolume "spawn dms ipc call audio increment 3" --allow-when-locked`, same with `XF86AudioLowerVolume` and `decrement`, see [Volume keys](docs/GUIDE.md#volume-keys) |
| DMS's volume OSD stays off | An older Orbit held that switch off while DMS saved its settings: turn **Volume** back on in DMS's *Settings → On-screen Displays* |
| DMS's volume sound stays off | An older Orbit (1.x, *Orbit's tick only*) held that switch off while DMS saved its settings: turn **Volume Changed** back on in DMS's *Settings → Sounds* |
| Listen together refuses a device | A short note says why (not connected or not plugged in, no sound output yet, on a call profile, four already) and **Why?** opens [Listen together](docs/GUIDE.md#listen-together) |
| An output orbiting the center ignores the wheel | It has no volume of its own (it follows this PC's level): a note says so, turn the gauge around the center, see [The volume at the center](docs/GUIDE.md#the-volume-at-the-center) |
| The outputs of Listen together are not in sync | Orbit lines them up by itself from the delay PipeWire reports; if an output reports none, a note says so: hold the early one back with `togetherDelay`, see [Limits](docs/GUIDE.md#limits) |
| *Create a group…* is not in the menu | The device must be connected and play sound; a headset gets it a moment after it connects, see [Create a group from the menu](docs/GUIDE.md#create-a-group-from-the-menu) |
| The list says *No other output yet*, or a wired output is missing from it | Connect another Bluetooth output, or plug in the wired one and let it show in your sound settings, then open the list again: it is read when it opens, see [Wired outputs](docs/GUIDE.md#wired-outputs) |
| A wired output and a Bluetooth one are not heard together | Nudge **Wired delay** in the settings, see [Wired delay](docs/GUIDE.md#wired-delay) |
| Time to full looks off | Some headsets report in 10 % steps; it improves over time |

Some Sony headsets do not report charging, or drop Bluetooth while charging: this is a hardware limit.

## Privacy

- **Safe pairing.** A new device is only trusted once Orbit has checked it is what it looks like; headphones that can also send key presses (for their buttons) are paired only if you say so. [More](docs/GUIDE.md#pairing-safety)
- **No telemetry.** Connection times stay in memory; the battery history is the only file Orbit writes, with salted hashes and levels but no name or address ([more](docs/GUIDE.md#privacy)); settings, the hidden list (Bluetooth devices and wired outputs: an address or node name and the name it had, at most 64), whether its section is left open or folded and the learned groups are stored by DMS with Orbit's own settings.
- **Noise control**: a small helper talks to your headset over a local Bluetooth socket, only while needed. With **Pause when you take the headset off** on, that connection stays open while a Sony headset with a wearing sensor is connected; Orbit pauses and resumes your players through MPRIS on the local D-Bus, keeps nothing and sends nothing; to the headset it sends one message when the connection opens, the request to log its wearing events.
- **Two volumes**: talk to the local sound server (PipeWire) only; the picture of the sound is read locally with `cava` or with PipeWire's own peak meter.
- **Listen together**: one small local sound process (`pipewire` running PipeWire's own loopback module) per output beyond the first, only while a group listens; it talks to PipeWire only, saves no session, no device list and no address (what it learns is the next line), logs nothing, and ends with the shell. Wired outputs are listed with `pactl list sinks` only when something asks (the *Create a group…* list, the suggested group) and kept in memory; a wired member's name is kept in memory for the session, and the groups you turn down are remembered in memory only, until the shell ends. The **Wired delay** nudge is one number in Orbit's own settings. Nothing is sent. [More](docs/GUIDE.md#listen-together)
- **Learned groups**: with **Learn my groups** on (default), Orbit keeps in its own settings, for at most 8 groups, only short hashes of the outputs you listened to together (no name, no address), how many times and the day of the last time; it never leaves your computer, **Forget what Orbit learned** or switching it off erases it at once, and uninstalling Orbit erases it with the rest. [More](docs/GUIDE.md#learn-my-groups)
- **New devices**: with **Offer new devices** on (default), Orbit keeps in DMS's state file for Orbit, for at most 64 headphones, earbuds or speakers it offered, only a short hash of each (no name, no address), the days it was seen, how many times you closed its card and until when it stays quiet, so a card you waved away does not come back every day; a device unseen for 90 days is forgotten, and uninstalling Orbit erases it with the rest. [More](docs/GUIDE.md#new-devices)
- **Audio details**: read from PipeWire (`pactl list sinks`) while the card shows, only if a fact is chosen; kept in memory, dropped when it closes. Latency and bit rate also read the graph once through WirePlumber's `wpexec` (a fixed, read-only script shipped with Orbit, `graph/orbit_graph.lua`), and the quantum once with `pw-top` (about 2 s) if pipewire-utils is installed, only while the details are unfolded (or the fact is on the line). Reading them writes nothing.
- **Codec and ring**: a headset's codec changes only when you click one on its card (`pactl set-card-profile`, which WirePlumber remembers for that headset; *Auto* gives the choice back). The bell plays a sound shipped with Orbit through `pw-play`, to the headset only.
- **First steps**: which first-use tips you have seen (one number) is kept in DMS's state file for Orbit; uninstalling Orbit erases it.
- **Favourites**: the starred devices' addresses (at most 64) are kept with Orbit's own settings; the star also sets BlueZ's *Trusted* flag.
- **Volume keys**: only when you choose *Use smart steps* does Orbit ask DMS (`dms keybinds`) to bind them to itself (never your own shortcut); *Give back to DMS* and uninstalling Orbit put DMS's exact line back. [More](docs/GUIDE.md#volume-keys)
- **The anonymous report** (*Settings → Reset & help → Copy report*, `dms ipc call orbitBluetooth diagnostics`, `scripts/diagnose.sh`) holds versions, states and codes only; the last 200 events live in memory and vanish with the shell. It is built only when you ask, goes to your clipboard (marked sensitive with `wl-copy`, so DMS's history does not keep it) or your terminal, and is never sent anywhere: you read it, then paste it yourself. [More](docs/GUIDE.md#report-a-problem)
- **Guide links**: the GitHub mark, or **Why?** on a note, opens the guide in your browser only when you click it; Orbit itself makes no request.
- **No network access at all.** Orbit talks to BlueZ, PipeWire and your headset over local sockets only.

- **Uninstalling leaves nothing.** When you remove Orbit from DMS, it erases what DMS keeps for it (its settings, its bar, Control Center and desktop widgets), its cache folder and the link its sound processes read their settings through (`$XDG_RUNTIME_DIR/orbit-loopback.conf`, which holds no data and goes at logout anyway), and your sound goes back exactly as before. [More](docs/GUIDE.md#uninstalling)

Details in the [user guide](docs/GUIDE.md#privacy).

## Documentation

| File | Content |
| --- | --- |
| [docs/GUIDE.md](docs/GUIDE.md) | Full user guide |
| [CHANGELOG.md](CHANGELOG.md) | What changed in each version |
| [ROADMAP.md](ROADMAP.md) | Ideas for the future |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Architecture, tests and release process, for anyone working on the code |

## Credits

Noise-control protocols were reimplemented from the public notes of Gadgetbridge, SonyHeadphonesClient, XMDeck, LibrePods, MagicPodsCore, GalaxyBudsClient, based-connect, bosectl, OpenSCQ30, OpenFreebuds, EarA-linux, earctl and cmfctl (no code copied). The Sony wearing sensor and the length of a conversation come from [mos9527](https://github.com/mos9527)'s MIT-licensed [SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient), and the wearing sequence on the WH-1000XM6 was confirmed there by [phedoreanu](https://github.com/phedoreanu) (pull request [#63](https://github.com/mos9527/SonyHeadphonesClient/pull/63)): thank you both. Loopbacks (the PC-level filter, the wired filter, the Listen together copies) run PipeWire's own module-loopback in the stock `pipewire` binary, the way `pw-loopback` does, and Orbit's filters carry one link group on both ends, so that WirePlumber takes them as one filter and routes it as its smart-filter rules describe; the graph is read with a small script on WirePlumber's Lua API (`wpexec`), in the shape of `pw-dump`'s JSON; all are reimplemented from their public documentation (no code copied): thank you to the PipeWire and WirePlumber developers. The *Connect* card for a new device is inspired by the nearby-device cards of Google Fast Pair and Apple's AirPods setup (the idea only: Orbit uses plain BlueZ discovery, no vendor protocol). Built on [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) and [Quickshell](https://quickshell.org).

## License

[MIT](LICENSE) © lung595
