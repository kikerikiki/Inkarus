<#
.SYNOPSIS
Erstellt den Upload-Schlüssel für Google Play (einmalig).

.DESCRIPTION
Legt mit keytool eine Schlüsseldatei AUSSERHALB des Repos an, normalerweise
%USERPROFILE%\inkarus_upload.jks. Das Passwort wird verdeckt abgefragt. Es wird nirgends
gespeichert, nicht angezeigt und nicht auf der Befehlszeile übergeben.
Gibt es die Datei schon, bricht das Skript ab und lässt sie unberührt.

.EXAMPLE
powershell -ExecutionPolicy Bypass -File tools\release\upload_key_erstellen.ps1
#>
param(
    [string]$Datei = (Join-Path $env:USERPROFILE 'inkarus_upload.jks'),
    [string]$Alias = 'inkarus',
    [string]$Keytool = ''
)
$ErrorActionPreference = 'Stop'

function Stop-Mit([string]$Text) {
    Write-Host ''
    Write-Host "ABBRUCH: $Text" -ForegroundColor Red
    exit 1
}

function Find-Keytool {
    if ($Keytool) {
        if (Test-Path -LiteralPath $Keytool) { return $Keytool }
        Stop-Mit "keytool nicht gefunden: $Keytool"
    }
    if ($env:JAVA_HOME) {
        $k = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
        if (Test-Path -LiteralPath $k) { return $k }
    }
    $c = Get-Command keytool.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $adoptium = Join-Path $env:LOCALAPPDATA 'Programs\Eclipse Adoptium'
    if (Test-Path -LiteralPath $adoptium) {
        $k = Get-ChildItem -LiteralPath $adoptium -Directory |
            ForEach-Object { Join-Path $_.FullName 'bin\keytool.exe' } |
            Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($k) { return $k }
    }
    Stop-Mit 'keytool nicht gefunden. Es gehört zum Java-JDK (JAVA_HOME setzen oder -Keytool <Pfad> angeben).'
}

function ConvertTo-Klartext([Security.SecureString]$S) {
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($S)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}

# Pfad ganz machen und prüfen
$Datei = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Datei)
if (Test-Path -LiteralPath $Datei) {
    Stop-Mit "Die Datei gibt es schon: $Datei`nSie wird nicht überschrieben. Ist das dein Upload-Schlüssel, brauchst du dieses Skript nicht mehr."
}
$ordner = Split-Path -Parent $Datei
if (-not (Test-Path -LiteralPath $ordner)) { Stop-Mit "Den Ordner gibt es nicht: $ordner" }
$o = $ordner
while ($o) {
    if (Test-Path -LiteralPath (Join-Path $o '.git')) {
        Stop-Mit "$ordner liegt in einem Git-Repo ($o). Der Schlüssel muss außerhalb liegen."
    }
    $o = Split-Path -Parent $o
}
$kt = Find-Keytool

Write-Host ''
Write-Host 'Upload-Schlüssel für Inkarus' -ForegroundColor Cyan
Write-Host "  Datei: $Datei"
Write-Host "  Alias: $Alias"
Write-Host ''
Write-Host 'Denk dir ein Passwort aus: mindestens 12 Zeichen, nur Buchstaben ohne Umlaute, Ziffern und - _ .'
Write-Host '(Andere Zeichen gehen beim Bauen unter Windows kaputt.)'
Write-Host 'Speichere es JETZT in deinem Passwort-Manager. Beim Tippen siehst du nur Sternchen.'
Write-Host ''

$p1 = ConvertTo-Klartext (Read-Host 'Passwort' -AsSecureString)
if ($p1 -notmatch '^[A-Za-z0-9._-]{12,}$') {
    $p1 = $null
    Stop-Mit 'Das Passwort ist zu kurz oder enthält andere Zeichen. Es wurde nichts angelegt.'
}
$p2 = ConvertTo-Klartext (Read-Host 'Passwort noch einmal' -AsSecureString)
if ($p1 -cne $p2) {
    $p1 = $null; $p2 = $null
    Stop-Mit 'Die beiden Eingaben sind verschieden. Es wurde nichts angelegt.'
}

# Übergabe an keytool nur über eine Umgebungsvariable dieses Prozesses
$env:INKARUS_KEY_TMP = $p1
$p1 = $null; $p2 = $null
try {
    $ErrorActionPreference = 'Continue'
    & $kt -genkeypair -keystore $Datei -storetype PKCS12 -alias $Alias -keyalg RSA -keysize 4096 `
        -validity 10950 -dname 'CN=Inkarus Upload' -storepass:env INKARUS_KEY_TMP -keypass:env INKARUS_KEY_TMP
    $code = $LASTEXITCODE
} finally {
    Remove-Item Env:\INKARUS_KEY_TMP -ErrorAction SilentlyContinue
}
if ($code -ne 0 -or -not (Test-Path -LiteralPath $Datei)) { Stop-Mit "keytool meldet einen Fehler (Code $code)." }

Write-Host ''
Write-Host 'Fertig. Der Schlüssel liegt hier:' -ForegroundColor Green
Write-Host "  $Datei"
Write-Host ''
Write-Host 'JETZT SICHERN' -ForegroundColor Yellow
Write-Host '  1. Kopiere die Datei an zwei weitere Orte, zum Beispiel auf einen USB-Stick und in den'
Write-Host '     Passwort-Manager. Eine Kopie auf derselben Festplatte zählt nicht.'
Write-Host "  2. Das Passwort und der Alias ($Alias) gehören in den Passwort-Manager."
Write-Host '  3. Datei und Passwort nie verschicken, nie ins Repo legen, nie in einen Chat kopieren.'
Write-Host ''
Write-Host 'Was der Schlüssel ist (Play App Signing)'
Write-Host '  - Mit diesem UPLOAD-Schlüssel beweist du Google, dass das Paket von dir kommt.'
Write-Host '  - Den eigentlichen App-Schlüssel, mit dem die App auf den Handys signiert ist, erzeugt und'
Write-Host '    verwahrt Google. Nimm in der Play Console beim ersten Hochladen die Vorgabe'
Write-Host '    "Von Google generierter Schlüssel".'
Write-Host '  - Verlierst du den Upload-Schlüssel, kannst du in der Play Console einen neuen beantragen.'
Write-Host '    Das dauert ein paar Tage, die App ist nicht verloren. Bequemer ist die Sicherung.'
Write-Host ''
Write-Host 'Danach das App-Bundle bauen:'
Write-Host '  powershell -ExecutionPolicy Bypass -File tools\release\aab_bauen.ps1'
