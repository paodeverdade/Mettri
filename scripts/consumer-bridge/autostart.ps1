# autostart.ps1 — liga/desliga o consumer-bridge no logon do Windows.
#
#   powershell -ExecutionPolicy Bypass -File autostart.ps1            # instala
#   powershell -ExecutionPolicy Bypass -File autostart.ps1 -Remove    # remove
#
# Instala um atalho em Startup apontando para watch.ps1 (sem janela). O watch.ps1
# e o watchdog: sobe o servidor e o reinicia se ele cair/travar. Assim o bridge
# sobrevive a reboot, crash e update do Chrome.
param([switch]$Remove)

$bridgeDir = $PSScriptRoot
$watch = Join-Path $bridgeDir "watch.ps1"
$lnk = Join-Path ([Environment]::GetFolderPath("Startup")) "Mettri Consumer Bridge.lnk"

if ($Remove) {
    if (Test-Path $lnk) { Remove-Item $lnk -Force; Write-Host "Autostart removido." }
    else { Write-Host "Nada para remover." }
    return
}

$powershell = (Get-Command powershell -ErrorAction SilentlyContinue).Source
if (-not $powershell) { throw "powershell nao encontrado no PATH." }
if (-not (Test-Path $watch)) { throw "watch.ps1 nao encontrado em $bridgeDir." }

$ws = New-Object -ComObject WScript.Shell
$s = $ws.CreateShortcut($lnk)
$s.TargetPath = $powershell
$s.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $watch + '"'
$s.WorkingDirectory = $bridgeDir
$s.WindowStyle = 7
$s.Description = "Mettri consumer-bridge (Firebird read-only) + watchdog"
$s.Save()
Write-Host "Autostart instalado: $lnk"
