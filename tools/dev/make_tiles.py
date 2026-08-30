"""Kompositiert Wand-Autotile-Atlanten aus vorhandener Grafik (keine neue Kunst).

Quellen:
  - TileSetLineKuraz3.png  (welliger Tuschelinien-Rand)  -> Welt 1
  - TileSetLinie.png       (gerader Tuschelinien-Rand)   -> Welt 2
  - Untitled_Artwork.png   (Tuschstriche: Schraffur + dichtes Gekritzel) -> Fuellungen

Ausgabe: game/textures/generated/wall_w1.png, wall_w2.png
  4x4-Atlas, Kachel 128x128. Kachelindex = Verbindungs-Bitmaske
  N=1, O=2, S=4, W=8; Atlas-Koordinate = (index % 4, index // 4).
  Rand wird nur auf NICHT verbundenen Seiten gezeichnet -> saubere Kanten
  und Ecken beim Aneinanderlegen (Autotiling ueber die Bitmaske im Spiel).

Deterministisch: keine Zufallsquellen, gleiche Eingabe -> gleiche Ausgabe.
"""
from pathlib import Path
from PIL import Image
import numpy as np

SRC = Path("game/textures/tileSets")
OUT = Path("game/textures/generated")
TILE = 128
STRIP = 30  # Randstreifen-Dicke in px (Quellkacheln sind 128x128)

PAPER = (245, 240, 226, 255)  # warmer Papierton fuer opake W2-Kacheln


def load_rgba(path: Path) -> Image.Image:
    img = Image.open(path)
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    return img


def trim(img: Image.Image) -> Image.Image:
    bbox = img.getchannel("A").getbbox()
    return img.crop(bbox) if bbox else img


def band_fill(band: Image.Image, row_h: int = 64, shift: int = 41) -> Image.Image:
    """Baut aus einem Strich-Band eine periodische 128x128-Fuellkachel.

    Das Band wird auf row_h Hoehe skaliert und zeilenweise mit horizontalem
    Versatz (wrap) gestapelt — dadurch ist die Kachel in beide Richtungen
    kachelbar und Wandflaechen zeigen keine Zellennaehte.
    """
    band = trim(band)
    scale = row_h / band.height
    band = band.resize((max(1, round(band.width * scale)), row_h), Image.LANCZOS)
    arr = np.zeros((TILE, TILE, 4), dtype=np.uint16)
    b = np.asarray(band).astype(np.uint16)
    for row, y in enumerate(range(0, TILE, row_h)):
        offset = (row * shift) % band.width
        for x in range(TILE):
            src = b[:, (x + offset) % band.width, :]
            # additiv im Alpha, Farbe uebernehmen wo Alpha staerker
            dst = arr[y:y + row_h, x, :]
            stronger = src[:, 3] > dst[:, 3]
            dst[stronger] = src[stronger]
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def blob_fill(blob: Image.Image, per_row: int = 2) -> Image.Image:
    """Kachelt den Tintenblob (Ink_half) zu einer fast deckenden Fuellung."""
    blob = trim(blob)
    cell = TILE // per_row
    # leicht ueberlappend skalieren, damit keine Hintergrund-Gitterluecken entstehen
    size = round(cell * 1.12)
    blob = blob.resize((size, size), Image.LANCZOS)
    tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    off = (cell - size) // 2
    for ry in range(per_row):
        for rx in range(per_row):
            tile.alpha_composite(blob, (max(0, rx * cell + off), max(0, ry * cell + off)))
    return tile


def make_atlas(border: Image.Image, fill: Image.Image, backing: tuple | None,
               fill_inset: int = 0) -> Image.Image:
    border = border.resize((TILE, TILE), Image.LANCZOS)

    def boosted(box: tuple) -> Image.Image:
        strip = border.crop(box)
        strip.alpha_composite(strip)  # Strich doppelt -> kraeftigere Tuschelinie
        return strip

    strips = {
        1: boosted((0, 0, TILE, STRIP)),            # N
        2: boosted((TILE - STRIP, 0, TILE, TILE)),  # O
        4: boosted((0, TILE - STRIP, TILE, TILE)),  # S
        8: boosted((0, 0, STRIP, TILE)),            # W
    }
    positions = {1: (0, 0), 2: (TILE - STRIP, 0), 4: (0, TILE - STRIP), 8: (0, 0)}
    atlas = Image.new("RGBA", (TILE * 4, TILE * 4), (0, 0, 0, 0))
    for mask in range(16):
        tile = Image.new("RGBA", (TILE, TILE), backing if backing else (0, 0, 0, 0))
        # Fuellung nur an unverbundenen Seiten abruecken — an verbundenen Seiten
        # laeuft sie randlos weiter, sonst reissen Wandflaechen sichtbar auf.
        cut = np.asarray(fill).copy()
        if fill_inset > 0:
            if not mask & 1:
                cut[:fill_inset, :] = 0
            if not mask & 2:
                cut[:, TILE - fill_inset:] = 0
            if not mask & 4:
                cut[TILE - fill_inset:, :] = 0
            if not mask & 8:
                cut[:, :fill_inset] = 0
        tile.alpha_composite(Image.fromarray(cut, "RGBA"))
        for bit, strip in strips.items():
            if not mask & bit:  # Seite ohne Wand-Nachbar bekommt den Tuschrand
                tile.alpha_composite(strip, positions[bit])
        atlas.alpha_composite(tile, (mask % 4 * TILE, mask // 4 * TILE))
    return atlas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    artwork = load_rgba(SRC / "Untitled_Artwork.png")
    # Bandlagen in Untitled_Artwork (512x512): Schraffur ~y300..400, Gekritzel ~y450..512
    hatch = artwork.crop((60, 290, 460, 405))
    scribble = artwork.crop((60, 440, 460, 512))

    kuraz = load_rgba(SRC / "TileSetLineKuraz3.png")
    linie = load_rgba(SRC / "TileSetLinie.png")
    ink_blob = load_rgba(SRC / "Ink_half-0005.png")

    # Welt 1 (Notizbuch): Diagonal-Schraffur + welliger Kuraz-Rand, transparent —
    # die Papierlinien des Hintergrunds scheinen durch (skizzierte Bloecke).
    # Schraffur ausduennen (55 % Alpha) und vom Rand abruecken, damit die
    # Tuschelinie der Kante lesbar bleibt.
    w1_fill = band_fill(hatch, row_h=64, shift=41)
    a = np.asarray(w1_fill).copy()
    a[:, :, 3] = (a[:, :, 3] * 0.55).astype(np.uint8)
    w1_fill = Image.fromarray(a, "RGBA")
    make_atlas(kuraz, w1_fill, None, fill_inset=12).save(OUT / "wall_w1.png")

    # Welt 2 (Schreibtisch): deckende Tintenblob-Fuellung (Ink_half) auf Papierton,
    # gerader Rand — massive Tintenbloecke mit klarem Kontrast auf dem Holztisch.
    make_atlas(linie, blob_fill(ink_blob), PAPER).save(OUT / "wall_w2.png")
    print("ok:", OUT / "wall_w1.png", OUT / "wall_w2.png")


if __name__ == "__main__":
    main()
