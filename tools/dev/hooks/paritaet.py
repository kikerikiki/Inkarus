"""Paritaetstest Solver <-> Spiel in einem Befehl (fuer den Regel-Hook und die Pruefbefehle).

1. Godot schreibt tools/dev/parity_trace.json (parity_dump.gd), mit eigenem APPDATA,
   damit Kikis echter Spielstand nie angefasst wird.
2. parity_check.py vergleicht mit dem Python-Solver.
Endet mit dem Code von parity_check.py: 0 = gruen, sonst rot.

Aufruf aus dem Repo-Wurzelordner: python tools/dev/hooks/paritaet.py
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
GODOT = os.environ.get("GODOT", "C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe")
APPDATA = os.path.join(ROOT, "build", "t1", "appdata")

os.makedirs(APPDATA, exist_ok=True)
env = dict(os.environ, APPDATA=APPDATA, PYTHONIOENCODING="utf-8")
dump = subprocess.run([GODOT, "--headless", "--path", "game", "--script", "res://../tools/dev/parity_dump.gd"],
                      cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace")
# Godot schreibt beim Start die Bus-Datei neu; sie gehoert nicht zur Aenderung.
subprocess.run(["git", "checkout", "--", "game/default_bus_layout.tres"], cwd=ROOT, capture_output=True)
if "SCRIPT ERROR" in dump.stdout + dump.stderr:
    print("parity_dump.gd: SCRIPT ERROR")
    print("\n".join((dump.stdout + dump.stderr).splitlines()[-20:]))
    sys.exit(1)
r = subprocess.run([sys.executable, "tools/solver/parity_check.py"], cwd=ROOT, env=env,
                   capture_output=True, text=True, encoding="utf-8", errors="replace")
out = r.stdout + r.stderr
bad = [line for line in out.splitlines() if "DIVERGENZ" in line or "fehlt" in line or "FEHLER" in line]
print("\n".join(bad[:20]))
print(out.strip().splitlines()[-1] if out.strip() else "parity_check.py: keine Ausgabe")
sys.exit(r.returncode)
