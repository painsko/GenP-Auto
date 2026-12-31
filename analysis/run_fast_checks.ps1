<#
.SYNOPSIS
    Runs the GenP-Auto fast verification checks from the repository root.

.DESCRIPTION
    Runs the same checks as the GitHub Actions workflow (.github/workflows/verify.yml):

      * Au3Check (syntax) on work/GenP-v4.2.2-UI/GenP-v4.2.2.au3
      * analysis/verify_source_config.py
      * analysis/check_doc_links.py
      * analysis/test_patch_status.py      (status model, markers and no-pattern outcome; uses the AutoIt interpreter)
      * analysis/test_hosts_required_domains.py (required licensing hosts and DNS flush in both hosts update paths; uses the AutoIt interpreter)
      * analysis/test_ae27_genuine_popup_patch.py (AE 27.0.1.10 popup-scheduler profile, unique pattern and hash; optional real binary)
      * analysis/test_photoshop_281_profile.py (Photoshop 28.1.0.12 exact profile, unique patterns and hash; optional real binary)
      * analysis/test_photoshop_272_profile.py (Photoshop 27.2.0.15 exact profile, GenP 4.2.1 large-file pattern set and hash; optional real binary)
      * analysis/test_acrobat_26322075_profile.py (Acrobat 26.3.22075.0 / NGL 1.17.0.4 exact profiles; optional real files)
      * analysis/test_illustrator_31018_profile.py (Illustrator 31.0.1.8 executable and three UXP exact profiles; optional official files)
      * analysis/test_lightroom_classic_1601_profile.py (Lightroom Classic 16.0.1.1 GenP-equivalent pattern set; optional official binary)
      * analysis/test_wintrust_camera_raw.py (WinTrust / Camera Raw 19.1 compatibility guard; uses the AutoIt interpreter)
      * analysis/test_topaz_patch.py       (Topaz catalogue/models, local-HTTP download flow, pack matching, apply/verify/restore; uses the AutoIt interpreter)
      * analysis/test_package_completion.py (Adobe package-completion language and architecture conditions; uses AutoIt and PowerShell)
      * analysis/test_download_stall.py  (hidden download stall watchdog and stdin isolation; uses AutoIt and PowerShell)
      * analysis/test_acrobat_direct_download.py (Acrobat direct installer manifest/download and Creative Cloud downloader guard; uses AutoIt and PowerShell)
      * analysis/test_adobe_process_safety.py (Adobe process detection never includes GenP-Auto itself; uses the AutoIt interpreter)
      * analysis/test_install_prep_error.py (Install-data failure keeps its specific error instead of an AutoIt declaration error; uses the AutoIt interpreter)
      * analysis/test_plugins_patch.py     (Maxon / Red Giant Plugins module on synthetic fixtures: hash gates, backups, idempotence, hosts, restore; uses the AutoIt interpreter)
      * analysis/test_ui_status_model.mjs  (Home status counts and patch selection helpers; uses Node)
      * analysis/test_ui_install_location.mjs (Install location field, picker and host/demo wiring; uses Node)
      * analysis/test_ui_motion_css.mjs    (loading spinner and reduced-motion guard; uses Node)
      * analysis/test_ui_theme_tiefblau.mjs (Tiefblau light/dark tokens and sidebar contrast; uses Node)
      * analysis/test_ui_polish.mjs        (Home summary strip, Topaz model rows and Plugins host counts; uses Node)
      * analysis/test_ui_topaz_models.mjs  (Topaz model demo flow; uses Node)
      * analysis/test_ui_plugins_catalog.mjs (Plugins catalogue/UI/demo drift and demo flow; uses Node)
      * analysis/test_ui_i18n.mjs          (UI dictionary parity, placeholders and language resolution; uses Node)
      * analysis/test_ui_support_status.mjs (in-app and README Adobe support rows, top GitHub issue action; uses Node)
      * analysis/test_adobe_build_probe.py (read-only Adobe build reporter, evidence ledger and support-table drift; uses Python)
      * analysis/test_lightroom_proxy_profile.py (Lightroom lcs-cops licence payload rewrite and legacyProfile licence type; uses Python)
      * analysis/test_installer_uninstall.py (uninstaller contract; when ISCC.exe is available, also compiles a small fixture and tests silent keep/purge uninstall flows)
      * Topaz CLI status                   (full engine test EXE; catches module globals missing before the UI-CLI dispatch)
      * Topaz download action              (full engine test EXE; catches 2D catalogue rows passed to actions)
      * Plugins CLI status                 (full engine test EXE; parses the tracked Plugins catalogue)
      * analysis/verify_cc6111.py            (needs ignored extracted CC fixtures)
      * analysis/verify_matrix.py            (needs ignored extracted CC fixtures; report only)
      * analysis/test_manifest_parse.py      (needs ignored manifest snapshot + test EXE)
      * analysis/test_migration_fixture.py  (needs test EXE)
      * analysis/test_migration_extra.py    (needs test EXE)

    Fixture-dependent checks are reported as SKIP when their git-ignored inputs are
    not present (a clean checkout / CI). Use -Strict to make SKIPs fail, which is
    the right mode before a release on a fully provisioned machine.

    The ignored test EXE (work/GenP-clitest/GenP-clitest.exe) can be rebuilt from
    the current source with -BuildTestExe (missing or stale) or -RebuildTestExe
    (always). -BuildSourceExe additionally compiles the release source EXE and
    validates PE architecture, admin manifest, version metadata and self-hash
    trailer. test_ui_clickthrough.py is opt-in (-IncludeUiTest) because it needs
    an interactive desktop and drives the real mouse.

    The runner never edits tracked source, config, docs, release files or test
    scripts. Three legacy test scripts hardcode ROOT = F:\Projekte\Apps\AfterEffectsTry;
    when the repository is checked out elsewhere (CI), the runner runs a temporary
    copy under work/ci-automation/tmp/shims with only that ROOT literal rewritten
    to the actual repo root.

.PARAMETER BuildTestExe
    Build work/GenP-clitest/GenP-clitest.exe when it is missing or older than the
    source/config/resources it is compiled from. Required for migration tests in
    a clean checkout (CI).

.PARAMETER RebuildTestExe
    Always rebuild the test EXE (implies -BuildTestExe).

.PARAMETER BuildSourceExe
    Compile work/GenP-v4.2.2-UI/GenP-Auto.exe from the current source (same
    compiler flags/metadata/self-hash trailer as the release build) and validate
    it. The output is a verification artifact, not a published release.

.PARAMETER IncludeUiTest
    Also run analysis/test_ui_clickthrough.py. Needs an interactive desktop; the
    test performs real mouse clicks and kills any GenP-clitest.exe process. Not
    used by CI.

.PARAMETER Strict
    Treat every SKIP as a failure. Use on a machine that has the ignored fixtures
    and the compiled test EXE to verify the complete check list.

.PARAMETER ShowOutput
    Print the full output of every check (failures are always printed). Full
    output is written to work/ci-automation/logs either way.

.PARAMETER PythonPath
    Explicit python.exe to use. Defaults to $env:GENP_PYTHON, then python/python3/py
    on PATH.

.PARAMETER Au3CheckPath
    Explicit Au3Check.exe. Defaults to $env:AU3CHECK. The runner also searches the
    untracked local tools/autoit/install, common AutoIt install folders and PATH.

.PARAMETER AutoItDir
    Explicit AutoIt install directory (the folder containing Au3Check.exe and
    Aut2Exe\). Defaults to $env:AUTOIT_DIR. Used for Aut2Exe when building.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File .\analysis\run_fast_checks.ps1

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File .\analysis\run_fast_checks.ps1 -BuildTestExe -BuildSourceExe

.EXAMPLE
    # Release gate on a fully provisioned machine (all fixtures + test EXE present):
    powershell -NoProfile -ExecutionPolicy Bypass -File .\analysis\run_fast_checks.ps1 -Strict -BuildTestExe

.NOTES
    Exit code: 0 when every check that ran passed and (unless -Strict) any SKIP is
    acceptable; 1 otherwise. Windows PowerShell 5.1 and PowerShell 7 compatible.
#>
[CmdletBinding()]
param(
    [switch]$BuildTestExe,
    [switch]$RebuildTestExe,
    [switch]$BuildSourceExe,
    [switch]$IncludeUiTest,
    [switch]$Strict,
    [switch]$ShowOutput,
    [string]$PythonPath = $env:GENP_PYTHON,
    [string]$Au3CheckPath = $env:AU3CHECK,
    [string]$AutoItDir = $env:AUTOIT_DIR
)

$ErrorActionPreference = 'Stop'

$Root = Split-Path -Parent $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
$Root = (Resolve-Path -LiteralPath $Root).Path
Set-Location -LiteralPath $Root

$SourceDir = Join-Path $Root 'work\GenP-v4.2.2-UI'
$SourceFileName = 'GenP-v4.2.2.au3'
$SourcePath = Join-Path $SourceDir $SourceFileName
$ConfigPath = Join-Path $SourceDir 'config.ini'
$SourceOutExe = Join-Path $SourceDir 'GenP-Auto.exe'
$LogDir = Join-Path $Root 'work\ci-automation\logs'
$TmpDir = Join-Path $Root 'work\ci-automation\tmp'
$ClitestDir = Join-Path $Root 'work\GenP-clitest'
$ClitestExe = Join-Path $ClitestDir 'GenP-clitest.exe'
$ManifestPath = Join-Path $Root 'analysis\_downloads\manifest_v6.xml'
$HardcodedRoot = 'F:\Projekte\Apps\AfterEffectsTry'

# ---------------------------------------------------------------------------
# Result plumbing
# ---------------------------------------------------------------------------

$script:Results = @()
$script:Counter = 0
$script:RunStart = Get-Date
$script:PythonExe = $null
$script:PythonVersion = ''
$script:AutoItExe = $null
$script:Aut2Exe = $null
$script:IncludeDir = $null
$script:ClitestState = 'missing'   # missing | stale | fresh | build-failed
$script:ClitestStateNote = ''

