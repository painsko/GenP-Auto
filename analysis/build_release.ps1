param(
    [switch]$SkipEngine,
    [switch]$SkipUi,
    [switch]$SkipInstaller,
    [switch]$PortableZip,
    [switch]$NoPortableZip
)
$ErrorActionPreference = 'Stop'
if ($PortableZip -and $NoPortableZip) {
    throw "Use either -PortableZip or -NoPortableZip, not both."
}
$RepoRoot = Split-Path -Parent $PSScriptRoot
$SourceDir = Join-Path $RepoRoot 'work\GenP-v4.2.2-UI'
$ReleaseDir = Join-Path $RepoRoot 'GenP-Auto'
$EngineOut = Join-Path $SourceDir 'GenP-Auto.exe'
$ReleaseEngine = Join-Path $ReleaseDir 'GenP-Auto-engine.exe'

if (-not $SkipEngine) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build_compile.ps1') `
        -SourceDir $SourceDir -SourceFile 'GenP-v4.2.2.au3' -OutFile 'GenP-Auto.exe' -WithMetadata
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $EngineOut)) {
        throw "Engine build failed (exit $LASTEXITCODE)."
    }
    New-Item -ItemType Directory -Force -Path $ReleaseDir | Out-Null
    Copy-Item -LiteralPath $EngineOut -Destination $ReleaseEngine -Force
    Write-Host "Engine EXE: $ReleaseEngine"
}

if (-not $SkipUi) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build_ui.ps1') `
        -OutDir $ReleaseDir -OutFile 'GenP-Auto.exe'
    if ($LASTEXITCODE -ne 0) { throw "UI build failed (exit $LASTEXITCODE)." }
}

# Ship the Topaz catalogue and patch packs next to the engine. Only the source
# assets are copied; runtime downloads, backups, logs and state stay behind.
$TopazSrc = Join-Path $RepoRoot 'Topaz'
if (Test-Path -LiteralPath $TopazSrc) {
    $TopazDst = Join-Path $ReleaseDir 'Topaz'
    if (Test-Path -LiteralPath $TopazDst) {
        Remove-Item -LiteralPath $TopazDst -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $TopazDst | Out-Null
    foreach ($name in @('catalog.ini', 'models.ini', 'README.md')) {
        $srcFile = Join-Path $TopazSrc $name
        if (Test-Path -LiteralPath $srcFile) {
            Copy-Item -LiteralPath $srcFile -Destination (Join-Path $TopazDst $name) -Force
        }
    }
    foreach ($name in @('patches', 'examples')) {
        $srcDir = Join-Path $TopazSrc $name
        if (Test-Path -LiteralPath $srcDir) {
            Copy-Item -LiteralPath $srcDir -Destination (Join-Path $TopazDst $name) -Recurse -Force
        }
    }
    Write-Host "Topaz assets: $TopazDst"
}

# Ship the Plugins catalogue next to the engine. Runtime downloads, backups and
# plugin_states.ini stay local and are never copied from the working tree.
$PluginsSrc = Join-Path $RepoRoot 'Plugins'
if (Test-Path -LiteralPath $PluginsSrc) {
    $PluginsDst = Join-Path $ReleaseDir 'Plugins'
    if (Test-Path -LiteralPath $PluginsDst) {
        Remove-Item -LiteralPath $PluginsDst -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $PluginsDst | Out-Null
    foreach ($name in @('catalog.ini', 'README.md')) {
        $srcFile = Join-Path $PluginsSrc $name
        if (Test-Path -LiteralPath $srcFile) {
            Copy-Item -LiteralPath $srcFile -Destination (Join-Path $PluginsDst $name) -Force
        }
    }
    Write-Host "Plugins assets: $PluginsDst"
}

if (-not $SkipInstaller) {
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build_installer.ps1')
    if ($LASTEXITCODE -ne 0) { throw "Installer build failed (exit $LASTEXITCODE)." }
}

# Releases ship both the Windows installer and the portable ZIP.
# -PortableZip is kept as a compatible no-op; use -NoPortableZip to skip the ZIP.
if (-not $NoPortableZip) {
    & python (Join-Path $PSScriptRoot 'package_release.py')
    if ($LASTEXITCODE -ne 0) { throw "Packaging failed (exit $LASTEXITCODE)." }
}
