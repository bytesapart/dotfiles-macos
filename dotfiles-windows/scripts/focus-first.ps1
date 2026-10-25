# focus-first.ps1 - focus a workspace, then its first (leftmost/topmost) window.
# Mirrors skhdrc: space --focus N, then focus smallest frame.x, then frame.y.
param([Parameter(Mandatory)][int]$Workspace)
$ErrorActionPreference = 'SilentlyContinue'
try {
    komorebic focus-workspace $Workspace 2>$null | Out-Null
    Start-Sleep -Milliseconds 120
    $raw = komorebic state 2>$null
    if (-not $raw) { exit 0 }
    $state = $raw | ConvertFrom-Json
    # Collect HWNDs from the focused workspace (defensive across komorebi versions).
    $hwnds = @()
    foreach ($mon in @($state.monitors.elements)) {
        $ws = @($mon.workspaces.elements)[$Workspace]
        if (-not $ws) { continue }
        foreach ($c in @($ws.containers.elements)) {
            foreach ($w in @($c.windows.elements)) { if ($w.hwnd) { $hwnds += [int64]$w.hwnd } }
        }
        foreach ($w in @($ws.floating_windows)) { if ($w.hwnd) { $hwnds += [int64]$w.hwnd } }
    }
    if ($hwnds.Count -eq 0) { exit 0 }
    if (-not ('Win32Focus' -as [type])) {
        Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Win32Focus {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
}
'@
    }
    $best = $null; $bestKey = $null
    foreach ($h in $hwnds) {
        $ptr = [IntPtr]$h
        if (-not [Win32Focus]::IsWindowVisible($ptr) -or [Win32Focus]::IsIconic($ptr)) { continue }
        $r = [Win32Focus+RECT]::new()
        if (-not [Win32Focus]::GetWindowRect($ptr, [ref]$r)) { continue }
        if (($r.Right - $r.Left) -le 0 -or ($r.Bottom - $r.Top) -le 0) { continue }
        $key = ($r.Left * 100000) + $r.Top
        if ($null -eq $bestKey -or $key -lt $bestKey) { $bestKey = $key; $best = $ptr }
    }
    if ($best) { [Win32Focus]::SetForegroundWindow($best) | Out-Null }
} catch { exit 0 } # graceful no-op: never break the hotkey chain
