# watch.ps1 - mantem o consumer-bridge vivo: sobe no logon e reinicia se cair ou travar.
#
#   Instalar no logon : powershell -ExecutionPolicy Bypass -File autostart.ps1
#   Remover do logon  : powershell -ExecutionPolicy Bypass -File autostart.ps1 -Remove
#   Rodar avulso      : powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File watch.ps1
#
# Motivo: sem supervisao o gateway morre no reboot/crash e o painel passa a falhar
# com "O bridge esta rodando?" sem nenhum sinal de que o processo sumiu.
$ErrorActionPreference = 'SilentlyContinue'

$dir = $PSScriptRoot
$server = Join-Path $dir 'server.py'
$url = 'http://127.0.0.1:8765/health'
$log = Join-Path $dir 'watchdog.log'
$porta = 8765

$pythonw = (Get-Command pythonw -ErrorAction SilentlyContinue).Source
if (-not $pythonw) { $pythonw = (Get-Command python -ErrorAction SilentlyContinue).Source }

function Write-Log([string]$msg) {
    try { Add-Content -Path $log -Value ('{0} {1}' -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss'), $msg) } catch { }
}

if (-not $pythonw) {
    Write-Log 'pythonw/python nao encontrado no PATH - watchdog encerrando'
    return
}

Write-Log ('watchdog iniciado (pid {0}, python {1})' -f $PID, $pythonw)

while ($true) {
    $saudavel = $false
    try {
        $r = Invoke-WebRequest -Uri $url -TimeoutSec 5 -UseBasicParsing
        $saudavel = ($r.StatusCode -eq 200)
    } catch { $saudavel = $false }

    if (-not $saudavel) {
        # Se a porta esta ocupada por um python nosso que nao responde, ele esta travado:
        # mata antes de subir outro (senao o novo sai por "porta ocupada").
        $conn = Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($conn) {
            $proc = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
            if ($proc -and $proc.ProcessName -like 'python*') {
                Write-Log ('health falhou; reiniciando processo travado pid {0}' -f $proc.Id)
                Stop-Process -Id $proc.Id -Force
                Start-Sleep -Seconds 1
            }
        } else {
            Write-Log 'health falhou; servidor ausente - subindo'
        }
        Start-Process -FilePath $pythonw -ArgumentList ('"{0}"' -f $server) -WorkingDirectory $dir
        Start-Sleep -Seconds 6
    }

    Start-Sleep -Seconds 15
}
