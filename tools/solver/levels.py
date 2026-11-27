#!/usr/bin/env python3
"""Level-Manifeste (Runde 4): ein Level ist eine Strecke aus Raeumen.

Spiegelt game/scripts/puzzle/level_manifest.gd. Ein Manifest
`game/levels/w<Welt>_<Level>.level` nennt Name, Typ und die Raeume in
Spielreihenfolge, jeweils mit ihrer Ideenzeile:

    # name: Erste Schritte
    # type: normal            (normal | boss | bonus)
    w01_01_01 | Ein Echo ist eine Stufe.

Raumdateien liegen unter `game/levels/rooms/<raum-id>.txt`.
"""

from __future__ import annotations

import glob
import os
from dataclasses import dataclass, field

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LEVELS = os.path.join(ROOT, "game", "levels")
ROOMS = os.path.join(LEVELS, "rooms")
TYPES = ("normal", "boss", "bonus")


@dataclass
class Manifest:
    id: str = ""
    path: str = ""
    name: str = ""
    type: str = "normal"
    room_ids: list = field(default_factory=list)
    ideas: list = field(default_factory=list)
    thoughts: dict = field(default_factory=dict)  # raum -> {irrweg, gedanke, strafe}
    error: str = ""

    @property
    def world(self) -> int:
        return int(self.id[1:self.id.index("_")])

    @property
    def number(self) -> int:
        return int(self.id[self.id.index("_") + 1:])

    def room_path(self, i: int) -> str:
        return os.path.join(os.path.dirname(self.path), "rooms",
                            self.room_ids[i] + ".txt")

    def room_paths(self) -> list:
        return [self.room_path(i) for i in range(len(self.room_ids))]


def parse_manifest(path: str) -> Manifest:
    m = Manifest(id=os.path.basename(path).rsplit(".", 1)[0], path=path)
    try:
        text = open(path, encoding="utf-8").read()
    except OSError as exc:
        m.error = f"nicht lesbar: {exc}"
        return m
    for raw in text.split("\n"):
        line = raw.strip()
        if not line:
            continue
        if line.startswith("#"):
            body = line.lstrip("#").strip()
            key, sep, value = body.partition(":")
            if not sep:
                continue
            key, value = key.strip(), value.strip()
            if key == "name":
                m.name = value
            elif key == "type":
                m.type = value
            elif " " in key and key.split()[0] in ("irrweg", "gedanke", "strafe", "art"):
                # "# irrweg w01_05_01: ..." (Runde 6, Phase 3)
                word, rid = key.split()[:2]
                m.thoughts.setdefault(rid, {})[word] = value
            continue
        room_id, _, idea = line.partition("|")
        m.room_ids.append(room_id.strip())
        m.ideas.append(idea.strip())
    if not m.room_ids:
        m.error = "Manifest ohne Raeume"
    elif m.type not in TYPES:
        m.error = f"unbekannter Leveltyp '{m.type}'"
    return m


def all_manifests(levels_dir: str = LEVELS) -> list:
    """Alle Spiel-Level (w*.level) in Spielreihenfolge."""
    return [parse_manifest(p)
            for p in sorted(glob.glob(os.path.join(levels_dir, "w*.level")))]
