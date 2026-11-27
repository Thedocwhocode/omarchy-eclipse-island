#!/usr/bin/env python3
"""Gera os ícones do tema Eclipse da ilha e da barra (desenhos originais).

Cada ícone é monocromático branco sobre transparente, viewBox 24x24: a cor
vem do QML (máscara pintada com a cor da barra / accent), então o mesmo SVG
segue o tema. Variantes "-duo" levam a segunda cor (ouro/sangue) já embutida
para o mockup e para o expanded.

Uso: python3 tools/gen-icons.py  -> assets/icons/*.svg
"""
from pathlib import Path

W = "#ffffff"
SW = 1.8  # espessura padrão do traço

def stroke(d, w=SW, extra=""):
    return f'<path d="{d}" fill="none" stroke="{W}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'

def fill(d, extra=""):
    return f'<path d="{d}" fill="{W}" {extra}/>'

# Sigilo do Eclipse (desenho original): uma lâmina descendo pelo anel do eclipse.
SIGIL = (
    f'<circle cx="12" cy="9.4" r="5.2" fill="none" stroke="{W}" stroke-width="{SW}"/>'
    + stroke("M12 2.4 V18.2")
    + stroke("M9.2 15.2 H14.8", 1.6)
    + stroke("M10.8 18.2 L12 21.6 L13.2 18.2 Z", 1.4)
)

# Eclipse: anel com corona de raios curtos irregulares (o sol negro).
def eclipse(rays=True):
    s = f'<circle cx="12" cy="12" r="5.6" fill="none" stroke="{W}" stroke-width="{SW}"/>'
    if rays:
        import math
        lens = [2.6, 1.6, 2.2, 1.3, 2.8, 1.5, 2.0, 1.4, 2.5, 1.7, 2.1, 1.2]
        for i, L in enumerate(lens):
            a = math.radians(i * 30 - 90 + (6 if i % 2 else 0))
            r0 = 7.6
            x0, y0 = 12 + r0 * math.cos(a), 12 + r0 * math.sin(a)
            x1, y1 = 12 + (r0 + L) * math.cos(a), 12 + (r0 + L) * math.sin(a)
            s += stroke(f"M{x0:.2f} {y0:.2f} L{x1:.2f} {y1:.2f}", 1.3)
    return s

SKULL = (
    stroke("M5.2 11.2 C5.2 6.6 8.2 3.8 12 3.8 C15.8 3.8 18.8 6.6 18.8 11.2 C18.8 13.6 17.6 15 16.2 15.6 V18.2 C16.2 19.2 15.4 20 14.4 20 H9.6 C8.6 20 7.8 19.2 7.8 18.2 V15.6 C6.4 15 5.2 13.6 5.2 11.2 Z")
    + fill("M8.2 10.4 a1.9 2.1 0 1 0 3.8 0 a1.9 2.1 0 1 0 -3.8 0 Z")
    + fill("M12 10.4 a1.9 2.1 0 1 0 3.8 0 a1.9 2.1 0 1 0 -3.8 0 Z", 'transform="translate(0.2 0)"')
    + fill("M12 13.1 L13 15 H11 Z")
    + stroke("M10.4 17.2 V20 M13.6 17.2 V20", 1.3)
)

# Matadora de Dragões: lâmina larga e reta, guarda curta, cabo com pomo.
SWORD = (
    stroke("M12 2.6 L14 5 V15 H10 V5 Z", 1.6)
    + stroke("M7.6 15 H16.4", 2)
    + stroke("M12 15 V20.2", 2)
    + f'<circle cx="12" cy="21.2" r="1.1" fill="{W}"/>'
)

HOURGLASS = (
    stroke("M6.5 3.5 H17.5 M6.5 20.5 H17.5")
    + stroke("M7.8 3.5 C7.8 8 12 9.6 12 12 C12 14.4 7.8 16 7.8 20.5")
    + stroke("M16.2 3.5 C16.2 8 12 9.6 12 12 C12 14.4 16.2 16 16.2 20.5")
    + fill("M9.4 19.6 C10 17.6 11.2 16.8 12 16.4 C12.8 16.8 14 17.6 14.6 19.6 Z")
)

MIC = (
    stroke("M9.2 6.4 a2.8 2.8 0 0 1 5.6 0 V11.6 a2.8 2.8 0 0 1 -5.6 0 Z")
    + stroke("M6.2 11.2 a5.8 5.8 0 0 0 11.6 0")
    + stroke("M12 17 V20.6 M9 20.6 H15")
)

