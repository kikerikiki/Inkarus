"""Lauf T1-Trailer: nimmt die Spielszenen auf und wandelt sie nach H.264.
   python tools/dev/trailer.py <Zielordner> [--spuren 3] [--nur 01_w1_wasser,...] [--fassung hud|rein]
Rohbilder (PNG) und .wav liegen je Aufnahme in <Ziel>/roh/<name>/ und werden nach dem Umwandeln geloescht."""
import argparse, glob, json, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GODOT = os.environ.get("GODOT", r"C:/Users/07080/Godot/current/Godot_v4.6.1-stable_win64.exe")
TAKES = """01_w1_wasser 02_w1_radierer 03_w2_stein 04_w2_rolle 05_w2_finale 06_w3_falten 07_w3_boot_frosch 08_w4_regen
09_w4_dunkel 10_w4_traene 11_w5_ranke 12_w5_bambus 13_w5_koi 14_w5_offenes_blatt 15_bonus_welten 16_skins 17_tod
18_weltkarte 19_auswahl_w5 20_titel 20_titel_ganz""".split()

def run(job):
    take, art, ziel = job
    name = f"{take}_{art}"
    roh = os.path.join(ziel, "roh", name)
    shutil.rmtree(roh, ignore_errors=True)
    os.makedirs(roh)
    env = dict(os.environ, APPDATA=os.path.join(ziel, "appdata", name), INKARUS_LANG="de")
    os.makedirs(env["APPDATA"], exist_ok=True)
    cmd = [GODOT, "--path", os.path.join(ROOT, "game"), "--resolution", "1080x1920", "--position", "0,0", "--fixed-fps", "30",
           "--write-movie", os.path.join(roh, "f.png"), "--script", "res://../tools/dev/trailer_aufnahme.gd", "--", take, art, roh.replace("\\", "/")]
    try:
        p = subprocess.run(cmd, env=env, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=400)
    except subprocess.TimeoutExpired:
        return name, "FEHLER: laenger als 400 s"
    log = p.stdout + p.stderr
    open(os.path.join(ziel, "roh", name + ".log"), "w", encoding="utf-8").write(log)
    marks = [tuple(map(int, m)) for m in re.findall(r"^MARK (\d+) (\d+)", log, re.M)]
    bilder = sorted(glob.glob(os.path.join(roh, "b*.png")))
    if not marks or not bilder:
        return name, "FEHLER: keine Marke oder keine Bilder"
    wav = os.path.join(roh, "f.wav")
    ton = os.path.exists(wav)
    fl = []
    erst = int(os.path.basename(bilder[0])[1:7])
    if len(bilder) != int(os.path.basename(bilder[-1])[1:7]) - erst + 1:
        return name, "FEHLER: Bilder fehlen"
    for i, (a, b) in enumerate(marks):
        fl.append(f"[0:v]trim=start_frame={a-erst}:end_frame={b-erst},setpts=PTS-STARTPTS[v{i}];")
        if ton:
            fl.append(f"[1:a]atrim=start={a/30}:end={b/30},asetpts=PTS-STARTPTS[a{i}];")
    n = len(marks)
    fl.append("".join(f"[v{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=0[v]")
    if ton:
        fl.append(";" + "".join(f"[a{i}]" for i in range(n)) + f"concat=n={n}:v=0:a=1[a]")
    os.makedirs(os.path.join(ziel, "mp4"), exist_ok=True)
    mp4 = os.path.join(ziel, "mp4", name + ".mp4")
    cmd = ["ffmpeg", "-y", "-v", "error", "-framerate", "30", "-start_number", str(erst), "-i", os.path.join(roh, "b%06d.png")] + (["-i", wav] if ton else [])
    cmd += ["-filter_complex", "".join(fl), "-map", "[v]", "-crf", "16", "-preset", "slow", "-pix_fmt", "yuv420p",
            "-c:v", "libx264", "-r", "30", "-movflags", "+faststart", mp4]
    if ton:
        cmd += ["-map", "[a]", "-c:a", "pcm_s16le", mp4[:-4] + ".wav"]
    q = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if q.returncode:
        return name, "FFMPEG: " + q.stderr[-400:]
    # Ereignisse auf die Filmzeit umrechnen
    zeit = []
    for f, t in re.findall(r"^EREIGNIS (\d+) (.*)", log, re.M):
        off = 0
        for a, b in marks:
            if a <= int(f) <= b:
                zeit.append([round((off + int(f) - a) / 30, 1), t.strip()])
                break
            off += b - a
    info = {"sekunden": round(sum(b - a for a, b in marks) / 30, 2), "ereignisse": zeit, "stuecke": marks,
            "fehler": len(re.findall(r"^(?:SCRIPT )?ERROR(?!: \d+ resources still)", log, re.M))}
    json.dump(info, open(os.path.join(ziel, "mp4", name + ".json"), "w", encoding="utf-8"), ensure_ascii=False)
    shutil.rmtree(roh, ignore_errors=True)
    return name, info

if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("ziel"); ap.add_argument("--spuren", type=int, default=3)
    ap.add_argument("--nur", default=""); ap.add_argument("--fassung", default="hud,rein")
    x = ap.parse_args()
    ziel = os.path.abspath(x.ziel)
    jobs = [(t, a, ziel) for t in (x.nur.split(",") if x.nur else TAKES) for a in x.fassung.split(",")]
    with ThreadPoolExecutor(x.spuren) as ex:
        for name, info in ex.map(run, jobs):
            print(name, info, flush=True)
