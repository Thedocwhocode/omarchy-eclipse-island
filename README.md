# Eclipse Island

A Dynamic Island for the [Omarchy](https://omarchy.org) bar (Quattro / omarchy-shell), in a dark blood-red
"Eclipse" look. At rest it shows the clock and the weather. When something is happening it becomes a live
activity, and when you open it you get a control center for the whole top bar plus a local music player.

![Eclipse Island](preview.png)

The motion engine is a QML port of the ideas in [islandcn](https://islandcn.dev): the same presentations
(idle, compact, split, expanded), priorities, groups, 6-second alerts and the spring timings from its public
docs. No islandcn code is used (islandcn is React, the Omarchy bar is Quickshell).

## Features

| State | What you see |
|---|---|
| Idle | Clock, weather, and small gold badges for whatever is on (stay awake, passwordless sudo, night light, update available, running AI agents) |
| Compact / split | A live activity; with two at once, the lower-priority one becomes a capsule on the right |
| Expanded, **Now** tab | Details and actions of the current activity |
| Expanded, **Controls** tab | World clock, weather, and buttons: record screen, reminder, silence notifications, stay awake / allow lock, passwordless sudo, night light, update, lock |
| Expanded, **Music** tab | Plays the files in your Music folder through mpv: track list, shuffle, previous, play/pause, next, stop, open folder, rescan |

Every activity comes from a real source:

| Activity | Source |
|---|---|
| Music | MPRIS (any player; the Music tab's mpv shows up here too) |
| Screen recording | `omarchy-capture-screenrecording` pid file |
| Reminders | `omarchy-reminder show --json` |
| WhatsApp Web (incl. calls) | the shell's `~/.local/state/omarchy/notifications/live.json`, matched by `whatsappMatch` |
| Dictation | Superwhisper tray item (optional) |
| System update | the `omarchy-update` lock |
| Other notifications | same file, only with `mirrorNotifications: true` |
| Volume | Pipewire, only with `volumeOsd: true` (Omarchy's OSD already shows it) |

## Requirements

- Omarchy with the Quattro shell (`omarchy-shell`)
- For the Music tab: `mpv`, `mpv-mpris`, `socat` (`omarchy pkg add mpv mpv-mpris socat`)
- For the weather: `curl` (installed by default)
- Optional: Superwhisper, for the dictation activity

## Install

```bash
omarchy plugin add https://github.com/Thedocwhocode/omarchy-eclipse-island --enable
```

The island is meant to sit dead centre, in place of the clock (it shows the clock itself). To put it there:

```bash
omarchy bar move io.github.thedocwhocode.eclipse-island --section center --index 0
```

Then, if you like, remove `omarchy.clock` from the `center` section of `~/.config/omarchy/shell.json`.
The island also covers what `omarchy.indicators`, `omarchy.elsewhen`, `omarchy.weather` and
`omarchy.system-update` show, so you can remove those too. The plugin never edits your config itself.

## Remove

```bash
omarchy plugin remove io.github.thedocwhocode.eclipse-island
omarchy bar put omarchy.clock --section center   # bring the clock back if you removed it
```

Optional leftovers: `~/.config/eclipse-island/` (your icon overrides, if any).

## Use

- **Hover** opens it, and it stays open while the pointer is over it. It closes 0.9 s after you leave.
- **Click** pins it open (gold border). Close it with the **×**, by clicking the background again, or with a middle click.
- **Tabs** at the top: Now · Controls · Music.
- **Buttons** flash gold when pressed. Toggles switch immediately and then confirm with the real state.
- **Right click** at rest switches between the two clock formats.

IPC, handy for keybindings:

```bash
omarchy-shell eclipse-island expand|collapse|toggle|state|activities
omarchy-shell eclipse-island show center|music|activity
omarchy-shell eclipse-island music play|pause|next|prev|stop|shuffle
```

## Settings

In `~/.config/omarchy/shell.json`, on the island's bar entry:

```json
{
  "id": "io.github.thedocwhocode.eclipse-island",
  "clockFormat": "dddd HH:mm",
  "clockFormatAlt": "d MMMM 'W'ww yyyy",
  "cities": [
    { "name": "London", "zone": "Europe/London" },
    { "name": "Tokyo", "zone": "Asia/Tokyo" }
  ],
  "expandOnHover": true,
  "sounds": false,
  "whatsappMatch": "whatsapp",
  "mirrorNotifications": false,
  "volumeOsd": false,
  "agents": true
}
```

- `cities`: world clock, up to 6.
- `sounds`: plays the current theme's `sounds/notification.opus` (if it exists) on alerts.
- `agents`: counts running `claude`, `codex` and `agy` processes.

### Your own icons

Any icon can be replaced by putting a white (`#ffffff`) on transparent, 24×24 SVG with the same name in
`~/.config/eclipse-island/icons/` (for example `sigil.svg`, `egg.svg`, `note.svg`). The full list of
names is in `assets/icons/`.

### Bar icons (optional extra)

`extras/reskin-bar.py` gives your own clones of the bar widgets (menu, network, bluetooth, audio, monitor,
tailscale, agents) the same icon set. It only touches clones you created with `omarchy plugin clone`,
never runs automatically, and explains how to undo in its header.

## What it does on your system

- Reads, locally: the shell's notification state files, `omarchy-reminder`, the screen-recording pid file,
  the update lock, the stay-awake state file, `omarchy-toggle-nightlight --status`,
  `omarchy-sudo-passwordless --active`, and the process list (to count AI agents). A small probe script
  (`bin/island-probe`) samples these every 2 seconds.
- Runs, only when you press a button: `omarchy-capture-screenrecording`, `omarchy-menu`, `omarchy-reminder`,
  `omarchy-shell notifications toggleDnd`, `omarchy-toggle-idle`, `omarchy-toggle-nightlight`,
  `omarchy-sudo-passwordless` (enabling opens it in a terminal so you confirm with your password),
  `omarchy-update` (in a terminal), `omarchy-system-lock`, `omarchy-launch-or-focus-webapp` (WhatsApp),
  `mpv` and `xdg-open`.
- Network: only the weather. It uses the same source as Omarchy's weather widget (`wttr.in`, for the place
  from `omarchy-weather-location`), every 30 minutes, with a 10 s timeout and a 400 KB limit.
- Notification text is always rendered as plain text.
- Music started from the island belongs to the shell process, so restarting the shell stops it.

## Development

The shell's hot reload doesn't re-read files in subfolders. After editing, run `tools/dev-reload`, which
restarts the shell and prints the island's warnings.

- Icons: `python3 tools/gen-icons.py` regenerates `assets/icons/`.
- Engine tests:

  ```bash
  QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qml tests/engine_test.qml
  ```

## Credits

- Motion model and spring numbers from the [islandcn](https://islandcn.dev) docs.
- Icons, the corona animation (made in EffectCraft) and the dithered eclipse texture are original to this
  project.

## License

[MIT](LICENSE)

---

### Em português

Dynamic Island para a barra do Omarchy. Para instalar, use
`omarchy plugin add https://github.com/Thedocwhocode/omarchy-eclipse-island --enable` e depois
`omarchy bar move io.github.thedocwhocode.eclipse-island --section center --index 0`. A interface segue o
idioma do Omarchy (português e inglês incluídos).
