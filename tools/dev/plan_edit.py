"""Ersetzt Raumbloecke in einem Bauplan anhand des Anfangs der Ideenzeile.
Aufruf: python tools/dev/plan_edit.py <plan> <patchdatei>
Patchdatei: Bloecke, getrennt durch eine Zeile '%%'; erste Zeile jedes Blocks
ist der Anfang der alten Ideenzeile (ohne '-- '), der Rest der neue Block."""
import sys
plan, patch = sys.argv[1], sys.argv[2]
s = open(plan, encoding="utf-8").read()
for block in open(patch, encoding="utf-8").read().split("\n%%\n"):
    block = block.strip("\n")
    if not block:
        continue
    key, new = block.split("\n", 1)
    assert s.count("-- " + key) == 1, key
    i = s.index("-- " + key)
    ends = [k for k in (s.find("\n-- ", i + 1), s.find("\n== ", i + 1)) if k != -1]
    j = min(ends) if ends else len(s.rstrip("\n"))
    s = s[:i] + new.strip("\n") + s[j:]
if not s.endswith("\n"):
    s += "\n"
open(plan, "w", encoding="utf-8").write(s)