function Add-CheckResult {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][ValidateSet('PASS', 'FAIL', 'SKIP')][string]$Status,
        [string]$Detail = '',
        [double]$Seconds = 0,
        [string[]]$Output = @(),
        [string]$Command = '',
        [string]$Note = ''
    )

    $script:Counter++
    $safeName = ($Name -replace '[^A-Za-z0-9._-]', '_')
    $logPath = Join-Path $LogDir ('{0:D2}_{1}.log' -f $script:Counter, $safeName)

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('CHECK:    ' + $Name)
    [void]$sb.AppendLine('STATUS:   ' + $Status)
    [void]$sb.AppendLine('DETAIL:   ' + $Detail)
    [void]$sb.AppendLine('DURATION: ' + ([math]::Round($Seconds, 1)).ToString() + 's')
    if ($Command) { [void]$sb.AppendLine('COMMAND:  ' + $Command) }
    if ($Note) { [void]$sb.AppendLine('NOTE:     ' + $Note) }
    [void]$sb.AppendLine('--- OUTPUT ---')
    if ($Output -and @($Output).Count -gt 0) {
        foreach ($line in @($Output)) { [void]$sb.AppendLine([string]$line) }
    } else {
        [void]$sb.AppendLine('(no output)')
    }
    [System.IO.File]::WriteAllText($logPath, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))

    $result = [pscustomobject]@{
        Name    = $Name
        Status  = $Status
        Detail  = $Detail
        Seconds = [math]::Round($Seconds, 1)
        Log     = $logPath
    }
    $script:Results += $result

    $color = switch ($Status) { 'PASS' { 'Green' } 'FAIL' { 'Red' } default { 'Yellow' } }
    $suffix = ''
    if ($Detail) { $suffix = ' - ' + $Detail }
    Write-Host ("[{0}] {1} ({2:N1}s){3}" -f $Status, $Name, $Seconds, $suffix) -ForegroundColor $color

    if (($Status -eq 'FAIL' -or $ShowOutput) -and $Output -and @($Output).Count -gt 0) {
        foreach ($line in @($Output)) { Write-Host ('    | ' + [string]$line) }
    }
}

function Find-OutputLine {
    param([string[]]$Output, [string]$Pattern)
    $found = @($Output | Where-Object { $_ -match $Pattern })
    if ($found.Count -eq 0) { return '' }
    return [string]$found[$found.Count - 1]
}

# ---------------------------------------------------------------------------
# Process helpers (Windows PowerShell 5.1 compatible)
# ---------------------------------------------------------------------------

function Invoke-Native {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath,
        [string[]]$ArgumentList = @(),
        [string]$WorkingDirectory = $Root
    )

    $prevErrorAction = $ErrorActionPreference
    $prevLocation = Get-Location
    try {
        $ErrorActionPreference = 'Continue'
        Set-Location -LiteralPath $WorkingDirectory
        $global:LASTEXITCODE = 0
        if ($ArgumentList -and $ArgumentList.Count -gt 0) {
            $raw = & $FilePath @ArgumentList 2>&1
        } else {
            $raw = & $FilePath 2>&1
        }
        $code = $LASTEXITCODE
        if ($null -eq $code) { $code = 0 }
        $lines = @()
        if ($null -ne $raw) {
            foreach ($item in @($raw)) { $lines += [string]$item }
        }
        return [pscustomobject]@{ ExitCode = [int]$code; Output = $lines }
    } finally {
        $ErrorActionPreference = $prevErrorAction
        Set-Location -LiteralPath $prevLocation.Path
    }
}

function Invoke-PythonFile {
    param(
        [Parameter(Mandatory = $true)][string]$ScriptPath,
        [string]$WorkingDirectory = $Root,
        [string]$DisplayPath = ''
    )

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $res = Invoke-Native -FilePath $script:PythonExe -ArgumentList @($ScriptPath) -WorkingDirectory $WorkingDirectory
    $sw.Stop()
    if (-not $DisplayPath) {
        $DisplayPath = $ScriptPath
        if ($DisplayPath.StartsWith($Root, [System.StringComparison]::OrdinalIgnoreCase)) {
            $DisplayPath = $DisplayPath.Substring($Root.Length).TrimStart('\', '/')
        }
    }
    return [pscustomobject]@{
        ExitCode = $res.ExitCode
        Output   = $res.Output
        Seconds  = $sw.Elapsed.TotalSeconds
        Command  = ('python ' + $DisplayPath)
    }
}

function Invoke-Aut2Exe {
    param(
        [Parameter(Mandatory = $true)][string]$Aut2ExePath,
        [Parameter(Mandatory = $true)][string]$InputFile,
        [Parameter(Mandatory = $true)][string]$OutFile,
        [Parameter(Mandatory = $true)][string]$WorkingDirectory,
        [string]$IconFile = '',
        [string]$MetadataArgs = '',
        [string]$MitmdumpHoldPath = '',
        [int]$TimeoutSeconds = 300
    )

    $envRoot = Join-Path $TmpDir 'a2e'
    $tempRoot = Join-Path $envRoot 'Temp'
    $localApp = Join-Path $envRoot 'AutoIt v3\Aut2exe'
    New-Item -ItemType Directory -Force -Path $localApp, $tempRoot | Out-Null

    $argLine = '/in "' + $InputFile + '" /out "' + $OutFile + '"'
    if ($IconFile) { $argLine += ' /icon "' + $IconFile + '"' }
    $argLine += ' /comp 2 /nopack /x64'
    if ($MetadataArgs) { $argLine += ' ' + $MetadataArgs }

    $hold = $null
    if ($MitmdumpHoldPath -and (Test-Path -LiteralPath $MitmdumpHoldPath -PathType Leaf)) {
        # Same protection as analysis/build_compile.ps1: keep mitmdump.exe open
        # (read sharing only, no delete sharing) so Defender cannot remove it mid-compile.
        try {
            $hold = [System.IO.File]::Open($MitmdumpHoldPath, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::Read)
        } catch {
            $hold = $null
        }
    }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Aut2ExePath
    $psi.Arguments = $argLine
    $psi.WorkingDirectory = $WorkingDirectory
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $psi.EnvironmentVariables['LOCALAPPDATA'] = $envRoot
    $psi.EnvironmentVariables['TEMP'] = $tempRoot
    $psi.EnvironmentVariables['TMP'] = $tempRoot

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $timedOut = $false
    $code = -1
    $stdout = ''
    $stderr = ''
    $p = $null
    try {
        $p = [System.Diagnostics.Process]::Start($psi)
        if (-not $p.WaitForExit($TimeoutSeconds * 1000)) {
            $timedOut = $true
            try { $p.Kill() } catch { }
        } else {
            $code = $p.ExitCode
        }
        $stdout = $p.StandardOutput.ReadToEnd()
        $stderr = $p.StandardError.ReadToEnd()
    } finally {
        $sw.Stop()
        if ($hold) { $hold.Dispose() }
        if ($p) { $p.Dispose() }
    }

    $lines = @()
    foreach ($chunk in @($stdout, $stderr)) {
        if ($chunk) {
            foreach ($line in ($chunk -split "`r?`n")) {
                if ($line.Trim()) { $lines += $line }
            }
        }
    }
    return [pscustomobject]@{
        ExitCode = [int]$code
        TimedOut = $timedOut
        Output   = $lines
        Seconds  = $sw.Elapsed.TotalSeconds
        Command  = ('Aut2exe: ' + $argLine)
    }
}

function Get-SourceMetadata {
    param([Parameter(Mandatory = $true)][string]$SourceFilePath)

    $text = [System.IO.File]::ReadAllText($SourceFilePath)
    $version = '0.0.0'
    $m = [regex]::Match($text, 'Global \$g_Version\s*=\s*"([^"]+)"')
    if ($m.Success) { $version = $m.Groups[1].Value }
    $fileVersion = $version
    $vParts = @($version -split '\.')
    if ($vParts.Count -ge 3) {
        $take = [Math]::Min(4, $vParts.Count)
        $fileVersion = ($vParts[0..($take - 1)] -join '.')
        if ($take -eq 3) { $fileVersion = $fileVersion + '.0' }
    }
    if ($fileVersion -notmatch '^\d+\.\d+\.\d+\.\d+$') { $fileVersion = '0.0.0.0' }
    $metadata = '/execlevel REQUIREADMINISTRATOR /companyname "GenP-Auto" /filedescription "GenP-Auto - Adobe download, install, migrate and patch" /productname "GenP-Auto" /fileversion "' + $fileVersion + '" /productversion "' + $fileVersion + '" /legalcopyright "GenP-Auto 2026 (community)" /comments "GenP-Auto v' + $version + ' community build by Pyno"'
    return [pscustomobject]@{ Version = $version; FileVersion = $fileVersion; Args = $metadata }
}

function Add-SelfHashTrailer {
    param([Parameter(Mandatory = $true)][string]$ExePath)

    $magic = 'GENP_SELFHASH_01'
    $bytes = [System.IO.File]::ReadAllBytes($ExePath)
    if ($bytes.Length -gt 80) {
        $tail = [System.Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 80, 16)
        if ($tail -eq $magic) {
            return [pscustomobject]@{ Appended = $false; Hash = '' }
        }
    }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $hash = $sha.ComputeHash($bytes) } finally { $sha.Dispose() }
    $hex = -join ($hash | ForEach-Object { $_.ToString('X2') })
    $trailer = [System.Text.Encoding]::ASCII.GetBytes($magic + $hex)
    $newBytes = New-Object byte[] ($bytes.Length + $trailer.Length)
    [Array]::Copy($bytes, 0, $newBytes, 0, $bytes.Length)
    [Array]::Copy($trailer, 0, $newBytes, $bytes.Length, $trailer.Length)
    [System.IO.File]::WriteAllBytes($ExePath, $newBytes)
    return [pscustomobject]@{ Appended = $true; Hash = $hex }
}

