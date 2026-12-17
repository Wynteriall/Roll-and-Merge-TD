<#
.SYNOPSIS
    Builds a playable development .rbxl from default.project.json and installs the reviewed backdrop + HQ exports.
#>
[CmdletBinding()]
param(
    [string]$Output = '.tools/dev-hq.rbxl',
    [string]$HqModel = 'assets/exports/SkyCarrierLobby.rbxm',
    [string]$BackdropModel = 'assets/exports/SkyCarrierBackdrop.rbxm'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$rokitBin = Join-Path $env:USERPROFILE '.rokit\bin'
if (Test-Path -LiteralPath $rokitBin) {
    $env:PATH = "$rokitBin;$env:PATH"
}

function Invoke-NativeStep {
    param(
        [string]$Label,
        [string]$Exe,
        [string[]]$Arguments
    )
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $Exe @Arguments 2>&1
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prevPref
    }
    if ($code -ne 0) {
        $detail = ($out | ForEach-Object { $_.ToString() }) -join "`n"
        Write-Host "FAIL [$Label] exit ${code}:`n$detail" -ForegroundColor Red
        exit $code
    }
}

Push-Location $ProjectRoot
$tempScripts = Join-Path ([System.IO.Path]::GetTempPath()) ("devkit-hq-scripts-" + [System.Guid]::NewGuid().ToString('N') + ".rbxl")
$tempWithSky = Join-Path ([System.IO.Path]::GetTempPath()) ("devkit-hq-sky-" + [System.Guid]::NewGuid().ToString('N') + ".rbxl")
try {
    if (Test-Path -LiteralPath $Output) {
        Write-Host "FAIL [build-dev]: output path already exists: $Output (choose a fresh path so designer work is never overwritten)" -ForegroundColor Red
        exit 1
    }
    $outParent = Split-Path -Parent $Output
    if (-not [string]::IsNullOrWhiteSpace($outParent) -and -not (Test-Path -LiteralPath $outParent)) {
        New-Item -ItemType Directory -Path $outParent -Force | Out-Null
    }

    Invoke-NativeStep -Label 'rojo build' -Exe 'rojo' -Arguments @('build', 'default.project.json', '--output', $tempScripts)
    Invoke-NativeStep -Label 'sky-install' -Exe 'lune' -Arguments @('run', 'scripts/lobby/sky', 'install', $tempScripts, $tempWithSky, $BackdropModel)
    Invoke-NativeStep -Label 'hq-install' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'install', $tempWithSky, $Output, $HqModel)
    Invoke-NativeStep -Label 'sky-validate' -Exe 'lune' -Arguments @('run', 'scripts/lobby/sky', 'validate', $Output)
    Invoke-NativeStep -Label 'hq-validate' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'validate', $Output)
    Invoke-NativeStep -Label 'audit-rbxl' -Exe 'lune' -Arguments @('run', 'scripts/perf/audit_rbxl.luau', '--require-targets', $Output)

    $sizeKb = [math]::Round((Get-Item -LiteralPath $Output).Length / 1KB, 1)
    Write-Host "PASS: dev place ready at $Output ($sizeKb KB, backdrop + HQ validated & world-audited)." -ForegroundColor Green
} finally {
    if (Test-Path -LiteralPath $tempScripts) {
        Remove-Item -LiteralPath $tempScripts -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $tempWithSky) {
        Remove-Item -LiteralPath $tempWithSky -Force -ErrorAction SilentlyContinue
    }
    Pop-Location
}
exit 0