NOTE = (
    stroke("M9.4 17.4 V5.4 L18.4 3.6 V15.6")
    + stroke("M9.4 8.6 L18.4 6.8", 1.4)
    + fill("M9.4 17.4 a2.6 2.1 0 1 1 -5.2 0 a2.6 2.1 0 1 1 5.2 0 Z")
    + fill("M18.4 15.6 a2.6 2.1 0 1 1 -5.2 0 a2.6 2.1 0 1 1 5.2 0 Z")
)

# "Mobile": balão de fala com o fone dentro (WhatsApp sem a marca).
WHATSAPP = (
    stroke("M4.6 19.6 L5.8 15.8 A8 8 0 1 1 8.4 18.4 Z")
    + fill("M9.2 7.8 C9.6 7.4 10.2 7.5 10.4 8 L11 9.4 C11.1 9.8 11 10.1 10.7 10.4 L10.3 10.8 C10.8 11.9 11.9 13.1 13.2 13.7 L13.6 13.3 C13.9 13 14.2 12.9 14.6 13.1 L16 13.7 C16.5 13.9 16.6 14.5 16.2 14.9 L15.6 15.5 C14.8 16.3 13.4 16.2 12 15.4 C10.4 14.5 9 13.1 8.4 11.6 C7.9 10.2 8.2 8.8 9.2 7.8 Z")
)

PHONE = fill("M6.6 3.6 C7.2 3 8.2 3.2 8.6 3.9 L10 6.6 C10.3 7.2 10.1 7.9 9.6 8.3 L8.6 9.1 C9.6 11.3 11.4 13.4 13.8 14.6 L14.7 13.6 C15.2 13.1 15.9 13 16.5 13.3 L19.1 14.7 C19.8 15.1 20 16.1 19.4 16.7 L18.2 18 C17 19.2 15 19.4 12.8 18.4 C9.4 16.8 6.6 14 5.2 10.6 C4.2 8.4 4.4 6.2 5.6 4.8 Z")

UPDATE = (
    stroke("M19.2 10.2 A7.4 7.4 0 0 0 5.6 8.2")
    + stroke("M4.8 13.8 A7.4 7.4 0 0 0 18.4 15.8")
    + stroke("M19.6 5.4 V10.4 H14.6")
    + stroke("M4.4 18.6 V13.6 H9.4")
    + f'<circle cx="12" cy="12" r="2" fill="{W}"/>'
)

RECORD = f'<circle cx="12" cy="12" r="6.2" fill="{W}"/>'
DND = stroke("M17.6 15.4 A7 7 0 1 1 10.2 4.6 A5.6 5.6 0 0 0 17.6 15.4 Z")

# Ovo rachado (desenho original): agentes de IA "despertos".
EGG = (
    stroke("M12 3.4 C15.8 3.4 18.6 8.4 18.6 13.2 C18.6 17.6 15.6 20.6 12 20.6 C8.4 20.6 5.4 17.6 5.4 13.2 C5.4 8.4 8.2 3.4 12 3.4 Z")
    + stroke("M8.4 11.6 L10.6 13 L9.8 15 L12.4 16.6 L13.4 14.6 L15.6 15.6", 1.4)
)

# Rede sem fio em arcos de lâmina (níveis 0..3) e desconectado.
def wifi(level):
    arcs = [
        ("M8.2 14.6 A5.4 5.4 0 0 1 15.8 14.6", 1),
        ("M5.4 11.6 A9.4 9.4 0 0 1 18.6 11.6", 2),
        ("M2.6 8.6 A13.4 13.4 0 0 1 21.4 8.6", 3),
    ]
    s = fill("M12 20.2 L10.2 17.6 L12 15.8 L13.8 17.6 Z")
    for d, need in arcs:
        op = "1" if level >= need else "0.28"
        s += stroke(d, SW, f'opacity="{op}"')
    return s

WIFI_OFF = wifi(0) + stroke("M4 4 L20 20", 2)
ETHERNET = (
    stroke("M5 5 H19 V14 H15.6 V17 H8.4 V14 H5 Z")
    + stroke("M8.6 8 V10.6 M11 8 V10.6 M13.4 8 V10.6 M15.8 8 V10.6", 1.3)
)

BLUETOOTH = stroke("M7 7.6 L16.4 16.2 L12 20.2 V3.8 L16.4 7.8 L7 16.4")
BLUETOOTH_OFF = BLUETOOTH + stroke("M4.6 4.6 L19.4 19.4", 1.6, 'opacity="0.9"')

def volume(level):
    s = fill("M3.8 9.2 H7.2 L12 5 V19 L7.2 14.8 H3.8 Z")
    waves = [
        ("M15 9.4 A3.6 3.6 0 0 1 15 14.6", 1),
        ("M17.4 7 A7 7 0 0 1 17.4 17", 2),
        ("M19.8 4.6 A10.4 10.4 0 0 1 19.8 19.4", 3),
    ]
    for d, need in waves:
        op = "1" if level >= need else "0.25"
        s += stroke(d, 1.7, f'opacity="{op}"')
    return s

