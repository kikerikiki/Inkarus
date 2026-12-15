"""Lauf W1, Strang D (Teil C): wertet die Mitschnitte von w1_musik_messung.gd aus.
   python tools/dev/w1_naht_analyse.py <Ordner mit seam_*.f32 + messung.json> [Ordner mit den Ogg] [Ausgabe.md]
Je Stück: Pegel 100 ms vor/nach der Naht (dB), größter Sample-Sprung an der Naht gegen
das Stück sonst, Abweichung Mitschnitt gegen Datei."""
import subprocess, json, sys, numpy as np
d = sys.argv[1]; oggdir = sys.argv[2] if len(sys.argv) > 2 else "game/audio/geschichte"
md = sys.argv[3] if len(sys.argv) > 3 else None
m = json.load(open(d + "/messung.json")); sr = int(m["mix_rate"])
def rms(v): return 20*np.log10(np.sqrt((v**2).mean())+1e-9)
rows = []
for s in ["intro", "welt1", "welt2", "welt3", "welt4", "finale"]:
    info = m["seam"][s]; lo = int(round(info["loop_offset"]*sr))
    raw = subprocess.run(["ffmpeg","-v","error","-i",f"{oggdir}/{s}.ogg","-f","f32le","-ac","2","-ar",str(sr),"-"],capture_output=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2); n = len(x)
    cap = np.frombuffer(open(f"{d}/seam_{s}.f32","rb").read(), dtype=np.float32).reshape(-1, 2)
    exp = np.concatenate([x[n-sr:], x[lo:lo+int(2.4*sr)]])
    ref = exp[:int(0.3*sr), 0]
    nz = int(np.argmax(np.abs(cap[:,0]) > 1e-4)); best = None
    for off in range(max(0, nz-2000), nz+6000):
        seg = cap[off:off+len(ref), 0]
        if len(seg) < len(ref): break
        e = np.mean((seg-ref)**2)
        if best is None or e < best[0]: best = (e, off)
    off = best[1]; L = min(len(cap)-off, len(exp)); c = cap[off:off+L]; e = exp[:L]
    wrap = sr; w = int(0.1*sr)
    vor = rms(c[wrap-w:wrap, 0]); nach = rms(c[wrap:wrap+w, 0])
    step = lambda v: np.abs(np.diff(v[:,0]))
    st_naht = float(step(c[wrap-200:wrap+200]).max())
    st_sonst = float(step(c[wrap+4000:wrap+60000]).max())
    abw = np.abs(c-e).max(axis=1)
    rows.append((s, info["loop_offset"], info["length"], vor, nach, nach-vor, st_naht, st_sonst, float(abw[wrap-2400:wrap+2400].max()), rms(c-e)-rms(e), rms(c-e), L/sr))
head = "| Stück | loop_offset (s) | Länge (s) | Pegel 100 ms vor (dB) | nach (dB) | Unterschied (dB) | größter Sample-Sprung an der Naht | größter Sprung sonst | größte Abweichung zur Datei (±50 ms um Naht) | Abweichung gesamt (dB gegen Signal) | Abweichung gesamt (dBFS, wie T8) | verglichen (s) |\n|---|---|---|---|---|---|---|---|---|---|---|---|\n"
def datei_naht(pfad, s, lo_s):
    raw = subprocess.run(["ffmpeg","-v","error","-i",pfad,"-f","f32le","-ac","2","-ar",str(sr),"-"],capture_output=True).stdout
    x = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2); n = len(x); lo = int(round(lo_s*sr)); w = int(0.1*sr)
    return rms(x[n-w:,0]), rms(x[lo:lo+w,0]), float(np.abs(np.diff(np.concatenate([x[n-200:],x[lo:lo+200]])[:,0])).max())
out = head + "\n".join("| %s | %.0f | %.0f | %.1f | %.1f | %+.1f | %.4f | %.4f | %.5f | %.1f | %.1f | %.2f |" % r for r in rows)
print(out)
if md: open(md, "w", encoding="utf-8").write(out + "\n")
