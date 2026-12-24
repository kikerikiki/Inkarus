#!/usr/bin/env python3
"""Lauf N15: prüft ein App-Bundle (AAB) vor dem Hochladen zu Google Play. Lädt nichts herunter.
  1. bundletool validate
  2. Manifest: Kennung, Version, SDK, Berechtigungen, Sicherung, debuggable
  3. Vollständigkeit der Spieldateien (tools/dev/export_vollstaendig_test.py)
  4. 16-KB-Seiten: Ausrichtung der .so im ELF und in den daraus gebauten APKs (zipalign -P 16)
  5. Downloadgröße je Gerät (bundletool build-apks, get-size)
bundletool kommt aus dem Gradle-Speicher (~/.gradle), die Werkzeuge aus dem Android-SDK.
Aufruf: python tools/release/aab_pruefen.py <datei.aab>      Exit 0 = alles gut."""
import glob, json, os, re, shutil, struct, subprocess, sys, tempfile, zipfile

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
AAB = os.path.abspath(sys.argv[1])
SDK = os.environ.get("ANDROID_HOME") or os.path.join(os.environ["LOCALAPPDATA"], "Android", "Sdk")
BT = os.path.join(SDK, "build-tools", "36.1.0")
JAVA = os.path.join(os.environ["JAVA_HOME"], "bin", "java") if os.environ.get("JAVA_HOME") else "java"
ERLAUBT = {"android.permission.VIBRATE"}   # dazu die App-eigene ..DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
SOLL = {"minSdkVersion": "24", "targetSdkVersion": "36"}
GERAETE = [("Android 8, 1080p", 26, 420), ("Android 13, 1080p", 33, 420), ("Android 16, 1440p", 36, 560)]
fehler = []


def version(p):
    return [int(x) for x in re.findall(r"\d+", os.path.basename(os.path.dirname(os.path.dirname(p))))]


def klassenpfad():
    wurzel = os.path.join(os.path.expanduser("~"), ".gradle", "caches", "modules-2", "files-2.1")
    beste = {}
    for jar in glob.glob(os.path.join(wurzel, "*", "*", "*", "*", "*.jar")):
        if jar.endswith(("-sources.jar", "-javadoc.jar")):
            continue
        k = tuple(jar[len(wurzel) + 1:].split(os.sep)[:2])
        if k not in beste or version(jar) > version(beste[k]):
            beste[k] = jar
    if ("com.android.tools.build", "bundletool") not in beste:
        sys.exit("bundletool fehlt im Gradle-Speicher (erst einmal tools/release/aab_bauen.ps1 laufen lassen)")
    return os.pathsep.join(beste.values())


tmp = tempfile.mkdtemp(prefix="inkarus_aab_")
argdatei = os.path.join(tmp, "cp.txt")
with open(argdatei, "w", encoding="utf-8") as f:
    f.write('-cp "%s"' % klassenpfad().replace("\\", "/"))


