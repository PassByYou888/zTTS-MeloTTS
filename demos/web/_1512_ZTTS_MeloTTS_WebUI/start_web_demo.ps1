<#
.SYNOPSIS
  Start (or stop) the zTTS-MeloTTS WebUI demo: TTS service + LingoFuse HTTP Bridge + Web server.
.DESCRIPTION
  Starts three background processes if not already running:
    1) tts_lf_service.py  (LingoFuse App TTS, endpoint ipc:tts)
    2) vendor\lingofuse\bridge.py  (HTTP POST bridge on port 8081, 300 s call timeout)
    3) serve_web_demo.py  (static UI + same-origin proxy + WAV serving on port 8091)
  Then prints local and LAN URLs so phones on the same Wi-Fi can open the page.
.PARAMETER Stop
  Stop the demo processes launched from this repository (service, bridge, web server).
#>
param(
    [string]$Python = $(if ($env:TTS_LF_PYTHON) { $env:TTS_LF_PYTHON } else { 'python' }),
    [string]$Endpoint = 'ipc:tts',
    [int]$BridgePort = 8081,
    [int]$WebPort = 8091,
    [switch]$Stop
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$logs = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logs | Out-Null

function Get-RepoPids([string]$Pattern) {
    Get-CimInstance Win32_Process -Filter "Name = 'python.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine -match $Pattern -and $_.CommandLine -replace '/', '\' -match [regex]::Escape($root) } |
        Select-Object -ExpandProperty ProcessId
}

if ($Stop) {
    foreach ($pat in @('serve_web_demo\.py', 'vendor.{1,2}lingofuse.{1,2}bridge\.py', 'tts_lf_service\.py')) {
        $pids = @(Get-RepoPids $pat)
        foreach ($procId in $pids) {
            try { Stop-Process -Id $procId -Force -ErrorAction Stop; Write-Host ("stopped pid={0} ({1})" -f $procId, $pat) } catch { }
        }
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $Python)) {
    $cmd = Get-Command $Python -ErrorAction SilentlyContinue
    if ($cmd) { $Python = $cmd.Source } else { throw "Python not found: $Python (set TTS_LF_PYTHON or pass -Python)" }
}
if (-not (Test-Path -LiteralPath (Join-Path $root 'deploy\LingoFuse64.dll'))) {
    throw "Missing deploy\LingoFuse64.dll. Run: powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary"
}

function Test-Port([int]$Port) {
    try {
        $c = New-Object System.Net.Sockets.TcpClient
        $ar = $c.BeginConnect('127.0.0.1', $Port, $null, $null)
        $ok = $ar.AsyncWaitHandle.WaitOne(300, $false)
        if ($ok) { $c.EndConnect($ar) }
        $c.Close()
        return $ok
    } catch { return $false }
}

# 1) TTS LingoFuse service
$svc = @(Get-CimInstance Win32_Process -Filter "Name = 'python.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -and $_.CommandLine -match 'tts_lf_service\.py' -and $_.CommandLine -replace '/', '\' -match [regex]::Escape($root) })
if (-not $svc) {
    $p = Start-Process -FilePath $Python -ArgumentList '-X', 'utf8', (Join-Path $root 'tts_lf_service.py'), '--endpoint', $Endpoint `
        -WorkingDirectory $root -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $logs 'web_demo_service_stdout.log') -RedirectStandardError (Join-Path $logs 'web_demo_service_stderr.log')
    Write-Host ("tts service started: pid={0} endpoint={1}" -f $p.Id, $Endpoint)
    Start-Sleep -Seconds 2
} else { Write-Host ("tts service already running: pid={0}" -f ($svc | Select-Object -First 1).ProcessId) }

# 2) LingoFuse HTTP Bridge
if (-not (Test-Port $BridgePort)) {
    $bridge = Join-Path $root 'vendor\lingofuse\bridge.py'
    $p = Start-Process -FilePath $Python -ArgumentList '-X', 'utf8', $bridge, '--endpoint', $Endpoint, '--app', 'TTS',
        '--port', "$BridgePort", '--timeout', '300000', '--no-precheck' `
        -WorkingDirectory $root -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $logs 'web_demo_bridge_stdout.log') -RedirectStandardError (Join-Path $logs 'web_demo_bridge_stderr.log')
    Write-Host ("LingoFuse HTTP Bridge started: pid={0} port={1}" -f $p.Id, $BridgePort)
    Start-Sleep -Seconds 2
} else { Write-Host ("LingoFuse HTTP Bridge already listening on port {0}" -f $BridgePort) }

# 3) Web demo server
if (-not (Test-Port $WebPort)) {
    $web = Join-Path $root 'demos\web\_1512_ZTTS_MeloTTS_WebUI\serve_web_demo.py'
    $p = Start-Process -FilePath $Python -ArgumentList '-X', 'utf8', $web, '--port', "$WebPort", '--bridge', "http://127.0.0.1:$BridgePort" `
        -WorkingDirectory $root -WindowStyle Hidden -PassThru `
        -RedirectStandardOutput (Join-Path $logs 'web_demo_http_stdout.log') -RedirectStandardError (Join-Path $logs 'web_demo_http_stderr.log')
    Write-Host ("WebUI started: pid={0} port={1}" -f $p.Id, $WebPort)
    Start-Sleep -Seconds 1
} else { Write-Host ("WebUI already listening on port {0}" -f $WebPort) }

Write-Host ''
Write-Host ("Local  : http://127.0.0.1:{0}/" -f $WebPort)
$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
    Select-Object -ExpandProperty IPAddress -Unique
foreach ($ip in $ips) { Write-Host ("Phone  : http://{0}:{1}/  (same Wi-Fi/LAN)" -f $ip, $WebPort) }
Write-Host ''
Write-Host ("Stop   : powershell -ExecutionPolicy Bypass -File `"{0}`" -Stop" -f $MyInvocation.MyCommand.Path)