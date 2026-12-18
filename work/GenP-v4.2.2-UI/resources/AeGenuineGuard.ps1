$ErrorActionPreference = 'SilentlyContinue'

$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\GenP-Auto-AeGenuineGuard', [ref]$createdNew)
if (-not $createdNew) { exit 0 }

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class GenP_AE_Genuine_Guard
{
    private delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    private static extern bool EnumWindows(EnumWindowsProc callback, IntPtr lParam);
    [DllImport("user32.dll")]
    private static extern bool EnumChildWindows(IntPtr parent, EnumWindowsProc callback, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetClassName(IntPtr hWnd, StringBuilder buffer, int length);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetWindowText(IntPtr hWnd, StringBuilder buffer, int length);
    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint processId);
    [DllImport("user32.dll")]
    private static extern IntPtr GetWindow(IntPtr hWnd, uint command);
    [DllImport("user32.dll")]
    private static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")]
    private static extern bool ShowWindow(IntPtr hWnd, int command);
    [DllImport("user32.dll")]
    private static extern bool EnableWindow(IntPtr hWnd, bool enable);

    private static string ClassOf(IntPtr hWnd)
    {
        var buffer = new StringBuilder(128);
        GetClassName(hWnd, buffer, buffer.Capacity);
        return buffer.ToString();
    }

    private static string TitleOf(IntPtr hWnd)
    {
        var buffer = new StringBuilder(256);
        GetWindowText(hWnd, buffer, buffer.Capacity);
        return buffer.ToString();
    }

    public static int HideForProcess(uint targetProcessId)
    {
        int hidden = 0;
        EnumWindows((hWnd, lParam) =>
        {
            uint processId;
            GetWindowThreadProcessId(hWnd, out processId);
            if (processId != targetProcessId || !IsWindowVisible(hWnd)) return true;
            if (ClassOf(hWnd) != "DesktopApp") return true;

            bool hasGenuineAlert = false;
            EnumChildWindows(hWnd, (child, inner) =>
            {
                if (TitleOf(child).IndexOf("Adobe Genuine Service Alert", StringComparison.OrdinalIgnoreCase) >= 0)
                {
                    hasGenuineAlert = true;
                    return false;
                }
                return true;
            }, IntPtr.Zero);
            if (!hasGenuineAlert) return true;

            IntPtr owner = GetWindow(hWnd, 4);
            ShowWindow(hWnd, 0);
            if (owner != IntPtr.Zero) EnableWindow(owner, true);
            hidden++;
            return true;
        }, IntPtr.Zero);
        return hidden;
    }
}
'@

try {
    while ($true) {
        $aeProcesses = @(Get-Process -Name AfterFX -ErrorAction SilentlyContinue)
        foreach ($aeProcess in $aeProcesses) {
            [void][GenP_AE_Genuine_Guard]::HideForProcess([uint32]$aeProcess.Id)
        }
        Start-Sleep -Milliseconds 600
    }
} finally {
    if ($createdNew) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