function Test-SelfHashTrailer {
    param([Parameter(Mandatory = $true)][string]$ExePath)

    $bytes = [System.IO.File]::ReadAllBytes($ExePath)
    if ($bytes.Length -le 80) { return $false }
    $tail = [System.Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 80, 16)
    if ($tail -ne 'GENP_SELFHASH_01') { return $false }
    $stored = [System.Text.Encoding]::ASCII.GetString($bytes, $bytes.Length - 64, 64)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $body = New-Object byte[] ($bytes.Length - 80)
    [Array]::Copy($bytes, 0, $body, 0, $body.Length)
    try { $hash = $sha.ComputeHash($body) } finally { $sha.Dispose() }
    $actual = -join ($hash | ForEach-Object { $_.ToString('X2') })
    return ($stored -eq $actual)
}

function Get-ExeFacts {
    param([Parameter(Mandatory = $true)][string]$ExePath, [string]$ExpectedVersion = '')

    $facts = [ordered]@{
        Size            = 0
        PeMachine       = 0
        HasAdmin        = $false
        HasAsInvoker    = $false
        FileVersion     = ''
        ProductVersion  = ''
        VersionMatches  = $false
        Sha256          = ''
    }
    $bytes = [System.IO.File]::ReadAllBytes($ExePath)
    $facts.Size = $bytes.Length
    if ($bytes.Length -lt 64) { return [pscustomobject]$facts }
    $peOffset = [System.BitConverter]::ToInt32($bytes, 0x3c)
    if ($peOffset -gt 0 -and ($peOffset + 6) -lt $bytes.Length) {
        $facts.PeMachine = [System.BitConverter]::ToUInt16($bytes, $peOffset + 4)
    }
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    $facts.HasAdmin = $ascii.Contains('requireAdministrator')
    $facts.HasAsInvoker = $ascii.Contains('asInvoker')
    $vi = (Get-Item -LiteralPath $ExePath).VersionInfo
    $facts.FileVersion = [string]$vi.FileVersion
    $facts.ProductVersion = [string]$vi.ProductVersion
    if ($ExpectedVersion) {
        $wantedVersion = $ExpectedVersion
        $vParts = @($ExpectedVersion -split '\.')
        if ($vParts.Count -ge 3) {
            $take = [Math]::Min(4, $vParts.Count)
            $wantedVersion = ($vParts[0..($take - 1)] -join '.')
            if ($take -eq 3) { $wantedVersion = $wantedVersion + '.0' }
        }
        $wanted = @($wantedVersion, $ExpectedVersion)
        $facts.VersionMatches = ($wanted -contains $facts.FileVersion.Trim()) -and ($wanted -contains $facts.ProductVersion.Trim())
    }
    $facts.Sha256 = (Get-FileHash -LiteralPath $ExePath -Algorithm SHA256).Hash
    return [pscustomobject]$facts
}

# ---------------------------------------------------------------------------
# Tool / fixture discovery
# ---------------------------------------------------------------------------

function Resolve-Python {
    $candidates = @()
    if ($PythonPath) { $candidates += $PythonPath }
    $candidates += 'python', 'python3', 'py'
    foreach ($candidate in $candidates) {
        if (-not $candidate) { continue }
        $resolved = $null
        if (Test-Path -LiteralPath $candidate -PathType Leaf) {
            $resolved = (Resolve-Path -LiteralPath $candidate).Path
        } else {
            $cmd = Get-Command $candidate -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($cmd) {
                if ($cmd.CommandType -eq 'Application' -and $cmd.Name -match '^py(\.exe)?$') {
                    try {
                        $exe = & $cmd.Source -3 -c "import sys; print(sys.executable)" 2>$null
                        if ($LASTEXITCODE -eq 0 -and $exe) { $resolved = ([string]($exe | Select-Object -First 1)).Trim() }
                    } catch { $resolved = $null }
                } elseif ($cmd.CommandType -eq 'Application') {
                    $resolved = $cmd.Source
                }
            }
        }
        if ($resolved -and (Test-Path -LiteralPath $resolved -PathType Leaf)) {
            try {
                $ver = & $resolved -c "import sys; print('%d.%d' % sys.version_info[:2])" 2>$null
                if ($LASTEXITCODE -eq 0 -and $ver) {
                    $v = ([string]($ver | Select-Object -First 1)).Trim()
                    $parts = $v.Split('.')
                    if ($parts.Count -ge 2 -and ([int]$parts[0] -gt 3 -or ([int]$parts[0] -eq 3 -and [int]$parts[1] -ge 8))) {
                        return [pscustomobject]@{ Exe = $resolved; Version = $v }
                    }
                }
            } catch { }
        }
    }
    return $null
}

function Resolve-Au3Check {
    $candidates = @()
    if ($Au3CheckPath) { $candidates += $Au3CheckPath }
    if ($AutoItDir) {
        $candidates += (Join-Path $AutoItDir 'Au3Check.exe')
        $candidates += (Join-Path $AutoItDir 'install\Au3Check.exe')
    }
    $candidates += (Join-Path $Root 'tools\autoit\install\Au3Check.exe')
    $candidates += (Join-Path $Root 'tools\autoit\Au3Check.exe')
    if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'AutoIt3\Au3Check.exe') }
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'AutoIt3\Au3Check.exe') }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\AutoIt3\Au3Check.exe') }
    $cmd = Get-Command 'Au3Check.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $candidates += $cmd.Source }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    return $null
}

function Resolve-Aut2Exe {
    $candidates = @()
    if ($env:AUT2EXE) { $candidates += $env:AUT2EXE }
    if ($AutoItDir) {
        $candidates += (Join-Path $AutoItDir 'Aut2Exe\Aut2exe_x64.exe')
        $candidates += (Join-Path $AutoItDir 'Aut2Exe\Aut2exe.exe')
        $candidates += (Join-Path $AutoItDir 'install\Aut2Exe\Aut2exe_x64.exe')
    }
    if ($script:AutoItExe) {
        $au3Dir = Split-Path -Parent $script:AutoItExe
        $candidates += (Join-Path $au3Dir 'Aut2Exe\Aut2exe_x64.exe')
        $candidates += (Join-Path $au3Dir 'Aut2Exe\Aut2exe.exe')
    }
    $candidates += (Join-Path $Root 'tools\autoit\install\Aut2Exe\Aut2exe_x64.exe')
    if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'AutoIt3\Aut2Exe\Aut2exe_x64.exe') }
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'AutoIt3\Aut2Exe\Aut2exe_x64.exe') }
    if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\AutoIt3\Aut2Exe\Aut2exe_x64.exe') }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    return $null
}

function Resolve-IncludeDir {
    $candidates = @()
    if ($AutoItDir) { $candidates += (Join-Path $AutoItDir 'Include') }
    if ($script:AutoItExe) { $candidates += (Join-Path (Split-Path -Parent $script:AutoItExe) 'Include') }
    $candidates += (Join-Path $Root 'tools\autoit\install\Include')
    if (${env:ProgramFiles(x86)}) { $candidates += (Join-Path ${env:ProgramFiles(x86)} 'AutoIt3\Include') }
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'AutoIt3\Include') }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Container)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }
    return $null
}

function Test-Fixtures {
    param([string[]]$RelativePaths)
    $missing = @()
    foreach ($rel in $RelativePaths) {
        if (-not (Test-Path -LiteralPath (Join-Path $Root $rel))) { $missing += $rel }
    }
    return $missing
}

function Get-ClitestInputNewest {
    $paths = @(
        (Join-Path $Root 'analysis\make_clitest.py'),
        (Join-Path $SourceDir 'GenP-v4.2.2.au3'),
        (Join-Path $SourceDir 'config.ini'),
        (Join-Path $SourceDir 'Skull.ico'),
        (Join-Path $SourceDir 'upx.exe'),
        (Join-Path $SourceDir 'wintrust.dll')
    )
    $includes = Join-Path $SourceDir 'includes'
    if (Test-Path -LiteralPath $includes -PathType Container) {
        $paths += @(Get-ChildItem -LiteralPath $includes -File | ForEach-Object { $_.FullName })
    }
    $resources = Join-Path $SourceDir 'resources'
    if (Test-Path -LiteralPath $resources -PathType Container) {
        $paths += @(Get-ChildItem -LiteralPath $resources -Recurse -File | ForEach-Object { $_.FullName })
    }
    $newest = [datetime]::MinValue
    foreach ($p in $paths) {
        if ($p -and (Test-Path -LiteralPath $p -PathType Leaf)) {
            $t = (Get-Item -LiteralPath $p).LastWriteTimeUtc
            if ($t -gt $newest) { $newest = $t }
        }
    }
    return $newest
}

