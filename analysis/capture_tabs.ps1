param(
    [Parameter(Mandatory=$true)][long]$Hwnd,
    [string]$OutDir = 'F:\Projekte\Apps\AfterEffectsTry\work\screenshots',
    [string[]]$Tabs = @('Options','WinTrust','Hosts','Proxy','Firewall','AGS','Downloads','Log')
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class UiWin32b {
    public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
}
"@
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$h = [IntPtr]$Hwnd
$root = [System.Windows.Automation.AutomationElement]::FromHandle($h)
$cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty, [System.Windows.Automation.ControlType]::TabItem)
$found = $root.FindAll([System.Windows.Automation.TreeScope]::Descendants, $cond)
Write-Host "tab elements=$($found.Count)"
foreach ($t in $found) { Write-Host (" - " + $t.Current.Name) }

function Get-Shot {
    param([string]$File)
    [UiWin32b]::ShowWindow($h, 9) | Out-Null
    [UiWin32b]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 500
    $rect = New-Object UiWin32b+RECT
    [UiWin32b]::GetWindowRect($h, [ref]$rect) | Out-Null
    $w = $rect.Right - $rect.Left; $hh = $rect.Bottom - $rect.Top
    $bmp = New-Object System.Drawing.Bitmap($w, $hh)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, (New-Object System.Drawing.Size($w, $hh)))
    $bmp.Save($File, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bmp.Dispose()
    Write-Host "saved $File"
}

foreach ($name in $Tabs) {
    $el = $null
    foreach ($t in $found) { if ($t.Current.Name -eq $name) { $el = $t; break } }
    if (-not $el) { Write-Host "tab not found: $name"; continue }
    try {
        $p = $el.GetCurrentPattern([System.Windows.Automation.SelectionItemPattern]::Pattern)
        $p.Select()
        Start-Sleep -Milliseconds 600
        Get-Shot (Join-Path $OutDir ($name.ToLower() + '.png'))
    } catch {
        Write-Host ("select failed for ${name}: " + $_.Exception.Message)
    }
}