def bundletool(*args):
    r = subprocess.run([JAVA, "@" + argdatei, "com.android.tools.build.bundletool.BundleToolMain", *args],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    if r.returncode:
        fehler.append("bundletool %s: %s" % (args[0], (r.stderr or r.stdout).strip()[-600:]))
    return r.stdout


def elf_ausrichtung(b):
    phoff, = struct.unpack_from("<Q", b, 32)
    groesse, zahl = struct.unpack_from("<HH", b, 54)
    return min(struct.unpack_from("<Q", b, phoff + i * groesse + 48)[0] for i in range(zahl)
               if struct.unpack_from("<I", b, phoff + i * groesse)[0] == 1)


try:
    print("AAB: %s, %.1f MB" % (AAB, os.path.getsize(AAB) / 1e6))
    bundletool("validate", "--bundle=" + AAB)
    print("1. validate:", "FEHLER" if fehler else "ok")

    m = bundletool("dump", "manifest", "--bundle=" + AAB)
    wert = lambda k: (re.search(r'\b%s="([^"]*)"' % re.escape(k), m) or [None, "-"])[1]
    print("2. Kennung %s, Version %s (Code %s), Mindest-SDK %s, Ziel-SDK %s, allowBackup %s" % (
        wert("package"), wert("android:versionName"), wert("android:versionCode"), wert("android:minSdkVersion"),
        wert("android:targetSdkVersion"), wert("android:allowBackup")))
    for k, v in SOLL.items():
        if wert("android:" + k) != v:
            fehler.append("%s ist %s statt %s" % (k, wert("android:" + k), v))
    if wert("android:allowBackup") != "false":
        fehler.append("allowBackup ist nicht aus")
    if wert("android:enableOnBackInvokedCallback") != "false":
        fehler.append("enableOnBackInvokedCallback fehlt: Zurück-Taste unter Android 16 tot")
    if wert("android:debuggable") == "true":
        fehler.append("debuggable=true, das ist kein Release")
    rechte = set(re.findall(r'<uses-permission[^>]*android:name="([^"]+)"', m))
    print("   Berechtigungen:", ", ".join(sorted(rechte)) or "keine")
    for r in rechte - ERLAUBT:
        if r != wert("package") + ".DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION":
            fehler.append("unerwartete Berechtigung: " + r)

    r = subprocess.run([sys.executable, os.path.join(REPO, "tools", "dev", "export_vollstaendig_test.py"), AAB],
                       capture_output=True, text=True, encoding="utf-8", errors="replace",
                       env=dict(os.environ, PYTHONIOENCODING="utf-8"))
    print("3. Vollständigkeit:", "ok" if r.returncode == 0 else "FEHLER")
    print("   " + r.stdout.strip().replace("\n", "\n   "))
    if r.returncode:
        fehler.append("Vollständigkeit" + r.stderr[-300:])

    print("4. 16-KB-Seiten:")
    with zipfile.ZipFile(AAB) as z:
        for n in z.namelist():
            if n.endswith(".so"):
                a = elf_ausrichtung(z.read(n))
                print("   %s: ELF-Ausrichtung %d" % (n, a))
                if a < 16384:
                    fehler.append("%s ist nicht für 16-KB-Seiten gebaut" % n)

    print("5. Download je Gerät (arm64-v8a):")
    for name, sdk, dichte in GERAETE:
        spec = os.path.join(tmp, "geraet.json")
        with open(spec, "w") as f:
            json.dump({"supportedAbis": ["arm64-v8a"], "supportedLocales": ["de-AT", "en"],
                       "screenDensity": dichte, "sdkVersion": sdk}, f)
        apks = os.path.join(tmp, "g%d.apks" % sdk)
        bundletool("build-apks", "--bundle=" + AAB, "--output=" + apks, "--device-spec=" + spec,
                   "--aapt2=" + os.path.join(BT, "aapt2.exe"))
        if not os.path.exists(apks):
            continue
        g = bundletool("get-size", "total", "--apks=" + apks).split()
        print("   %-18s Download %.1f MB" % (name, int(g[-1].split(",")[-1]) / 1e6 if g else -1))
        with zipfile.ZipFile(apks) as z:
            for n in z.namelist():
                if not n.endswith(".apk"):
                    continue
                p = z.extract(n, tmp)
                if any(x.endswith(".so") for x in zipfile.ZipFile(p).namelist()):
                    rc = subprocess.run([os.path.join(BT, "zipalign.exe"), "-c", "-P", "16", "4", p],
                                        capture_output=True).returncode
                    print("      %s: zipalign -P 16 %s" % (n, "ok" if rc == 0 else "FEHLER"))
                    if rc:
                        fehler.append("zipalign -P 16: " + n)
                os.remove(p)
        os.remove(apks)
finally:
    shutil.rmtree(tmp, ignore_errors=True)

if fehler:
    print("\nFEHLER:")
    for f in fehler:
        print("  FAIL", f)
    sys.exit(1)
print("\nOK: Das Bundle ist bereit zum Hochladen.")