function New-RootShimmedScript {
    param([Parameter(Mandatory = $true)][string]$RelativeScriptPath)

    $original = Join-Path $Root $RelativeScriptPath
    $rootNorm = $Root.TrimEnd([char[]]@('\', '/'))
    if ($rootNorm -ieq $HardcodedRoot) {
        return [pscustomobject]@{ Path = $original; Rewritten = $false; Error = ''; Note = '' }
    }
    $text = [System.IO.File]::ReadAllText($original)
    $literal = 'ROOT = r"' + $HardcodedRoot + '"'
    if (-not $text.Contains($literal)) {
        if ($text -match '(?m)^\s*ROOT\s*=') {
            # Scripts added in v4.2.2.4 resolve ROOT from __file__; run them
            # unchanged in any checkout instead of treating that as an error.
            if ($text -match '(?m)^\s*ROOT\s*=.*__file__') {
                return [pscustomobject]@{ Path = $original; Rewritten = $false; Error = ''; Note = 'repo-relative ROOT' }
            }
            $msg = 'Hardcoded ROOT assignment in ' + $RelativeScriptPath + ' was not the expected literal; cannot rewrite it for this checkout. Update run_fast_checks.ps1.'
            return [pscustomobject]@{ Path = $null; Rewritten = $false; Error = $msg; Note = '' }
        }
        # Script no longer hardcodes a root: run it as-is.
        return [pscustomobject]@{ Path = $original; Rewritten = $false; Error = ''; Note = '' }
    }
    $shimDir = Join-Path $TmpDir 'shims'
    New-Item -ItemType Directory -Force -Path $shimDir | Out-Null
    $shimPath = Join-Path $shimDir ([System.IO.Path]::GetFileName($RelativeScriptPath))
    $newText = $text.Replace($literal, 'ROOT = r"' + $rootNorm + '"')
    [System.IO.File]::WriteAllText($shimPath, $newText, (New-Object System.Text.UTF8Encoding($false)))
    $note = $RelativeScriptPath + ' hardcodes ROOT = ' + $HardcodedRoot + '; ran a temporary copy with ROOT rewritten to ' + $rootNorm + ' (tracked script untouched).'
    return [pscustomobject]@{ Path = $shimPath; Rewritten = $true; Error = ''; Note = $note }
}

# ---------------------------------------------------------------------------
# Test EXE build (needed by manifest + migration checks; opt-in)
# ---------------------------------------------------------------------------

function Build-ClitestExe {
    $allowBuild = $BuildTestExe -or $RebuildTestExe -or $IncludeUiTest
    $needsBuild = $false
    $reason = ''
    if (-not (Test-Path -LiteralPath $ClitestExe -PathType Leaf)) {
        $needsBuild = $true
        $reason = 'missing'
    } elseif ($RebuildTestExe) {
        $needsBuild = $true
        $reason = 'forced rebuild'
    } else {
        $newestInput = Get-ClitestInputNewest
        if ((Get-Item -LiteralPath $ClitestExe).LastWriteTimeUtc -lt $newestInput) {
            $needsBuild = $true
            $reason = 'older than source'
        }
    }

    if (-not $needsBuild) {
        if (Test-Path -LiteralPath $ClitestExe -PathType Leaf) {
            $script:ClitestState = 'fresh'
            $script:ClitestStateNote = 'up to date'
        }
        return
    }

    if (-not (Test-Path -LiteralPath $ClitestExe -PathType Leaf)) {
        $script:ClitestState = 'missing'
        $script:ClitestStateNote = 'work/GenP-clitest/GenP-clitest.exe not built'
    } else {
        $script:ClitestState = 'stale'
        $script:ClitestStateNote = 'work/GenP-clitest/GenP-clitest.exe is older than the source'
    }
    if (-not $allowBuild) {
        $script:ClitestStateNote += '; pass -BuildTestExe to rebuild it'
        return
    }

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @()
    $buildOk = $true
    $detail = ''
    $note = ''

    # 1) Generate the no-admin CLI test source from the current working source.
    if (-not $script:PythonExe) {
        $buildOk = $false
        $detail = 'cannot run analysis/make_clitest.py: Python not available'
    } else {
        $make = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\make_clitest.py') -DisplayPath 'analysis/make_clitest.py'
        $output += $make.Output
        if ($make.ExitCode -ne 0) {
            $buildOk = $false
            $detail = "analysis/make_clitest.py failed (exit $($make.ExitCode))"
        }
    }

    # 2) Compile it with Aut2Exe (no release metadata, no admin manifest).
    if ($buildOk) {
        if (-not $script:Aut2Exe) {
            $buildOk = $false
            $detail = 'Aut2Exe not found (needed to build the test EXE)'
        } else {
            $inputFile = Join-Path $ClitestDir 'GenP-clitest.au3'
            $compile = Invoke-Aut2Exe -Aut2ExePath $script:Aut2Exe -InputFile $inputFile -OutFile $ClitestExe -WorkingDirectory $ClitestDir -IconFile (Join-Path $ClitestDir 'Skull.ico') -MitmdumpHoldPath (Join-Path $ClitestDir 'resources\mitmproxy\mitmdump.exe')
            $output += $compile.Output
            $note = 'Compiled with ' + $script:Aut2Exe + ' (no admin manifest; hidden CLI modes for local fixture tests).'
            if ($compile.TimedOut) {
                $buildOk = $false
                $detail = 'Aut2Exe timed out after 300s'
            } elseif ($compile.ExitCode -ne 0) {
                $buildOk = $false
                $detail = "Aut2Exe failed (exit $($compile.ExitCode))"
            } elseif (-not (Test-Path -LiteralPath $ClitestExe -PathType Leaf)) {
                $buildOk = $false
                $detail = 'Aut2Exe exited 0 but GenP-clitest.exe was not created'
            } else {
                $size = (Get-Item -LiteralPath $ClitestExe).Length
                if ($size -lt 20000000) {
                    $buildOk = $false
                    $detail = "GenP-clitest.exe is suspiciously small ($size bytes): resources were not embedded"
                } else {
                    # The app verifies its own GENP_SELFHASH_01 trailer at startup.
                    # A test EXE without it would show the legacy self-hash warning
                    # dialog and change its window title, blocking UI automation.
                    $trailer = Add-SelfHashTrailer -ExePath $ClitestExe
                    $trailerOk = Test-SelfHashTrailer -ExePath $ClitestExe
                    $finalSize = (Get-Item -LiteralPath $ClitestExe).Length
                    $output += ('self-hash trailer appended=' + $trailer.Appended + '; valid=' + $trailerOk)
                    if (-not $trailerOk) {
                        $buildOk = $false
                        $detail = 'GenP-clitest.exe was built but its GENP_SELFHASH_01 trailer is missing or invalid'
                    } else {
                        $detail = ('compiled in {0:N1}s, {1:N0} bytes after self-hash trailer ({2})' -f $compile.Seconds, $finalSize, $reason)
                    }
                }
            }
        }
    }
    $sw.Stop()
    if ($buildOk) {
        $script:ClitestState = 'fresh'
        $script:ClitestStateNote = 'built from current source'
        Add-CheckResult -Name 'Build: GenP-clitest.exe' -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'python analysis/make_clitest.py + Aut2Exe' -Note $note
    } else {
        $script:ClitestState = 'build-failed'
        $script:ClitestStateNote = 'test EXE build failed'
        Add-CheckResult -Name 'Build: GenP-clitest.exe' -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'python analysis/make_clitest.py + Aut2Exe' -Note $note
    }
}

# ---------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------

function Invoke-Au3Check {
    if (-not $script:AutoItExe) {
        Add-CheckResult -Name 'Au3Check' -Status 'FAIL' -Detail ('Au3Check.exe not found. Searched: -Au3CheckPath, $env:AU3CHECK, -AutoItDir, tools\autoit\install\Au3Check.exe, common AutoIt3 install folders and PATH.') -Note 'Install AutoIt 3.3.16.1 or pass -Au3CheckPath / set AU3CHECK.'
        return
    }
    $argList = @('-q')
    if ($script:IncludeDir) { $argList += @('-I', $script:IncludeDir) }
    $argList += $SourceFileName

    Push-Location -LiteralPath $SourceDir
    try {
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $res = Invoke-Native -FilePath $script:AutoItExe -ArgumentList $argList -WorkingDirectory $SourceDir
        $sw.Stop()
    } finally {
        Pop-Location
    }

    $note = 'Au3Check: ' + $script:AutoItExe
    if ($script:IncludeDir) { $note += '; include dir: ' + $script:IncludeDir }
    if ($res.ExitCode -eq 0) {
        if ($res.Output.Count -eq 0) {
            $detail = 'exit 0, no warnings or errors'
        } else {
            $detail = "exit 0 ($($res.Output.Count) output lines; see log)"
        }
        Add-CheckResult -Name 'Au3Check' -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $res.Output -Command ('Au3Check -q ' + ($argList -join ' ')) -Note $note
    } else {
        Add-CheckResult -Name 'Au3Check' -Status 'FAIL' -Detail "exit $($res.ExitCode)" -Seconds $sw.Elapsed.TotalSeconds -Output $res.Output -Command ('Au3Check -q ' + ($argList -join ' ')) -Note $note
    }
}

function Invoke-VerifySourceConfig {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'verify_source_config.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\verify_source_config.py') -DisplayPath 'analysis/verify_source_config.py'
    $resultLine = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $resultLine -match 'RESULT:\s*PASS') {
        $srcVer = (Find-OutputLine -Output $r.Output -Pattern '^source g_Version:') -replace '^source g_Version:\s*', ''
        $cfgVer = (Find-OutputLine -Output $r.Output -Pattern '^config ConfigVer:') -replace '^config ConfigVer:\s*', ''
        $detail = 'RESULT: PASS'
        if ($srcVer -and $cfgVer) { $detail += " (source $srcVer, config $cfgVer)" }
        Add-CheckResult -Name 'verify_source_config.py' -Status 'PASS' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($resultLine) { $detail += '; ' + $resultLine } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'verify_source_config.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-CheckDocLinks {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'check_doc_links.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\check_doc_links.py') -DisplayPath 'analysis/check_doc_links.py'
    $missingLine = Find-OutputLine -Output $r.Output -Pattern '^missing links:'
    $checkedLine = Find-OutputLine -Output $r.Output -Pattern '^checked files:'
    # The script always exits 0; a missing link is only visible in its output, so
    # require an explicit empty list.
    if ($r.ExitCode -eq 0 -and $missingLine -match 'missing links:\s*\[\]') {
        $detail = '' + $checkedLine + ', missing links: []'
        Add-CheckResult -Name 'check_doc_links.py' -Status 'PASS' -Detail $detail.Trim(', ') -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($missingLine) { $detail += '; ' + $missingLine } else { $detail += '; no "missing links:" line in output' }
        Add-CheckResult -Name 'check_doc_links.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-PatchStatusTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_patch_status.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_patch_status.py') -DisplayPath 'analysis/test_patch_status.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_patch_status.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks for the patch status model, unverified markers and no-pattern outcomes.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_patch_status.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-TopazPatchTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_topaz_patch.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_topaz_patch.py') -DisplayPath 'analysis/test_topaz_patch.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_topaz_patch.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks for Topaz product/model catalogues, local-HTTP download/resume/extract/register flow, patch pack apply/verify/restore and rejection paths.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_topaz_patch.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-PluginsPatchTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_plugins_patch.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_plugins_patch.py') -DisplayPath 'analysis/test_plugins_patch.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_plugins_patch.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks for the Maxon / Red Giant Plugins module on synthetic fixtures: hash-gated byte patches, backups, idempotence, untracked-version refusal, Topaz path exclusion, hosts block markers and restore.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_plugins_patch.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-PackageCompletionTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_package_completion.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_package_completion.py') -DisplayPath 'analysis/test_package_completion.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_package_completion.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt and PowerShell regression checks for Adobe package-completion language and architecture conditions against a local HTTP fixture.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_package_completion.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-DownloadStallTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_download_stall.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_download_stall.py') -DisplayPath 'analysis/test_download_stall.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_download_stall.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt and PowerShell regression checks for the hidden download stall watchdog, process-tree shutdown and progress reset.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_download_stall.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-AcrobatDirectDownloadTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_acrobat_direct_download.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_acrobat_direct_download.py') -DisplayPath 'analysis/test_acrobat_direct_download.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_acrobat_direct_download.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt and PowerShell regression checks for the direct Acrobat installer manifest and resume download, direct workspace detection, and the Creative Cloud downloader guard.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_acrobat_direct_download.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-AdobeProcessSafetyTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_adobe_process_safety.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_adobe_process_safety.py') -DisplayPath 'analysis/test_adobe_process_safety.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_adobe_process_safety.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks that GenP-Auto never classifies or stops itself as an Adobe process, including when it runs from an Adobe-named folder.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_adobe_process_safety.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-InstallPrepErrorTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_install_prep_error.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_install_prep_error.py') -DisplayPath 'analysis/test_install_prep_error.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_install_prep_error.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks that install-data preparation errors keep their specific message and download globals are initialized before the CLI/UI dispatch.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_install_prep_error.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-HostsRequiredDomainsTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_hosts_required_domains.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_hosts_required_domains.py') -DisplayPath 'analysis/test_hosts_required_domains.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_hosts_required_domains.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'AutoIt regression checks for the required licensing hosts and DNS flush in both hosts update paths.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_hosts_required_domains.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-Ae27GenuinePopupPatchTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_ae27_genuine_popup_patch.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_ae27_genuine_popup_patch.py') -DisplayPath 'analysis/test_ae27_genuine_popup_patch.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_ae27_genuine_popup_patch.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static profile checks plus a hash-checked real binary test when AE 27.0.1.10 jpeg_wrapper.dll is present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_ae27_genuine_popup_patch.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-Photoshop281ProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_photoshop_281_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_photoshop_281_profile.py') -DisplayPath 'analysis/test_photoshop_281_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_photoshop_281_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static exact-profile checks plus hash-checked pattern application when the official Photoshop 28.1.0.12 fixture is present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_photoshop_281_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-Photoshop272ProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_photoshop_272_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_photoshop_272_profile.py') -DisplayPath 'analysis/test_photoshop_272_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_photoshop_272_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static exact-profile checks plus hash-checked pattern application when the official Photoshop 27.2.0.15 fixture is present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_photoshop_272_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-Acrobat26322075ProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_acrobat_26322075_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_acrobat_26322075_profile.py') -DisplayPath 'analysis/test_acrobat_26322075_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_acrobat_26322075_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static exact-profile checks plus hash-checked pattern application when the official Acrobat 26.3.22075.0 files are present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_acrobat_26322075_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-Illustrator31018ProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_illustrator_31018_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_illustrator_31018_profile.py') -DisplayPath 'analysis/test_illustrator_31018_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_illustrator_31018_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static exact-profile checks plus hash-checked executable and UXP fixture application when the official Illustrator 31.0.1.8 files are present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_illustrator_31018_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-LightroomClassic1601ProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_lightroom_classic_1601_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_lightroom_classic_1601_profile.py') -DisplayPath 'analysis/test_lightroom_classic_1601_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_lightroom_classic_1601_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static profile checks plus hash-checked pattern application when the official Lightroom Classic 16.0.1.1 binary is present.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_lightroom_classic_1601_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-WinTrustCameraRawTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_wintrust_camera_raw.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_wintrust_camera_raw.py') -DisplayPath 'analysis/test_wintrust_camera_raw.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_wintrust_camera_raw.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'WinTrust / Camera Raw 19.1 compatibility helper checks plus static wiring checks; no registry or live Adobe action.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_wintrust_camera_raw.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-NodeTest {
    param(
        [Parameter(Mandatory = $true)][string]$ScriptRelPath,
        [string]$DisplayName = ''
    )
    if (-not $DisplayName) { $DisplayName = Split-Path -Leaf $ScriptRelPath }
    $node = Get-Command 'node' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $node) {
        Add-CheckResult -Name $DisplayName -Status 'SKIP' -Detail 'node not available'
        return
    }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $scriptPath = Join-Path $Root $ScriptRelPath
    $res = Invoke-Native -FilePath $node.Source -ArgumentList @($scriptPath) -WorkingDirectory $Root
    $resLine = Find-OutputLine -Output $res.Output -Pattern '^RESULT:'
    if ($res.ExitCode -eq 0 -and $resLine -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name $DisplayName -Status 'PASS' -Detail 'RESULT: PASS' -Seconds $sw.Elapsed.TotalSeconds -Output $res.Output -Command ('node ' + $ScriptRelPath)
    } else {
        $detail = "exit $($res.ExitCode)"
        if ($res.Output.Count -gt 0) { $detail += '; last line: ' + $res.Output[$res.Output.Count - 1] }
        Add-CheckResult -Name $DisplayName -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $res.Output -Command ('node ' + $ScriptRelPath)
    }
}

