#!/usr/bin/env python3
"""Optional: give your own clones of the bar widgets the Eclipse Island icons.

This never runs by itself and never clones anything for you. It only edits
clones you already made with `omarchy plugin clone`, which live in your own
config (~/.config/omarchy/plugins/<user>.<widget>):

    omarchy plugin clone omarchy.menu
    omarchy plugin clone omarchy.network
    omarchy plugin clone omarchy.bluetooth
    omarchy plugin clone omarchy.audio
    omarchy plugin clone omarchy.monitor
    omarchy plugin clone omarchy.tailscale
    omarchy plugin clone omarchy.agents
    python3 ~/.config/omarchy/plugins/io.github.thedocwhocode.eclipse-island/extras/reskin-bar.py

Each clone's text glyph is replaced by an iconComponent that draws the
matching Eclipse icon for the same state. Patched files are marked and skipped
on a second run. To undo, remove the clone (`omarchy plugin remove <user>.<widget>`)
and clone it again, or switch the bar back to the built-in `omarchy.<widget>`.

After running it, restart the shell: `omarchy restart shell`.
"""
from pathlib import Path
import getpass
import re
import sys

PLUGINS = Path.home() / ".config/omarchy/plugins"
ISLAND_DIR = Path(__file__).resolve().parent.parent.name  # the installed plugin folder (its id)
MARK = "// eclipse-island-reskin"
IMPORT = f'import "../{ISLAND_DIR}/ui" as Eclipse {MARK}'
COLOR = "button.active && button.useActiveColor ? button.activeColor : button.foreground"


def component(name_expr, cond=None):
    comp = ("iconComponent: Component { Eclipse.Icon { name: " + name_expr +
            "; size: button.iconSize; color: " + COLOR + " } }")
    if cond:
        comp = comp.replace(
            "iconComponent: Component",
            "iconComponent: (" + cond + ") ? eclipseIcon : null\n    property Component eclipseIcon: Component", 1)
    return comp


# widget -> (file inside the clone, glyph pattern, replacement)
PATCHES = {
    "menu": ("BarWidget.qml", r'text: "\\ue900"', component('"menu"')),
    "network": ("Panel.qml", r"text: root\.icon\n", component(
        '(root.kind === "wifi" ? (root.signalStrength >= 75 ? "wifi-3" : root.signalStrength >= 50 ? "wifi-2" '
        ': root.signalStrength >= 25 ? "wifi-1" : "wifi-0") : root.kind === "ethernet" ? "ethernet" : "wifi-off")') + "\n"),
    "bluetooth": ("Panel.qml", r"text: root\.icon\n", component(
        '(root.adapter && root.adapter.enabled ? "bluetooth" : "bluetooth-off")', 'root.icon !== ""') + "\n"),
    "audio": ("Panel.qml", r"text: root\.outputIcon\(\)", component(
        '(root.outputMuted || root.outputVolume <= 0 ? "volume-mute" : root.outputVolume >= 0.67 ? "volume-3" '
        ': root.outputVolume >= 0.34 ? "volume-2" : "volume-1")', 'root.outputIcon() !== ""')),
    "monitor": ("Panel.qml", r'text: Quickshell\.screens\.length > 1 \? "[^"]*" : "[^"]*"', component('"monitor"')),
    "agents": ("Panel.qml", r'text: "󱚣"', component('"agents"')),
    "tailscale": ("Panel.qml", None, None),
}


def patch_tailscale(text):
    start = text.index("    iconComponent: Component {\n      Item {\n        TailscaleIcon {")
    end = text.index("    onPressed:", start)
    new = ("    iconComponent: Component { Eclipse.Icon { name: \"tailscale\"; size: button.iconSize\n"
           "      color: tailscale.needsLogin ? root.urgent : root.barIconColor\n"
           "      opacity: !tailscale.active && !tailscale.needsLogin ? 0.45 : 1 } }\n")
    return text[:start] + new + text[end:]


def add_import(text):
    lines = text.split("\n")
    last = max(i for i, l in enumerate(lines) if l.startswith("import "))
    lines.insert(last + 1, IMPORT)
    return "\n".join(lines)


def main():
    user = getpass.getuser()
    missing = []
    for widget, (rel, pattern, repl) in PATCHES.items():
        clone = PLUGINS / f"{user}.{widget}"
        f = clone / rel
        if not f.is_file():
            missing.append(widget)
            continue
        text = f.read_text()
        if MARK in text:
            print(f"already patched: {user}.{widget}")
            continue
        try:
            if pattern is None:
                text = patch_tailscale(text)
            else:
                text, n = re.subn(pattern, lambda m: repl, text, count=1)
                if n != 1:
                    raise ValueError("glyph line not found")
        except ValueError as e:
            print(f"skipped {user}.{widget}: {e} (the built-in widget changed; re-clone it)")
            continue
        f.write_text(add_import(text))
        print(f"patched: {user}.{widget}")
    if missing:
        print("\nNo clone found for: " + ", ".join(missing))
        print("Create them first (optional), e.g.: " + "; ".join(f"omarchy plugin clone omarchy.{w}" for w in missing))
    print("\nRestart the shell to apply: omarchy restart shell")
    return 0


if __name__ == "__main__":
    sys.exit(main())