VOLUME_MUTE = fill("M3.8 9.2 H7.2 L12 5 V19 L7.2 14.8 H3.8 Z") + stroke("M15.2 9.2 L20.4 14.8 M20.4 9.2 L15.2 14.8")

MONITOR = (
    stroke("M3.4 4.6 H20.6 V15.4 H3.4 Z")
    + stroke("M9 19.6 H15 M12 15.4 V19.6")
    + eclipse(False).replace('r="5.6"', 'r="2.6"').replace('cy="12"', 'cy="10"')
)

TAILSCALE = "".join(
    f'<circle cx="{x}" cy="{y}" r="2" fill="{W}" opacity="{o}"/>'
    for (x, y, o) in [
        (5, 5, .3), (12, 5, .3), (19, 5, .3),
        (5, 12, 1), (12, 12, 1), (19, 12, 1),
        (5, 19, .3), (12, 19, 1), (19, 19, .3),
    ]
)

KEYBOARD = (
    stroke("M2.8 6.6 H21.2 V17.4 H2.8 Z")
    + "".join(f'<rect x="{x}" y="{y}" width="1.8" height="1.8" rx=".3" fill="{W}"/>'
              for y in (8.8, 11.6) for x in (5.4, 8.4, 11.1, 13.8, 16.8))
    + stroke("M7.6 15 H16.4", 1.6)
)


PLAY = fill("M8 5.2 L18.6 12 L8 18.8 Z")
PAUSE = fill("M7 5 H10.4 V19 H7 Z") + fill("M13.6 5 H17 V19 H13.6 Z")
PREV = fill("M18 5.6 V18.4 L9.6 12 Z") + fill("M6 5.6 H8.2 V18.4 H6 Z")
NEXT = fill("M6 5.6 V18.4 L14.4 12 Z") + fill("M15.8 5.6 H18 V18.4 H15.8 Z")
STOP = f'<rect x="6.4" y="6.4" width="11.2" height="11.2" rx="1.6" fill="{W}"/>'
CLOSE = stroke("M6.6 6.6 L17.4 17.4 M17.4 6.6 L6.6 17.4", 2)
OPEN = stroke("M13.6 4.6 H19.4 V10.4 M19.4 4.6 L11.4 12.6") + stroke("M17.4 14 V18.6 C17.4 19 17 19.4 16.6 19.4 H5.4 C5 19.4 4.6 19 4.6 18.6 V7.4 C4.6 7 5 6.6 5.4 6.6 H10")

KEY = (f'<circle cx="8" cy="12" r="3.6" fill="none" stroke="{W}" stroke-width="{SW}"/>'
       + stroke("M11.6 12 H20.4 M17.4 12 V15.2 M20 12 V14.4"))
EYE = (stroke("M2.8 12 C5.4 7.4 8.6 5.6 12 5.6 C15.4 5.6 18.6 7.4 21.2 12 C18.6 16.6 15.4 18.4 12 18.4 C8.6 18.4 5.4 16.6 2.8 12 Z")
       + f'<circle cx="12" cy="12" r="3.2" fill="none" stroke="{W}" stroke-width="{SW}"/>'
       + f'<circle cx="12" cy="12" r="1.3" fill="{W}"/>')
NIGHTLIGHT = (stroke("M15.6 16.8 A6.4 6.4 0 1 1 9 5.4 A5 5 0 0 0 15.6 16.8 Z")
              + stroke("M17.6 4.4 V7.6 M16 6 H19.2", 1.4))
GLOBE = (f'<circle cx="12" cy="12" r="8.2" fill="none" stroke="{W}" stroke-width="{SW}"/>'
         + stroke("M3.8 12 H20.2", 1.4) + stroke("M12 3.8 C8.8 7 8.8 17 12 20.2 M12 3.8 C15.2 7 15.2 17 12 20.2", 1.4))
def sun(cx=12, cy=12, r=3.8, rays=True):
    import math
    out = f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{W}" stroke-width="{SW}"/>'
    if rays:
        for i in range(8):
            a = math.radians(i * 45)
            x0, y0 = cx + (r + 2.2) * math.cos(a), cy + (r + 2.2) * math.sin(a)
            x1, y1 = cx + (r + 4.2) * math.cos(a), cy + (r + 4.2) * math.sin(a)
            out += stroke(f"M{x0:.2f} {y0:.2f} L{x1:.2f} {y1:.2f}", 1.5)
    return out