function Invoke-UiStatusModel {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_status_model.mjs'
}

function Invoke-UiInstallLocation {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_install_location.mjs'
}

function Invoke-UiMotionCss {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_motion_css.mjs'
}

function Invoke-UiPolish {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_polish.mjs'
}

function Invoke-UiThemeTiefblau {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_theme_tiefblau.mjs'
}

function Invoke-UiTopazModels {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_topaz_models.mjs'
}

function Invoke-UiPluginsCatalog {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_plugins_catalog.mjs'
}

function Invoke-UiI18n {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_i18n.mjs'
}

function Invoke-UiSupportStatus {
    Invoke-NodeTest -ScriptRelPath 'analysis\test_ui_support_status.mjs'
}

function Invoke-AdobeBuildProbeTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_adobe_build_probe.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_adobe_build_probe.py') -DisplayPath 'analysis/test_adobe_build_probe.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_adobe_build_probe.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Read-only reporter checks for config parsing, version fallback, exact/legacy/generic/UXP classification, evidence ledger drift, exit codes and CLI JSON.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_adobe_build_probe.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-LightroomProxyProfileTest {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_lightroom_proxy_profile.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_lightroom_proxy_profile.py') -DisplayPath 'analysis/test_lightroom_proxy_profile.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b' -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_lightroom_proxy_profile.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Lightroom lcs-cops profile rewrite: workflow removal, subscription timestamp fields and legacyProfile licenseType 3 for the native isFreeAccount predicate.'
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_lightroom_proxy_profile.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-InstallerUninstall {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_installer_uninstall.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_installer_uninstall.py') -DisplayPath 'analysis/test_installer_uninstall.py'
    $result = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    $integration = Find-OutputLine -Output $r.Output -Pattern '^INTEGRATION:'
    $detail = 'uninstaller contract PASS'
    if ($integration) { $detail += '; ' + $integration }
    if ($r.ExitCode -eq 0 -and $result -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_installer_uninstall.py' -Status 'PASS' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note 'Static checks always run. With Inno Setup available, a throwaway test installer uses the production UninstallCleanup.iss include to verify default silent keep, /PURGEDATA cleanup and preservation of unrelated files in a custom install folder.'
    } else {
        $failDetail = "exit $($r.ExitCode)"
        if ($result) { $failDetail += '; ' + $result }
        Add-CheckResult -Name 'test_installer_uninstall.py' -Status 'FAIL' -Detail $failDetail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-VerifyCC6111 {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'verify_cc6111.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $missing = @(Test-Fixtures -RelativePaths @('analysis\cc6110\extracted', 'analysis\cc6111\extracted'))
    if ($missing.Count -gt 0) {
        $msg = 'ignored CC fixtures missing: ' + ($missing -join ', ') + ' (extract the official 6.11.0/6.11.1 packages to run this check; not available in a clean checkout)'
        Add-CheckResult -Name 'verify_cc6111.py' -Status 'SKIP' -Detail $msg -Note 'Fetch/extract the Adobe CC packages documented in docs/WORKSPACE_MAP.md to enable this local-only check.'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\verify_cc6111.py') -DisplayPath 'analysis/verify_cc6111.py'
    $resultLine = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    if ($r.ExitCode -eq 0 -and $resultLine -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'verify_cc6111.py' -Status 'PASS' -Detail 'RESULT: PASS' -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($resultLine) { $detail += '; ' + $resultLine } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'verify_cc6111.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command
    }
}

function Invoke-VerifyMatrix {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'verify_matrix.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    $missing = @(Test-Fixtures -RelativePaths @('analysis\cc6110\extracted', 'analysis\cc6111\extracted', 'analysis\reference\genp-4.2.2-release\v4.2.2\GenP\config.ini', 'analysis\autoit\config.ini'))
    if ($missing.Count -gt 0) {
        $msg = 'ignored fixtures missing: ' + ($missing -join ', ') + ' (extract the CC packages and the 4.2.2 reference bundle to run this report; not available in a clean checkout)'
        Add-CheckResult -Name 'verify_matrix.py' -Status 'SKIP' -Detail $msg -Note 'Report-only cross-version/pattern matrix; needs the ignored Adobe extracts.'
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\verify_matrix.py') -DisplayPath 'analysis/verify_matrix.py'
    $noMatch = @($r.Output | Where-Object { $_ -match '<-- no match' }).Count
    $missingPatterns = @($r.Output | Where-Object { $_ -match '\bMISSING\b' }).Count
    $tracebacks = @($r.Output | Where-Object { $_ -match 'Traceback \(most recent call last\)' }).Count
    $note = 'Report-only script (it has no built-in pass/fail exit code). "<-- no match" markers are expected cross-version/profile entries; a missing pattern name (MISSING) or exception is a failure.'
    if ($r.ExitCode -eq 0 -and $missingPatterns -eq 0 -and $tracebacks -eq 0) {
        $detail = "report-only: $($r.Output.Count) output lines, $noMatch 'no match' markers, 0 MISSING patterns"
        Add-CheckResult -Name 'verify_matrix.py' -Status 'PASS' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $note
    } else {
        $detail = "exit $($r.ExitCode); MISSING patterns=$missingPatterns; tracebacks=$tracebacks"
        Add-CheckResult -Name 'verify_matrix.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $note
    }
}

function Invoke-TestManifestParse {
    if (-not $script:PythonExe) {
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'SKIP' -Detail 'Python not available'
        return
    }
    if ($script:ClitestState -ne 'fresh') {
        $reason = $script:ClitestStateNote
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'SKIP' -Detail ('test EXE unavailable: ' + $reason)
        return
    }
    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'SKIP' -Detail 'ignored Adobe manifest snapshot missing: analysis/_downloads/manifest_v6.xml (snapshot test against a saved manifest; not available in a clean checkout)' -Note 'The test asserts concrete Adobe versions from the saved manifest, so it is a snapshot fixture rather than a live-manifest check.'
        return
    }
    $shim = New-RootShimmedScript -RelativeScriptPath 'analysis\test_manifest_parse.py'
    if ($shim.Error) {
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'FAIL' -Detail $shim.Error
        return
    }
    $r = Invoke-PythonFile -ScriptPath $shim.Path -DisplayPath 'analysis/test_manifest_parse.py'
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b') {
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $shim.Note
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_manifest_parse.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $shim.Note
    }
}

function Invoke-TopazCliStatus {
    $name = 'Topaz CLI status'
    if ($script:ClitestState -ne 'fresh') {
        Add-CheckResult -Name $name -Status 'SKIP' -Detail ('test EXE unavailable: ' + $script:ClitestStateNote)
        return
    }
    $topazDir = Join-Path $Root 'Topaz'
    if (-not (Test-Path -LiteralPath (Join-Path $topazDir 'catalog.ini') -PathType Leaf)) {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail 'tracked Topaz/catalog.ini is missing'
        return
    }
    $tmpDir = Join-Path $Root 'work\ci-automation\tmp\topaz-cli-status'
    if (Test-Path -LiteralPath $tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    $statusPath = Join-Path $tmpDir 'status.json'
    $hadTopazDir = Test-Path Env:GENP_TOPAZ_DIR
    $oldTopazDir = $env:GENP_TOPAZ_DIR
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @()
    $detail = ''
    $passed = $false
    try {
        $env:GENP_TOPAZ_DIR = $topazDir
        # Start-Process -PassThru -Wait can race the fast AutoIt exit and throw
        # "access denied" while opening the process handle. Drive the process
        # through the .NET API, as Invoke-Aut2Exe already does, so the exit
        # code and redirected output are collected reliably.
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:ClitestExe
        $psi.Arguments = '/ErrorStdOut -ui-topaz-status "' + $statusPath + '"'
        $psi.WorkingDirectory = $script:ClitestDir
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.EnvironmentVariables['GENP_TOPAZ_DIR'] = $topazDir
        $proc = [System.Diagnostics.Process]::Start($psi)
        try {
            $outTask = $proc.StandardOutput.ReadToEndAsync()
            $errTask = $proc.StandardError.ReadToEndAsync()
            if (-not $proc.WaitForExit(30000)) {
                try { $proc.Kill() } catch { }
                throw 'timed out after 30 seconds'
            }
            $code = $proc.ExitCode
            $stdout = $outTask.GetAwaiter().GetResult()
            $stderr = $errTask.GetAwaiter().GetResult()
        } finally {
            if ($proc) { $proc.Dispose() }
        }
        if ($stdout) { $output += @($stdout -split "`r?`n" | Where-Object { $_ -ne '' }) }
        if ($stderr) { $output += @($stderr -split "`r?`n" | Where-Object { $_ -ne '' }) }
        if ($code -ne 0) {
            $detail = "exit $code"
            if ($output.Count -gt 0) { $detail += '; ' + ($output | Select-Object -Last 1) }
        } elseif (-not (Test-Path -LiteralPath $statusPath -PathType Leaf)) {
            $detail = 'engine exited 0 but wrote no status JSON'
        } else {
            $status = Get-Content -LiteralPath $statusPath -Raw | ConvertFrom-Json
            $ids = @($status.products | ForEach-Object { $_.id })
            if ($status.schema -eq 1 -and $status.done -eq $true -and $status.ok -eq $true -and $status.catalog_found -eq $true -and ($ids -join ',') -eq 'video-ai,photo-ai') {
                $passed = $true
                $detail = 'status OK; products=' + ($ids -join ',')
            } else {
                $detail = 'unexpected status JSON: products=' + ($ids -join ',') + '; ok=' + $status.ok
            }
        }
    } catch {
        $detail = 'runner error: ' + $_.Exception.Message
    } finally {
        if ($hadTopazDir) { $env:GENP_TOPAZ_DIR = $oldTopazDir }
        else { Remove-Item Env:GENP_TOPAZ_DIR -ErrorAction SilentlyContinue }
        $sw.Stop()
    }
    if ($passed) {
        Add-CheckResult -Name $name -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-topaz-status <out>' -Note 'Full engine test EXE; sets GENP_TOPAZ_DIR to the tracked Topaz assets. This catches Topaz module globals that were initialized too late for the early UI-CLI dispatch.'
    } else {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-topaz-status <out>'
    }
}

function Invoke-TopazCliDownloadAction {
    $name = 'Topaz download action'
    if ($script:ClitestState -ne 'fresh') {
        Add-CheckResult -Name $name -Status 'SKIP' -Detail ('test EXE unavailable: ' + $script:ClitestStateNote)
        return
    }
    $tmpDir = Join-Path $Root 'work\ci-automation\tmp\topaz-download-action'
    if (Test-Path -LiteralPath $tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    $catalog = @(
        '[Info]'
        'Schema=1'
        ''
        '[Product.video-ai]'
        'Name=Topaz Video AI'
        'Aliases=Topaz Video AI|Topaz Video'
        'Exe=Topaz Video AI.exe|Topaz Video.exe'
        'Folder=Topaz Video AI|Topaz Video'
        'Models=Topaz Video AI|Topaz Video'
        ''
        '[Download.video-ai.1.0.0]'
        'Url=https://127.0.0.1:65534/unit.msi'
        'Sha256=0000000000000000000000000000000000000000000000000000000000000000'
        'Size=1'
        'File=unit.msi'
    ) -join [Environment]::NewLine
    Set-Content -LiteralPath (Join-Path $tmpDir 'catalog.ini') -Value $catalog -Encoding ASCII
    $statusPath = Join-Path $tmpDir 'action.json'
    $stdoutPath = Join-Path $tmpDir 'action.out'
    $stderrPath = Join-Path $tmpDir 'action.err'
    $hadTopazDir = Test-Path Env:GENP_TOPAZ_DIR
    $oldTopazDir = $env:GENP_TOPAZ_DIR
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @()
    $detail = ''
    $passed = $false
    try {
        $env:GENP_TOPAZ_DIR = $tmpDir
        $proc = Start-Process -FilePath $script:ClitestExe -ArgumentList @('/ErrorStdOut', '-ui-topaz-download-install', 'video-ai', '1.0.0', $statusPath) -WorkingDirectory $script:ClitestDir -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
        if (-not $proc.WaitForExit(25000)) {
            try { $proc.Kill() } catch {}
            $detail = 'timed out waiting for the engine action'
        } else {
            $code = $proc.ExitCode
            if (Test-Path -LiteralPath $stdoutPath) { $output += @(Get-Content -LiteralPath $stdoutPath) }
            if (Test-Path -LiteralPath $stderrPath) { $output += @(Get-Content -LiteralPath $stderrPath) }
            if (-not (Test-Path -LiteralPath $statusPath -PathType Leaf)) {
                $detail = "engine exited $code without an action result"
                if ($output.Count -gt 0) { $detail += '; ' + ($output | Select-Object -Last 1) }
            } else {
                $result = Get-Content -LiteralPath $statusPath -Raw | ConvertFrom-Json
                if ($result.done -eq $true -and $result.action -eq 'download-install' -and $result.ok -eq $false) {
                    $passed = $true
                    $detail = 'action returned JSON; download failed as expected'
                } else {
                    $detail = 'unexpected action result: action=' + $result.action + '; ok=' + $result.ok + '; done=' + $result.done
                }
            }
        }
    } catch {
        $detail = 'runner error: ' + $_.Exception.Message
    } finally {
        if ($hadTopazDir) { $env:GENP_TOPAZ_DIR = $oldTopazDir }
        else { Remove-Item Env:GENP_TOPAZ_DIR -ErrorAction SilentlyContinue }
        $sw.Stop()
    }
    if ($passed) {
        Add-CheckResult -Name $name -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-topaz-download-install video-ai 1.0.0 <out>' -Note 'Uses a local fixture catalog with an unreachable loopback URL so the download fails after the download row has been resolved; a JSON result proves the CLI action path works.'
    } else {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-topaz-download-install video-ai 1.0.0 <out>'
    }
}

function Invoke-PluginsCliStatus {
    $name = 'Plugins CLI status'
    if ($script:ClitestState -ne 'fresh') {
        Add-CheckResult -Name $name -Status 'SKIP' -Detail ('test EXE unavailable: ' + $script:ClitestStateNote)
        return
    }
    $pluginCatalog = Join-Path $Root 'Plugins\catalog.ini'
    if (-not (Test-Path -LiteralPath $pluginCatalog -PathType Leaf)) {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail 'tracked Plugins/catalog.ini is missing'
        return
    }
    $tmpDir = Join-Path $Root 'work\ci-automation\tmp\plugins-cli-status'
    if (Test-Path -LiteralPath $tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null
    Copy-Item -LiteralPath $pluginCatalog -Destination (Join-Path $tmpDir 'catalog.ini') -Force
    $statusPath = Join-Path $tmpDir 'status.json'
    $hadPluginsDir = Test-Path Env:GENP_PLUGINS_DIR
    $oldPluginsDir = $env:GENP_PLUGINS_DIR
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $output = @()
    $detail = ''
    $passed = $false
    try {
        $env:GENP_PLUGINS_DIR = $tmpDir
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $script:ClitestExe
        $psi.Arguments = '/ErrorStdOut -ui-plugins-list "' + $statusPath + '"'
        $psi.WorkingDirectory = $script:ClitestDir
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $psi.EnvironmentVariables['GENP_PLUGINS_DIR'] = $tmpDir
        $proc = [System.Diagnostics.Process]::Start($psi)
        try {
            $outTask = $proc.StandardOutput.ReadToEndAsync()
            $errTask = $proc.StandardError.ReadToEndAsync()
            if (-not $proc.WaitForExit(30000)) {
                try { $proc.Kill() } catch { }
                throw 'timed out after 30 seconds'
            }
            $code = $proc.ExitCode
            $stdout = $outTask.GetAwaiter().GetResult()
            $stderr = $errTask.GetAwaiter().GetResult()
        } finally {
            if ($proc) { $proc.Dispose() }
        }
        if ($stdout) { $output += @($stdout -split "`r?`n" | Where-Object { $_ -ne '' }) }
        if ($stderr) { $output += @($stderr -split "`r?`n" | Where-Object { $_ -ne '' }) }
        if ($code -ne 0) {
            $detail = "exit $code"
            if ($output.Count -gt 0) { $detail += '; ' + ($output | Select-Object -Last 1) }
        } elseif (-not (Test-Path -LiteralPath $statusPath -PathType Leaf)) {
            $detail = 'engine exited 0 but wrote no status JSON'
        } else {
            $status = Get-Content -LiteralPath $statusPath -Raw | ConvertFrom-Json
            $hostIds = @($status.hosts | ForEach-Object { $_.id })
            $suiteIds = @($status.suites | ForEach-Object { $_.id })
            if ($status.schema -eq 1 -and $status.done -eq $true -and $status.ok -eq $true -and $status.catalog_found -eq $true -and $hostIds.Count -eq 4 -and $suiteIds.Count -eq 5 -and ($suiteIds -contains 'maxon-app-2027') -and ($suiteIds -contains 'sapphire-2027') -and ($suiteIds -contains 'continuum-2027')) {
                $passed = $true
                $detail = 'status OK; hosts=' + ($hostIds -join ',') + '; suites=' + ($suiteIds -join ',')
            } else {
                $detail = 'unexpected status JSON: hosts=' + ($hostIds -join ',') + '; suites=' + ($suiteIds -join ',') + '; ok=' + $status.ok
            }
        }
    } catch {
        $detail = 'runner error: ' + $_.Exception.Message
    } finally {
        if ($hadPluginsDir) { $env:GENP_PLUGINS_DIR = $oldPluginsDir }
        else { Remove-Item Env:GENP_PLUGINS_DIR -ErrorAction SilentlyContinue }
        $sw.Stop()
    }
    if ($passed) {
        Add-CheckResult -Name $name -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-plugins-list <out>' -Note 'Full engine test EXE with a temporary copy of the tracked Plugins catalogue. Catches Plugins module globals missing before the early UI-CLI dispatch and proves the catalogue parses in AutoIt.'
    } else {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command 'GenP-clitest.exe -ui-plugins-list <out>'
    }
}

function Invoke-MigrationCheck {
    param([Parameter(Mandatory = $true)][string]$ScriptRelPath)

    $scriptName = [System.IO.Path]::GetFileName($ScriptRelPath)
    if (-not $script:PythonExe) {
        Add-CheckResult -Name $scriptName -Status 'SKIP' -Detail 'Python not available'
        return
    }
    if ($script:ClitestState -ne 'fresh') {
        Add-CheckResult -Name $scriptName -Status 'SKIP' -Detail ('test EXE unavailable: ' + $script:ClitestStateNote)
        return
    }
    $shim = New-RootShimmedScript -RelativeScriptPath $ScriptRelPath
    if ($shim.Error) {
        Add-CheckResult -Name $scriptName -Status 'FAIL' -Detail $shim.Error
        return
    }
    $r = Invoke-PythonFile -ScriptPath $shim.Path -DisplayPath ($ScriptRelPath -replace '\\', '/')
    $failures = Find-OutputLine -Output $r.Output -Pattern '^FAILURES:'
    if ($r.ExitCode -eq 0 -and $failures -match 'FAILURES:\s*0\b') {
        Add-CheckResult -Name $scriptName -Status 'PASS' -Detail 'FAILURES: 0' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $shim.Note
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($failures) { $detail += '; ' + $failures } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name $scriptName -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $shim.Note
    }
}

function Invoke-UiClickthrough {
    if ($script:ClitestState -ne 'fresh') {
        Add-CheckResult -Name 'test_ui_clickthrough.py' -Status 'SKIP' -Detail ('test EXE unavailable: ' + $script:ClitestStateNote)
        return
    }
    $r = Invoke-PythonFile -ScriptPath (Join-Path $Root 'analysis\test_ui_clickthrough.py') -DisplayPath 'analysis/test_ui_clickthrough.py'
    $resultLine = Find-OutputLine -Output $r.Output -Pattern '^RESULT:'
    $note = 'Interactive test: launches the no-admin test build, performs real mouse clicks and kills it afterwards. Needs an interactive desktop where the window can take the foreground.'
    if ($r.ExitCode -eq 0 -and $resultLine -match 'RESULT:\s*PASS') {
        Add-CheckResult -Name 'test_ui_clickthrough.py' -Status 'PASS' -Detail 'RESULT: PASS' -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $note
    } else {
        $detail = "exit $($r.ExitCode)"
        if ($resultLine) { $detail += '; ' + $resultLine } elseif ($r.Output.Count -gt 0) { $detail += '; last line: ' + $r.Output[$r.Output.Count - 1] }
        Add-CheckResult -Name 'test_ui_clickthrough.py' -Status 'FAIL' -Detail $detail -Seconds $r.Seconds -Output $r.Output -Command $r.Command -Note $note
    }
}

function Invoke-BuildSourceExe {
    $name = 'Build: source EXE'
    if (-not $script:Aut2Exe) {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail 'Aut2Exe not found (needed to build the source EXE)' -Note 'Install AutoIt 3.3.16.1 or set -AutoItDir / $env:AUTOIT_DIR.'
        return
    }
    $meta = Get-SourceMetadata -SourceFilePath $SourcePath
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $compile = Invoke-Aut2Exe -Aut2ExePath $script:Aut2Exe -InputFile $SourcePath -OutFile $SourceOutExe -WorkingDirectory $SourceDir -IconFile (Join-Path $SourceDir 'Skull.ico') -MetadataArgs $meta.Args -MitmdumpHoldPath (Join-Path $SourceDir 'resources\mitmproxy\mitmdump.exe')
    $sw.Stop()
    $output = @($compile.Output)
    $note = 'Validation artifact only: compiles the current source with the release flags/metadata and self-hash trailer into work/GenP-v4.2.2-UI/GenP-Auto.exe. It is not uploaded, published or compared byte-for-byte with the release EXE.'

    if ($compile.TimedOut) {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail 'Aut2Exe timed out after 300s' -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command $compile.Command -Note $note
        return
    }
    if ($compile.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $SourceOutExe -PathType Leaf)) {
        $detail = "Aut2Exe failed (exit $($compile.ExitCode)); output exists=$(Test-Path -LiteralPath $SourceOutExe -PathType Leaf)"
        Add-CheckResult -Name $name -Status 'FAIL' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command $compile.Command -Note $note
        return
    }

    $trailer = Add-SelfHashTrailer -ExePath $SourceOutExe
    $output += ('self-hash trailer appended=' + $trailer.Appended)
    $facts = Get-ExeFacts -ExePath $SourceOutExe -ExpectedVersion $meta.Version
    $trailerOk = Test-SelfHashTrailer -ExePath $SourceOutExe

    $problems = @()
    if ($facts.Size -lt 50000000) { $problems += "size $($facts.Size) is below 50 MB (resources missing?)" }
    if ($facts.PeMachine -ne 0x8664) { $problems += ('PE machine is 0x' + $facts.PeMachine.ToString('X4') + ', expected 0x8664') }
    if (-not $facts.HasAdmin) { $problems += 'requireAdministrator manifest not found' }
    if ($facts.HasAsInvoker) { $problems += 'asInvoker manifest unexpectedly present' }
    if (-not $trailerOk) { $problems += 'GENP_SELFHASH_01 trailer is missing or invalid' }
    if (-not $facts.VersionMatches) { $problems += "version metadata mismatch (source $($meta.Version), FileVersion '$($facts.FileVersion)', ProductVersion '$($facts.ProductVersion)')" }

    $output += ('size=' + $facts.Size)
    $output += ('pe_machine=0x' + $facts.PeMachine.ToString('X4'))
    $output += ('requireAdministrator=' + $facts.HasAdmin)
    $output += ('asInvoker=' + $facts.HasAsInvoker)
    $output += ('selfhash_ok=' + $trailerOk)
    $output += ('file_version=' + $facts.FileVersion + ' product_version=' + $facts.ProductVersion)
    $output += ('sha256=' + $facts.Sha256)

    if ($problems.Count -eq 0) {
        $detail = ('compiled in {0:N1}s, {1:N0} bytes; PE x64; requireAdministrator; self-hash OK; version {2}' -f $sw.Elapsed.TotalSeconds, $facts.Size, $meta.Version)
        Add-CheckResult -Name $name -Status 'PASS' -Detail $detail -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command $compile.Command -Note $note
    } else {
        Add-CheckResult -Name $name -Status 'FAIL' -Detail ('validation failed: ' + ($problems -join '; ')) -Seconds $sw.Elapsed.TotalSeconds -Output $output -Command $compile.Command -Note $note
    }
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
Get-ChildItem -LiteralPath $LogDir -Filter '*.log' -File -ErrorAction SilentlyContinue | Remove-Item -Force
if (Test-Path -LiteralPath $TmpDir) {
    # Only clean our own scratch directory (work/ci-automation/tmp).
    Remove-Item -LiteralPath $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null

Write-Host ''
Write-Host '================ GenP-Auto fast checks ================' -ForegroundColor Cyan
Write-Host ('Repository root : ' + $Root)
Write-Host ('Checkout        : ' + $(if ((Test-Path -LiteralPath (Join-Path $Root '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) {
    try { $h = & git -C $Root rev-parse --short HEAD 2>$null; if ($LASTEXITCODE -eq 0) { [string]$h } else { 'unknown' } } catch { 'unknown' }
} else { 'no git metadata' }))
Write-Host ('Started         : ' + $script:RunStart.ToString('yyyy-MM-dd HH:mm:ss zzz'))
Write-Host ('Mode            : ' + $(if ($Strict) { 'Strict (SKIP counts as failure)' } else { 'Normal (SKIP allowed)' }))
Write-Host ''

if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) {
    Write-Host ('[FAIL] Repository layout: source file not found: ' + $SourcePath) -ForegroundColor Red
    Write-Host 'Run this script from a GenP-Auto checkout (analysis\run_fast_checks.ps1).' -ForegroundColor Red
    exit 1
}

# Resolve Python and AutoIt tools.
$py = Resolve-Python
if ($py) {
    $script:PythonExe = $py.Exe
    $script:PythonVersion = $py.Version
}
$script:AutoItExe = Resolve-Au3Check
$script:Aut2Exe = Resolve-Aut2Exe
$script:IncludeDir = Resolve-IncludeDir

Write-Host ''
Write-Host ('Python       : ' + $(if ($script:PythonExe) { "$($script:PythonVersion) ($($script:PythonExe))" } else { 'NOT FOUND' }))
Write-Host ('Au3Check     : ' + $(if ($script:AutoItExe) { $script:AutoItExe } else { 'NOT FOUND' }))
Write-Host ('Aut2Exe      : ' + $(if ($script:Aut2Exe) { $script:Aut2Exe } else { 'NOT FOUND (only needed to build)' }))
Write-Host ('AutoIt Include: ' + $(if ($script:IncludeDir) { $script:IncludeDir } else { 'not found (Au3Check default search)' }))
Write-Host ''

# Python is reported as its own row; Python checks SKIP if it is unavailable.
if ($script:PythonExe) {
    Add-CheckResult -Name 'Python' -Status 'PASS' -Detail ("$($script:PythonVersion) at $($script:PythonExe)") -Seconds 0
} else {
    Add-CheckResult -Name 'Python' -Status 'FAIL' -Detail 'Python 3.8+ not found (searched -PythonPath, $env:GENP_PYTHON, python, python3, py -3)' -Note 'Install Python or pass -PythonPath / set GENP_PYTHON.'
}

# Redirect child-process temp/AppData into the workspace. AutoIt's compiled test
# builds and the fixture tests then never need to write outside the checkout;
# this matches the repo's other test harnesses and keeps sandboxed agent
# sessions (which restrict writes outside the workspace) working. The runner's
# own tool discovery already happened above and still uses the real locations.
$ChildEnvRoot = Join-Path $TmpDir 'env'
$childTemp = Join-Path $ChildEnvRoot 'Temp'
$childLocal = Join-Path $ChildEnvRoot 'AppData\Local'
$childRoaming = Join-Path $ChildEnvRoot 'AppData\Roaming'
New-Item -ItemType Directory -Force -Path $childTemp, $childLocal, $childRoaming | Out-Null
$env:TEMP = $childTemp
$env:TMP = $childTemp
$env:LOCALAPPDATA = $childLocal
$env:APPDATA = $childRoaming
Write-Host ('Child temp   : ' + $ChildEnvRoot + ' (TEMP/TMP/LOCALAPPDATA/APPDATA for spawned checks)')
Write-Host ''

# 1) Syntax + static checks that only need tracked files.
Invoke-Au3Check
Invoke-VerifySourceConfig
Invoke-CheckDocLinks
Invoke-PatchStatusTest
Invoke-HostsRequiredDomainsTest
Invoke-Ae27GenuinePopupPatchTest
Invoke-Photoshop281ProfileTest
Invoke-Photoshop272ProfileTest
Invoke-Acrobat26322075ProfileTest
Invoke-Illustrator31018ProfileTest
Invoke-LightroomClassic1601ProfileTest
Invoke-WinTrustCameraRawTest
Invoke-TopazPatchTest
Invoke-PackageCompletionTest
Invoke-DownloadStallTest
Invoke-AcrobatDirectDownloadTest
Invoke-AdobeProcessSafetyTest
Invoke-InstallPrepErrorTest
Invoke-PluginsPatchTest
Invoke-UiStatusModel
Invoke-UiInstallLocation
Invoke-UiMotionCss
Invoke-UiThemeTiefblau
Invoke-UiPolish
Invoke-UiTopazModels
Invoke-UiPluginsCatalog
Invoke-UiI18n
Invoke-UiSupportStatus
Invoke-AdobeBuildProbeTest
Invoke-LightroomProxyProfileTest
Invoke-InstallerUninstall

# 2) Fixture-dependent report checks (local-only unless the ignored extracts exist).
Invoke-VerifyCC6111
Invoke-VerifyMatrix

# 3) Build the hidden-CLI test EXE when requested, then the compiled helper tests.
Build-ClitestExe
Invoke-TestManifestParse
Invoke-TopazCliStatus
Invoke-TopazCliDownloadAction
Invoke-PluginsCliStatus
Invoke-MigrationCheck -ScriptRelPath 'analysis\test_migration_fixture.py'
Invoke-MigrationCheck -ScriptRelPath 'analysis\test_migration_extra.py'

# 4) Opt-in interactive UI test (never in default CI).
if ($IncludeUiTest) {
    Invoke-UiClickthrough
} else {
    Write-Host ''
    Write-Host '[INFO] test_ui_clickthrough.py not run (interactive desktop test; pass -IncludeUiTest to include it).' -ForegroundColor DarkGray
}

# 5) Optional source EXE build smoke test.
if ($BuildSourceExe) {
    Invoke-BuildSourceExe
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------

$passed = @($script:Results | Where-Object { $_.Status -eq 'PASS' })
$failed = @($script:Results | Where-Object { $_.Status -eq 'FAIL' })
$skipped = @($script:Results | Where-Object { $_.Status -eq 'SKIP' })
$overallFail = ($failed.Count -gt 0) -or ($Strict -and $skipped.Count -gt 0)
$elapsed = (Get-Date) - $script:RunStart

$summaryLines = @()
$summaryLines += ''
$summaryLines += '==================== SUMMARY ===================='
foreach ($r in $script:Results) {
    $line = ('[{0}] {1} ({2:N1}s) - {3}' -f $r.Status, $r.Name, $r.Seconds, $r.Detail)
    $summaryLines += $line
}
$summaryLines += ''
if ($Strict -and $skipped.Count -gt 0) {
    $summaryLines += ('Strict mode: ' + $skipped.Count + ' skipped check(s) count as failure.')
    foreach ($s in $skipped) { $summaryLines += ('  SKIPPED: ' + $s.Name + ' - ' + $s.Detail) }
}
$summaryLines += ('RESULT: ' + $(if ($overallFail) { 'FAIL' } else { 'PASS' }) + " ($($passed.Count) passed, $($failed.Count) failed, $($skipped.Count) skipped, $([math]::Round($elapsed.TotalSeconds, 1))s)")
$summaryLines += ('Logs: ' + $LogDir)

foreach ($line in $summaryLines) { Write-Host $line }
$summaryText = ($summaryLines -join [Environment]::NewLine) + [Environment]::NewLine
[System.IO.File]::WriteAllText((Join-Path $LogDir 'summary.txt'), $summaryText, (New-Object System.Text.UTF8Encoding($false)))

if (-not $IncludeUiTest) {
    Write-Host 'Note: test_ui_clickthrough.py is opt-in (-IncludeUiTest) and is not part of the default/CI check set.' -ForegroundColor DarkGray
}
if ($skipped.Count -gt 0 -and -not $Strict) {
    Write-Host 'Note: skipped checks need git-ignored fixtures / the compiled test EXE; run with -Strict (and -BuildTestExe) on a fully provisioned machine for a release gate.' -ForegroundColor DarkGray
}

if ($overallFail) { exit 1 }
exit 0
