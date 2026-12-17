<#
.SYNOPSIS
    Processes src/ with Darklua (__STUDIO_DEV__ = false) into dist/, assembles the reviewed backdrop + HQ, and verifies dist/release.rbxl.
#>
[CmdletBinding()]
param(
    [string]$HqModel = 'assets/exports/SkyCarrierLobby.rbxm',
    [string]$BackdropModel = 'assets/exports/SkyCarrierBackdrop.rbxm'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DistDir = Join-Path $ProjectRoot 'dist'
$ScriptsRbxl = Join-Path $DistDir 'release-scripts.rbxl'
$SkyRbxl = Join-Path $DistDir 'release-sky.rbxl'
$OutRbxl = Join-Path $DistDir 'release.rbxl'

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
try {
    if (Test-Path -LiteralPath $DistDir) {
        Get-ChildItem -LiteralPath $DistDir -Force | Remove-Item -Recurse -Force
    } else {
        New-Item -ItemType Directory -Path $DistDir -Force | Out-Null
    }

    Invoke-NativeStep -Label 'darklua' -Exe 'darklua' -Arguments @('process', '--config', 'darklua.release.json', 'src', 'dist')

    # Verify dev-only Studio markers were completely stripped from dist/
    $devMarkers = @('__StudioServerBridge', '__StudioClientBridge', 'DevkitPerfHudGui', '__DevkitUiStoryPreview')
    $distFiles = Get-ChildItem -LiteralPath $DistDir -Recurse -File -Filter '*.luau'
    foreach ($df in $distFiles) {
        $txt = [System.IO.File]::ReadAllText($df.FullName)
        foreach ($marker in $devMarkers) {
            if ($txt.Contains($marker)) {
                $rel = $df.FullName.Substring($ProjectRoot.Length + 1)
                Write-Host "FAIL [strip-check]: dev marker '$marker' remained in $rel" -ForegroundColor Red
                exit 1
            }
        }
    }

    # Verify runtime asset validation survived Darklua assertion stripping
    foreach ($valRel in @('dist\server\LobbyWorldSelection.luau', 'dist\server\LobbyBackdrop.luau')) {
        $valPath = Join-Path $ProjectRoot $valRel
        $valTxt = [System.IO.File]::ReadAllText($valPath)
        if (-not $valTxt.Contains('error(')) {
            Write-Host "FAIL [validation-check]: $valRel lost runtime error() validation after Darklua" -ForegroundColor Red
            exit 1
        }
    }

    Invoke-NativeStep -Label 'rojo build' -Exe 'rojo' -Arguments @('build', 'build.project.json', '--output', $ScriptsRbxl)
    Invoke-NativeStep -Label 'sky-install' -Exe 'lune' -Arguments @('run', 'scripts/lobby/sky', 'install', $ScriptsRbxl, $SkyRbxl, $BackdropModel)
    Invoke-NativeStep -Label 'hq-install' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'install', $SkyRbxl, $OutRbxl, $HqModel)
    Remove-Item -LiteralPath $ScriptsRbxl -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $SkyRbxl -Force -ErrorAction SilentlyContinue
    Invoke-NativeStep -Label 'sky-validate' -Exe 'lune' -Arguments @('run', 'scripts/lobby/sky', 'validate', $OutRbxl)
    Invoke-NativeStep -Label 'hq-validate' -Exe 'lune' -Arguments @('run', 'scripts/lobby/hq', 'validate', $OutRbxl)
    Invoke-NativeStep -Label 'audit-rbxl' -Exe 'lune' -Arguments @('run', 'scripts/perf/audit_rbxl.luau', '--require-targets', $OutRbxl)

    $sizeKb = [math]::Round((Get-Item -LiteralPath $OutRbxl).Length / 1KB, 1)
    Write-Host "PASS: release build ready at dist/release.rbxl ($sizeKb KB, dev harnesses stripped, backdrop + HQ validated & world-audited)." -ForegroundColor Green
} finally {
    Pop-Location
}
exit 0
