<#
.SYNOPSIS
    Builds a playable development .rbxl from default.project.json and installs the reviewed HQ export.
#>
[CmdletBinding()]
param(
    [string]$Output = '.tools/dev-hq.rbxl',
    [string]$HqModel = 'assets/exports/SkyCarrierLobby.rbxm'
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
$tempPlace = Join-Path ([System.IO.Path]::GetTempPath()) ("devkit-hq-dev-" + [System.Guid]::NewGuid().ToString('N') + ".rbxl")
try {
    if (Test-Path -LiteralPath $Output) {
        Write-Host "FAIL [build-dev]: output path already exists: $Output (choose a fresh path so designer work is never overwritten)" -ForegroundColor Red
        exit 1
    }
    $outParent = Split-Path -Parent $Output
    if (-not [string]::IsNullOrWhiteSpace($outParent) -and -not (Test-Path -LiteralPath $outParent)) {
        New-Item -ItemType Directory -Path $outParent -Force | Out-Null
    }

    Invoke-NativeStep -Label 'rojo build' -Exe 'rojo' -Arguments @('build', 'default.project.json', '--output', $tempPlace)
    Invoke-NativeStep -Label 'hq-install' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'install', $tempPlace, $Output, $HqModel)
    Invoke-NativeStep -Label 'hq-validate' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'validate', $Output)
    Invoke-NativeStep -Label 'audit-rbxl' -Exe 'lune' -Arguments @('run', 'scripts/perf/audit_rbxl.luau', '--require-targets', $Output)

    $sizeKb = [math]::Round((Get-Item -LiteralPath $Output).Length / 1KB, 1)
    Write-Host "PASS: dev place ready at $Output ($sizeKb KB, HQ validated & world-audited)." -ForegroundColor Green
} finally {
    if (Test-Path -LiteralPath $tempPlace) {
        Remove-Item -LiteralPath $tempPlace -Force -ErrorAction SilentlyContinue
    }
    Pop-Location
}
exit 0
