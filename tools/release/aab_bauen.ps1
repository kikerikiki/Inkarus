<#
.SYNOPSIS
Baut das App-Bundle (AAB) für Google Play.

.DESCRIPTION
Vorgabe "Android AAB" aus game\export_presets.cfg. Fehlt die Datei, wird die Vorlage
game\export_presets.example.cfg für diesen Lauf kopiert und danach wieder gelöscht.

Der Schlüssel kommt nur aus Umgebungsvariablen (so liest ihn auch Godot):
  GODOT_ANDROID_KEYSTORE_RELEASE_PATH      Schlüsseldatei   (fehlt sie: %USERPROFILE%\inkarus_upload.jks)
  GODOT_ANDROID_KEYSTORE_RELEASE_USER      Alias            (fehlt er: inkarus)
  GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD  Passwort         (fehlt es: verdeckte Abfrage)

Der Gradle-Bauordner game\android wird frisch aus dem Engine-Quellpaket der Vorgabe angelegt und
am Ende gelöscht. Gebaut wird ohne Internet (Gradle --offline, keine SDK-Nachinstallation).

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tools\release\aab_bauen.ps1
powershell -ExecutionPolicy Bypass -File tools\release\aab_bauen.ps1 -Ausgabe C:\dev\Inkarus\build\inkarus_1.0.0.aab
#>
param(
    [string]$Ausgabe = '',
    [string]$Godot = 'C:\Users\07080\Godot\current\Godot_v4.6.1-stable_win64.exe',
    # Eigener APPDATA-Ordner für Godot, damit Kikis Spielstand unberührt bleibt. Darin müssen
    # die Editor-Einstellungen mit SDK- und Java-Pfad und die Export-Templates liegen.
    [string]$AppData = 'C:\dev\Inkarus\build\t1\appdata',
    # Gradle darf fehlende Pakete aus dem Internet holen (nur nötig, wenn der Gradle-Speicher geleert wurde)
    [switch]$Online,
    # game\android nach dem Bau stehen lassen (Fehlersuche)
    [switch]$Behalten
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$game = Join-Path $repo 'game'
$presets = Join-Path $game 'export_presets.cfg'
$vorlage = Join-Path $game 'export_presets.example.cfg'
$androidDir = Join-Path $game 'android'
$buildDir = Join-Path $androidDir 'build'
$name = 'Android AAB'
if (-not $Ausgabe) { $Ausgabe = Join-Path $repo 'build\inkarus-release.aab' }
$Ausgabe = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Ausgabe)
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Stop-Mit([string]$Text) { throw "ABBRUCH: $Text" }

function ConvertTo-Klartext([Security.SecureString]$S) {
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($S)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}

