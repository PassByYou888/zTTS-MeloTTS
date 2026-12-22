<#
.SYNOPSIS
  In-process self-test for one zTTS-MeloTTS engine (spawns the worker, synthesizes a short sentence, prints JSON result).
.EXAMPLE
  powershell -File scripts\run_selftest.ps1 -Engine melotts
  powershell -File scripts\run_selftest.ps1 -Engine melotts -Text "Hello, world."
#>
param(
    [string]$Python = $(if ($env:TTS_LF_PYTHON) { $env:TTS_LF_PYTHON } else { 'python' }),
    [string]$Engine = 'melotts',
    [string]$Text = 'Hello, this is the zTTS-MeloTTS self-test synthesis.'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$script = Join-Path $root 'tts_lf_service.py'
& $Python -X utf8 $script --selftest --engine $Engine --text $Text
exit $LASTEXITCODE