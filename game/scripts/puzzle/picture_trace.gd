class_name PictureTrace
extends RefCounted

## Lauf T6, C1: Was ein Spieler in einem Raum von Welt 5 hergibt, für das Bild.
## Reine Darstellung: liest nur Zustände und Ereignisse, die die Regeln schon
## liefern, und ändert nichts an ihnen.
##
## Das Protokoll hat einen Eintrag je Aktion ({"pos", "echos", "strokes"}) und
## einen Eintrag "reset" je Neustart/Tod. Undo schneidet das Protokoll auf die
## Länge zurück, die beim Anlegen des Undo-Schritts galt. Beim Sieg zählt alles
## ab dem letzten "reset".
##   Weg:     Inkys Zelle nach jeder Aktion, mit der Startzelle
##   Echos:   Zellen, in denen ein Echo zur Ruhe kam (einmal je Zelle)
##   Striche: jeder Strich, der im Lauf entstand (Pinselpunkt + Zellen)

var log: Array = []

## Neuer Raum: Protokoll leer, Start merken.
func begin(state: PuzzleState) -> void:
	log = []
	reset(state)

## Neustart oder Tod: eine neue Zählung beginnt (Undo kann sie zurücknehmen).
## Echos, die von Anfang an im Raum liegen (alte Echos), gehören zum Bild.
func reset(state: PuzzleState) -> void:
	log.append({"reset": true, "pos": state.player, "echos": echo_cells(state).keys()})

func size() -> int:
	return log.size()

func truncate(n: int) -> void:
	if n >= 1 and n < log.size():
		log.resize(n)

static func echo_cells(s: PuzzleState) -> Dictionary:
	var out: Dictionary = {}
	for c: Vector2i in s.statues:
		out[c] = true
	for c: Vector2i in s.wet:
		out[c] = true
	return out

## Eine Aktion ist geschehen: `before` ist der Zustand davor (ein Klon), `after`
## der Zustand jetzt, `events` die Ereignisse der Regeln.
func record(before: PuzzleState, events: Array, after: PuzzleState) -> void:
	var was := echo_cells(before)
	var echos: Array = []
	for c: Vector2i in echo_cells(after):
		if not was.has(c):
			echos.append(c)
	var strokes: Array = []
	for e: Dictionary in events:
		var t := str(e.get("t", ""))
		# ein Echo, das in eine Grube fällt und sie füllt, kam dort zur Ruhe (und ist weg)
		if (t == "statue" or t == "fill") and e.has("at") and not echos.has(e["at"]):
			echos.append(e["at"])
		if t == "stroke" and not (e["cells"] as Array).is_empty():
			strokes.append({"owner": e["owner"], "cells": (e["cells"] as Array).duplicate()})
	log.append({"pos": after.player, "echos": echos, "strokes": strokes})

## Das Ergebnis beim Sieg im Raum `data` mit Endzustand `s`, in der Form, die im
## Spielstand liegt (Felder wie `striche_w05.json`): "weg", "echos", "striche",
## "tropfen" (Zelle oder null). Alle Zellen als [x, y].
func result(data: PuzzleLevelData, s: PuzzleState) -> Dictionary:
	var from := 0
	for i in log.size():
		if log[i].has("reset"):
			from = i
	var weg: Array = []
	var echo_seen: Dictionary = {}
	var echos: Array = []
	var stroke_seen: Dictionary = {}
	var striche: Array = []
	var now := echo_cells(s)
	for i in range(from, log.size()):
		var e: Dictionary = log[i]
		var p: Vector2i = e["pos"]
		weg.append([p.x, p.y])
		for c: Vector2i in e.get("echos", []):
			if not echo_seen.has(c):
				echo_seen[c] = true
				echos.append({"zelle": [c.x, c.y], "bleibt": now.has(c)})
	# feste Reihenfolge: nach Spalte, dann Zeile (der Zufall des Bildes hängt an ihr)
	echos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["zelle"][0] < b["zelle"][0] or (a["zelle"][0] == b["zelle"][0] and a["zelle"][1] < b["zelle"][1]))
	for i in range(from, log.size()):
		for st: Dictionary in log[i].get("strokes", []):
			var owner: Vector2i = st["owner"]
			var cells: Array = st["cells"]
			var key := "%s>%s" % [owner, cells]
			if stroke_seen.has(key):
				continue
			stroke_seen[key] = true
			var stay: bool = s.strokes.has(owner) and (s.strokes[owner] as Array) == cells
			var zl: Array = []
			for c: Vector2i in cells:
				zl.append([c.x, c.y])
			striche.append({"punkt": [owner.x, owner.y], "zellen": zl, "bleibt": stay})
	var tear: Variant = null
	if s.drop and data.drop_cell.x >= 0:
		tear = [data.drop_cell.x, data.drop_cell.y]
	return {"weg": weg, "echos": echos, "striche": striche, "tropfen": tear}
