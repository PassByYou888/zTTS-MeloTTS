<#
.SYNOPSIS
  Compile the zTTS-MeloTTS Pascal CLI demo with FPC 3.2.2 (Windows x64).
.DESCRIPTION
  -Fu includes this repo's clients\pascal, the Z core Pascal units directory and the LingoFuse Pascal binding directory.
  Output defaults to demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe.
  If deploy\ contains the four LingoFuse native DLLs, they are copied next to the exe.
#>
param(
    [string]$Fpc = 'C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe',
    [string]$ZCoreDir = '',
    [string]$LingoFusePascalDir = '',
    [string]$Out = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $ZCoreDir) {
    foreach ($c in @('X:\', 'C:\zc\rootlink')) {
        if (Test-Path -LiteralPath (Join-Path $c 'Z.Core.pas')) { $ZCoreDir = $c; break }
    }
}
if (-not $LingoFusePascalDir) {
    foreach ($c in @('X:\LingoFuse\pascal', 'C:\zc\rootlink\LingoFuse\pascal')) {
        if (Test-Path -LiteralPath (Join-Path $c 'lingofuse_import.pas')) { $LingoFusePascalDir = $c; break }
    }
}
if (-not $ZCoreDir) { throw 'Z core Pascal units not found; pass -ZCoreDir <dir containing Z.Core.pas>' }
if (-not $LingoFusePascalDir) { throw 'LingoFuse Pascal bindings not found; pass -LingoFusePascalDir <dir containing lingofuse_import.pas>' }
if (-not (Test-Path -LiteralPath $Fpc)) { throw "FPC not found: $Fpc" }
$outDir = Join-Path $root 'demos\pascal\Binary'
$dcuDir = Join-Path $root 'Temp\dcu'
New-Item -ItemType Directory -Force -Path $outDir, $dcuDir | Out-Null
if (-not $Out) { $Out = Join-Path $outDir '_1511_ZTTS_MeloTTS_CLI.exe' }
$lpr = Join-Path $root 'demos\pascal\_1511_ZTTS_MeloTTS_CLI\ztTTS_MeloTTS_demo_cli.lpr'
Push-Location (Split-Path -Parent $lpr)
try {
    & $Fpc -Mdelphi "-Fu$(Join-Path $root 'clients\pascal')" "-Fu$ZCoreDir" "-Fu$LingoFusePascalDir" "-FU$dcuDir" "-o$Out" $lpr
    if ($LASTEXITCODE -ne 0) { throw "FPC failed with exit code $LASTEXITCODE" }
} finally { Pop-Location }
$deploy = Join-Path $root 'deploy'
$dlls = @('LingoFuse64.dll', 'z_ipc_64.dll', 'mimalloc64.dll', 'mimalloc-redirect.dll')
if (Test-Path -LiteralPath $deploy) {
    foreach ($n in $dlls) {
        $src = Join-Path $deploy $n
        if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src -Destination (Join-Path (Split-Path -Parent $Out) $n) -Force }
    }
}
Write-Host "built: $Out"