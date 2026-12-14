param(
    [string]$Exe = 'F:\Projekte\Apps\AfterEffectsTry\work\GenP-preview\GenP-preview.exe',
    [string]$WorkDir = 'F:\Projekte\Apps\AfterEffectsTry\work\GenP-preview',
    [string]$OutDir = 'F:\Projekte\Apps\AfterEffectsTry\work\screenshots'
)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Collections.Generic;
public class SplashWin {
    public struct RECT { public int Left, Top, Right, Bottom; }
    public delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT rect);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    public static List<string> ListForPid(uint pid) {
        var res = new List<string>();
        EnumWindows((h, l) => {
            uint p; GetWindowThreadProcessId(h, out p);
            if (p == pid && IsWindowVisible(h)) {
                RECT r; GetWindowRect(h, out r);
                var t = new StringBuilder(256); GetWindowText(h, t, 256);
                res.Add(h.ToInt64() + "|" + (r.Right-r.Left) + "|" + (r.Bottom-r.Top) + "|" + t.ToString());
            }
            return true;
        }, IntPtr.Zero);
        return res;
    }
    public static bool Shot(IntPtr h, string file) {
        RECT r; GetWindowRect(h, out r);
        int w = r.Right - r.Left, hh = r.Bottom - r.Top;
        using (var bmp = new System.Drawing.Bitmap(w, hh)) {
            using (var g = System.Drawing.Graphics.FromImage(bmp)) {
                g.CopyFromScreen(r.Left, r.Top, 0, 0, new System.Drawing.Size(w, hh));
            }
            bmp.Save(file, System.Drawing.Imaging.ImageFormat.Png);
        }
        return true;
    }
}
"@ -ReferencedAssemblies System.Drawing
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Exe
$psi.WorkingDirectory = $WorkDir
$psi.UseShellExecute = $false
$p = [System.Diagnostics.Process]::Start($psi)
Start-Sleep -Milliseconds 450
$list = [SplashWin]::ListForPid([uint32]$p.Id)
Write-Host "pid=$($p.Id) windows at 450ms:"
$list | ForEach-Object { Write-Host "  $_" }
$splash = $list | Where-Object { $_ -match '\|(560|562)\|(320|322)\|' } | Select-Object -First 1
if ($splash) {
    $h = [IntPtr][Int64]($splash.Split('|')[0])
    [SplashWin]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 100
    $file = Join-Path $OutDir 'splash.png'
    [SplashWin]::Shot($h, $file) | Out-Null
    Write-Host "splash saved $file"
} else {
    Write-Host 'splash window not found in time'
}
Start-Sleep -Seconds 3
$list2 = [SplashWin]::ListForPid([uint32]$p.Id)
Write-Host "windows after 3.5s:"
$list2 | ForEach-Object { Write-Host "  $_" }
$main = $list2 | Where-Object { $_ -match '\|666\|749\|' } | Select-Object -First 1
if ($main) {
    $h = [IntPtr][Int64]($main.Split('|')[0])
    [SplashWin]::SetForegroundWindow($h) | Out-Null
    Start-Sleep -Milliseconds 300
    $file = Join-Path $OutDir 'main_final.png'
    [SplashWin]::Shot($h, $file) | Out-Null
    Write-Host "main saved $file"
}
Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
Write-Host 'done'