$presetKopie = $false
$eigenerOrdner = $false
$alt = @{}
foreach ($v in 'APPDATA', 'GODOT_ANDROID_KEYSTORE_RELEASE_PATH', 'GODOT_ANDROID_KEYSTORE_RELEASE_USER', 'GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD') {
    $alt[$v] = [Environment]::GetEnvironmentVariable($v, 'Process')
}
$busDatei = Join-Path $game 'default_bus_layout.tres'
$bus = $null
$ok = $false
try {
    if (-not (Test-Path -LiteralPath $Godot)) { Stop-Mit "Godot nicht gefunden: $Godot" }
    if ([IO.Path]::GetExtension($Ausgabe) -ne '.aab') { Stop-Mit 'Die Ausgabe muss auf .aab enden.' }
    if (Test-Path -LiteralPath $Ausgabe) { Stop-Mit "Die Ausgabe gibt es schon: $Ausgabe (bitte vorher umbenennen oder löschen)" }
    $ausOrdner = Split-Path -Parent $Ausgabe
    if (-not (Test-Path -LiteralPath $ausOrdner)) { New-Item -ItemType Directory -Path $ausOrdner | Out-Null }

    # --- Schlüssel
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH) {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = Join-Path $env:USERPROFILE 'inkarus_upload.jks'
    }
    if (-not (Test-Path -LiteralPath $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH)) {
        Stop-Mit "Schlüsseldatei nicht gefunden: $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH`nErst tools\release\upload_key_erstellen.ps1 ausführen."
    }
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER) { $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'inkarus' }
    if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD) {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = ConvertTo-Klartext (Read-Host 'Passwort des Upload-Schlüssels' -AsSecureString)
    }
    # Godot reicht das Passwort über gradlew.bat weiter; dort überleben nur einfache Zeichen.
    if ($env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -notmatch '^[A-Za-z0-9._-]+$') {
        Stop-Mit 'Das Passwort ist leer oder enthält Zeichen, die gradlew.bat verfälscht (erlaubt: A-Z a-z 0-9 . _ -).'
    }

    # --- Vorgabe
    if (-not (Test-Path -LiteralPath $presets)) {
        Copy-Item -LiteralPath $vorlage -Destination $presets
        $presetKopie = $true
    }
    $text = [IO.File]::ReadAllText($presets, $utf8)
    $teil = [regex]::Match($text, '(?s)\[preset\.(\d+)\]\s+name="' + [regex]::Escape($name) + '".*?\[preset\.\1\.options\].*?(?=\r?\n\[preset\.|\z)')
    if (-not $teil.Success) {
        Stop-Mit "In $presets fehlt die Vorgabe ""$name"". Den Abschnitt [preset.2] samt [preset.2.options] aus export_presets.example.cfg übernehmen."
    }
    $quelle = [regex]::Match($teil.Value, 'gradle_build/android_source_template="([^"]+)"').Groups[1].Value
    if (-not $quelle) { Stop-Mit 'In der Vorgabe fehlt gradle_build/android_source_template.' }
    if (-not (Test-Path -LiteralPath $quelle)) { Stop-Mit "Engine-Quellpaket nicht gefunden: $quelle" }

    # --- Bauordner frisch anlegen (wie "Android-Build-Vorlage installieren" im Editor)
    if (Test-Path -LiteralPath $androidDir) {
        if (-not (Test-Path -LiteralPath (Join-Path $androidDir '.von_aab_bauen'))) {
            Stop-Mit "$androidDir gibt es schon und stammt nicht von diesem Skript. Bitte selbst prüfen und entfernen."
        }
        Remove-Item -LiteralPath $androidDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $buildDir | Out-Null
    $eigenerOrdner = $true
    [IO.File]::WriteAllText((Join-Path $androidDir '.von_aab_bauen'), "", $utf8)
    [IO.File]::WriteAllText((Join-Path $buildDir '.gdignore'), "`n", $utf8)
    $md5 = (Get-FileHash -LiteralPath $quelle -Algorithm MD5).Hash.ToLower()
    [IO.File]::WriteAllText((Join-Path $androidDir '.build_version'), "$quelle [$md5]`n", $utf8)
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::ExtractToDirectory($quelle, $buildDir)

    # Ohne Hintergrunddienste, ohne SDK-Nachinstallation
    [IO.File]::AppendAllText((Join-Path $buildDir 'gradle.properties'),
        "`n`n# tools/release/aab_bauen.ps1`nandroid.builder.sdkDownload=false`norg.gradle.daemon=false`nkotlin.compiler.execution.strategy=in-process`n", $utf8)
    if (-not $Online) {
        $gw = Join-Path $buildDir 'gradlew.bat'
        $g = [IO.File]::ReadAllText($gw)
        $neu = $g.Replace('org.gradle.wrapper.GradleWrapperMain %*', 'org.gradle.wrapper.GradleWrapperMain --offline %*')
        if ($neu -ceq $g) { Stop-Mit 'gradlew.bat sieht anders aus als erwartet, --offline ließ sich nicht setzen.' }
        [IO.File]::WriteAllText($gw, $neu)
    }
    # documentfile ist in der Engine-Bibliothek benutzt, fehlt aber in Godots Gradle-Vorlage (ein .aar nennt
    # seine Abhängigkeiten nicht). Mit ihr löst Gradle dieselben Versionen auf wie beim Engine-Bau.
    $bg = Join-Path $buildDir 'build.gradle'
    $g = [IO.File]::ReadAllText($bg, $utf8)
    $anker = 'implementation "androidx.core:core-splashscreen:$versions.splashscreenVersion"'
    $neu = $g.Replace($anker, $anker + "`n    implementation ""androidx.documentfile:documentfile:1.1.0""")
    if ($neu -ceq $g) { Stop-Mit 'build.gradle sieht anders aus als erwartet (core-splashscreen fehlt).' }
    [IO.File]::WriteAllText($bg, $neu, $utf8)

    # Ziel-SDK 36: Android 16 ruft onBackPressed() sonst nicht mehr auf, die Zurück-Taste käme nie bei
    # Godot an (GodotActivity.kt nutzt noch onBackPressed). Mit "false" gilt das alte Verhalten.
    $mf = Join-Path $buildDir 'src\main\AndroidManifest.xml'
    $m = [IO.File]::ReadAllText($mf, $utf8)
    $neu = ([regex]'<application(\s)').Replace($m, '<application android:enableOnBackInvokedCallback="false"$1', 1)
    if ($neu -ceq $m) { Stop-Mit 'AndroidManifest.xml ohne <application>.' }
    [IO.File]::WriteAllText($mf, $neu, $utf8)

    # --- Export
    $env:APPDATA = $AppData
    if (Test-Path -LiteralPath $busDatei) { $bus = [IO.File]::ReadAllBytes($busDatei) }
    $log = [IO.Path]::ChangeExtension($Ausgabe, '.log')
    Write-Host "Baue $Ausgabe (dauert ein paar Minuten, Protokoll: $log)"
    $uhr = [Diagnostics.Stopwatch]::StartNew()
    if (-not (Test-Path -LiteralPath (Join-Path $game '.godot\imported'))) {
        $p = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$game`" --import" -PassThru -NoNewWindow -RedirectStandardOutput "$log.import"
        $null = $p.Handle; $p.WaitForExit()
    }
    $p = Start-Process -FilePath $Godot -ArgumentList "--headless --path `"$game`" --export-release `"$name`" `"$Ausgabe`"" `
        -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $null = $p.Handle      # sonst bleibt ExitCode in PowerShell 5.1 leer
    $p.WaitForExit()
    if ($p.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $Ausgabe)) {
        Get-Content -LiteralPath $log, "$log.err" -Encoding UTF8 -Tail 40 | Write-Host
        Stop-Mit "Export fehlgeschlagen (Code $($p.ExitCode)). Protokoll: $log und $log.err"
    }
    $mb = [math]::Round((Get-Item -LiteralPath $Ausgabe).Length / 1000000, 1)
    Write-Host ("Fertig nach {0:n0} s: {1} ({2} MB)" -f $uhr.Elapsed.TotalSeconds, $Ausgabe, $mb) -ForegroundColor Green
    Write-Host "Prüfen: python tools/release/aab_pruefen.py `"$Ausgabe`""
    $ok = $true
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
} finally {
    foreach ($v in $alt.Keys) { [Environment]::SetEnvironmentVariable($v, $alt[$v], 'Process') }
    if ($null -ne $bus) { [IO.File]::WriteAllBytes($busDatei, $bus) }
    if ($presetKopie) { Remove-Item -LiteralPath $presets -Force }
    if ($eigenerOrdner -and -not $Behalten) { Remove-Item -LiteralPath $androidDir -Recurse -Force -ErrorAction Continue }
}
if (-not $ok) { exit 1 }
