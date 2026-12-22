param(
    [string]$ScriptPath = ''
)
$ErrorActionPreference = 'Stop'
$RepoRoot = Split-Path -Parent $PSScriptRoot
if (-not $ScriptPath) { $ScriptPath = Join-Path $RepoRoot 'installer\GenP-Auto.iss' }
if (-not (Test-Path -LiteralPath $ScriptPath)) { throw "Installer script not found: $ScriptPath" }

$SourcePath = Join-Path $RepoRoot 'work\GenP-v4.2.2-UI\GenP-v4.2.2.au3'
$src = Get-Content -LiteralPath $SourcePath -Raw
if ($src -notmatch 'Global \$g_Version\s*=\s*"([^"]+)"') { throw 'Could not read g_Version from the engine source.' }
$Version = $Matches[1]
$iss = Get-Content -LiteralPath $ScriptPath -Raw
if ($iss -notmatch '#define AppVersion "([^"]+)"') { throw 'Could not read AppVersion from the installer script.' }
$IssVersion = $Matches[1]
if ($IssVersion -ne $Version) {
    throw "Installer AppVersion $IssVersion does not match engine g_Version $Version. Update installer\GenP-Auto.iss."
}
$issFileVersion = ''
if ($iss -match '#define AppFileVersion "([^"]+)"') { $issFileVersion = $Matches[1] }
$expectedParts = @($Version -split '\.')
$expectedFileVersion = if ($expectedParts.Count -ge 3) {
    $take = [Math]::Min(4, $expectedParts.Count)
    $value = ($expectedParts[0..($take - 1)] -join '.')
    if ($take -eq 3) { $value + '.0' } else { $value }
} else { '' }
if ($issFileVersion -ne $expectedFileVersion) {
    throw "Installer AppFileVersion $issFileVersion does not match the Windows version $expectedFileVersion for engine g_Version $Version."
}

$Required = @(
    'GenP-Auto\GenP-Auto.exe',
    'GenP-Auto\GenP-Auto-engine.exe',
    'GenP-Auto\config.ini',
    'GenP-Auto\README.md',
    'GenP-Auto\Topaz\catalog.ini'
    'GenP-Auto\Topaz\models.ini'
    'GenP-Auto\Plugins\catalog.ini'
)
foreach ($rel in $Required) {
    $path = Join-Path $RepoRoot $rel
    if (-not (Test-Path -LiteralPath $path)) { throw "Missing installer input: $rel (run build_release.ps1 / build_ui.ps1 + build_compile.ps1 first)." }
}

$IsccCandidates = @()
if ($env:INNO_SETUP) { $IsccCandidates += $env:INNO_SETUP }
$IsccCandidates += (Join-Path $RepoRoot 'tools\InnoSetup7\ISCC.exe')
$IsccCandidates += (Join-Path $RepoRoot 'tools\InnoSetup6\ISCC.exe')
$IsccCandidates += 'C:\Program Files\Inno Setup 7\ISCC.exe'
$IsccCandidates += 'C:\Program Files (x86)\Inno Setup 7\ISCC.exe'
$IsccCandidates += 'C:\Program Files\Inno Setup 6\ISCC.exe'
$IsccCandidates += 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
$Iscc = $IsccCandidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
if (-not $Iscc) {
    $cmd = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($cmd) { $Iscc = $cmd.Source }
}
if (-not $Iscc) { throw 'Inno Setup compiler (ISCC.exe) not found. Install Inno Setup 7 or set INNO_SETUP.' }

Write-Host "Building installer with $Iscc ..."
& $Iscc $ScriptPath
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with exit code $LASTEXITCODE" }

$OutPath = Join-Path $RepoRoot "GenP-Auto-Setup-v$Version.exe"
if (-not (Test-Path -LiteralPath $OutPath)) { throw "Installer output not found: $OutPath" }
$fi = Get-Item -LiteralPath $OutPath
Write-Host "Installer: $OutPath"
Write-Host "size=$($fi.Length)"
Write-Host ('sha256=' + (Get-FileHash -LiteralPath $OutPath -Algorithm SHA256).Hash)