CLOUD_D = "M7 17.6 H17 A3.6 3.6 0 0 0 17.4 10.4 A5.4 5.4 0 0 0 7.2 9.4 A4.1 4.1 0 0 0 7 17.6 Z"
CLOUD = stroke(CLOUD_D)
PARTLY = sun(8.6, 8.4, 2.8) + f'<path d="M8.4 19.4 H17.4 A3.2 3.2 0 0 0 17.7 13 A4.8 4.8 0 0 0 8.6 12.2 A3.6 3.6 0 0 0 8.4 19.4 Z" fill="#000000" stroke="{W}" stroke-width="{SW}" stroke-linejoin="round"/>'
RAIN = stroke("M7 14.6 H17 A3.4 3.4 0 0 0 17.3 7.8 A5 5 0 0 0 7.8 7 A3.8 3.8 0 0 0 7 14.6 Z") + stroke("M8.6 17.4 L7.8 19.8 M12.4 17.4 L11.6 19.8 M16.2 17.4 L15.4 19.8", 1.5)
STORM = stroke("M7 13.6 H17 A3.4 3.4 0 0 0 17.3 6.8 A5 5 0 0 0 7.8 6 A3.8 3.8 0 0 0 7 13.6 Z") + fill("M12.8 13.6 L9.8 18 H12.2 L11 21.4 L15 16.2 H12.6 L14 13.6 Z")
SNOW = stroke("M7 13.6 H17 A3.4 3.4 0 0 0 17.3 6.8 A5 5 0 0 0 7.8 6 A3.8 3.8 0 0 0 7 13.6 Z") + "".join(f'<circle cx="{x}" cy="{y}" r="1" fill="{W}"/>' for x, y in [(8.4, 17), (12, 18.4), (15.6, 17), (10.2, 20.6), (13.8, 20.6)])
FOG = stroke("M4.6 9 H19.4 M3.6 12.4 H16.8 M6.4 15.8 H20.4 M5 19.2 H15", 1.7)

SHUFFLE = stroke("M3.6 7 H7.4 C11.4 7 12.6 17 16.6 17 H20.4 M3.6 17 H7.4 C9.2 17 10.4 15 11.2 13 M12.8 11 C13.6 9 14.8 7 16.6 7 H20.4") + stroke("M17.8 4.4 L20.4 7 L17.8 9.6 M17.8 14.4 L20.4 17 L17.8 19.6")
FOLDER = stroke("M3.4 7 C3.4 6.2 4 5.6 4.8 5.6 H9.4 L11.4 7.6 H19.2 C20 7.6 20.6 8.2 20.6 9 V17.6 C20.6 18.4 20 19 19.2 19 H4.8 C4 19 3.4 18.4 3.4 17.6 Z")

ICONS = {
    "shuffle": SHUFFLE, "folder": FOLDER,
    "key": KEY, "eye": EYE, "nightlight": NIGHTLIGHT, "globe": GLOBE,
    "sun": sun(), "cloud": CLOUD, "partly": PARTLY, "rain": RAIN, "storm": STORM, "snow": SNOW, "fog": FOG,
    "play": PLAY, "pause": PAUSE, "prev": PREV, "next": NEXT, "stop": STOP, "close": CLOSE, "open": OPEN,
    # ilha
    "eclipse": eclipse(),
    "eclipse-ring": eclipse(False),
    "sigil": SIGIL,
    "skull": SKULL,
    "egg": EGG,
    "sword": SWORD,
    "hourglass": HOURGLASS,
    "mic": MIC,
    "note": NOTE,
    "whatsapp": WHATSAPP,
    "phone": PHONE,
    "update": UPDATE,
    "record": RECORD,
    "dnd": DND,
    # barra
    "menu": SIGIL,
    "agents": EGG,
    "wifi-0": wifi(0), "wifi-1": wifi(1), "wifi-2": wifi(2), "wifi-3": wifi(3),
    "wifi-off": WIFI_OFF,
    "ethernet": ETHERNET,
    "bluetooth": BLUETOOTH,
    "bluetooth-off": BLUETOOTH_OFF,
    "volume-0": volume(0), "volume-1": volume(1), "volume-2": volume(2), "volume-3": volume(3),
    "volume-mute": VOLUME_MUTE,
    "monitor": MONITOR,
    "tailscale": TAILSCALE,
    "keyboard": KEYBOARD,
}


def svg(body: str) -> str:
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">'
            f"{body}</svg>\n")


def main() -> None:
    out = Path(__file__).resolve().parent.parent / "assets" / "icons"
    out.mkdir(parents=True, exist_ok=True)
    for name, body in ICONS.items():
        (out / f"{name}.svg").write_text(svg(body))
    print(f"{len(ICONS)} ícones em {out}")


if __name__ == "__main__":
    main()
