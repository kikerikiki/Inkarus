#!/usr/bin/env python3
"""Lauf N6 G: Naht der Musikschleifen aus den Dateien (alt gegen neu), ohne Fenster.
   python tools/dev/n6_naht_datei.py <Ausgabe.md>
Alt = Stand 99d1047f (git show bzw. game/audio/_archive), neu = game/audio. Je Stück: Pegel 100 ms vor dem
Ende und 100 ms ab loop_offset (dB), Unterschied, größter Sample-Sprung an der Naht gegen sonst,
Abweichung des neuen Stücks gegen das alte (dB gegen Signal)."""
import subprocess, sys, re, numpy as np
SR = 44100
def dec(data):
    raw = subprocess.run(["ffmpeg","-v","error","-i","pipe:0","-f","f32le","-ac","2","-ar",str(SR),"-"],input=data,capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2)
def rms(v): return 20*np.log10(np.sqrt((v**2).mean())+1e-9)
def lo_of(imp):
    m = re.search(r"loop_offset=([\d.]+)", imp); return float(m.group(1)) if m else 0.0
def git(p): return subprocess.run(["git","show","99d1047f:"+p],capture_output=True).stdout
stuecke = [("geschichte/"+n, "geschichte/"+n) for n in ["titel","intro","welt1","welt2","welt3","welt4","finale"]] + \
          [("musik/musik_"+n, "_archive/musik/musik_"+n) for n in ["w1","w2","w3","w5"]]
rows = []
for neu_p, alt_p in stuecke:
    neu = dec(open(f"game/audio/{neu_p}.ogg","rb").read())
    alt = dec(git(f"game/audio/{alt_p}.ogg") if alt_p.startswith("geschichte") else open(f"game/audio/{alt_p}.ogg","rb").read())
    lo = lo_of(open(f"game/audio/{neu_p}.ogg.import").read()); lo_n = int(round(lo*SR)); w = int(0.1*SR)
    def naht(x):
        n = len(x); j = np.concatenate([x[n-200:], x[lo_n:lo_n+200]])
        st = np.abs(np.diff(j[:,0])).max(); sonst = np.abs(np.diff(x[lo_n+4000:lo_n+60000,0])).max()
        return rms(x[n-w:,0]), rms(x[lo_n:lo_n+w,0]), float(st), float(sonst)
    a = naht(alt); b = naht(neu); L = min(len(alt), len(neu))
    d = rms(neu[:L]-alt[:L]) - rms(alt[:L])
    rows.append((neu_p.split("/")[1], lo, len(neu)/SR, len(alt)/SR, a[0], a[1], a[1]-a[0], a[2], a[3], b[0], b[1], b[1]-b[0], b[2], b[3], d))
head = ("| Stück | loop_offset (s) | Länge neu (s) | Länge alt (s) | alt: Pegel vor (dB) | alt: nach (dB) | alt: Unterschied (dB) | alt: Sprung Naht | alt: Sprung sonst "
        "| neu: Pegel vor (dB) | neu: nach (dB) | neu: Unterschied (dB) | neu: Sprung Naht | neu: Sprung sonst | neu gegen alt (dB gegen Signal) |\n|" + "---|"*15 + "\n")
out = head + "\n".join("| %s | %.1f | %.2f | %.2f | %.1f | %.1f | %+.1f | %.4f | %.4f | %.1f | %.1f | %+.1f | %.4f | %.4f | %.1f |" % r for r in rows)
print(out)
if len(sys.argv) > 1: open(sys.argv[1],"w",encoding="utf-8").write(out+"\n")
