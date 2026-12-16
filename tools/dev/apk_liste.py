#!/usr/bin/env python3
"""Listet die größten Dateien einer APK (gepackt/ungepackt) und die Summen je Ordner.
Aufruf: python tools/dev/apk_liste.py <apk> [Anzahl] [Titel]  -> Markdown auf stdout."""
import os, sys, zipfile, collections

def main():
    apk = sys.argv[1]
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 30
    titel = sys.argv[3] if len(sys.argv) > 3 else apk
    z = zipfile.ZipFile(apk)
    inf = [i for i in z.infolist() if not i.is_dir()]
    cs = sum(i.compress_size for i in inf)
    fs = sum(i.file_size for i in inf)
    print(f"### {titel}\n")
    print(f"APK-Datei: {os.path.getsize(apk)/1e6:.1f} MB; {len(inf)} Dateien; "
          f"gepackt {cs/1e6:.1f} MB, ungepackt {fs/1e6:.1f} MB\n")
    print("| # | Pfad | gepackt (MB) | ungepackt (MB) |\n|---|---|---:|---:|")
    for k, i in enumerate(sorted(inf, key=lambda i: -i.compress_size)[:n], 1):
        print(f"| {k} | `{i.filename}` | {i.compress_size/1e6:.2f} | {i.file_size/1e6:.2f} |")
    top = collections.Counter(); topf = collections.Counter(); cnt = collections.Counter()
    for i in inf:
        p = i.filename.split("/")
        key = "/".join(p[:3]) if p[0] == "assets" and len(p) > 3 else "/".join(p[:2]) if len(p) > 2 else p[0]
        top[key] += i.compress_size; topf[key] += i.file_size; cnt[key] += 1
    print("\nSummen je Ordner (die 15 größten):\n\n| Ordner | Dateien | gepackt (MB) | ungepackt (MB) |\n|---|---:|---:|---:|")
    for k, v in top.most_common(15):
        print(f"| `{k}` | {cnt[k]} | {v/1e6:.1f} | {topf[k]/1e6:.1f} |")

main()
