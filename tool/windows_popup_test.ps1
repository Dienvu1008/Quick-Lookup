# Drives the release build's hotkey popup against a real target app and
# reports capture, focus and timing (acceptance A-11, target P-04).
#
#   tool/windows_popup_test.ps1 -Exe build\windows\x64\runner\Release\quicklookup.exe -Target notepad -Trials 20
#
# Safety: keys are sent only while the target window (or the popup) is in the
# foreground; the run stops at the first trial where something else is in
# front, so no input reaches another app. Close your own work first.
param(
  [Parameter(Mandatory = $true)][string]$Exe,
  [ValidateSet('notepad', 'edge')][string]$Target = 'notepad',
  [int]$Trials = 20,
  [string]$Report = "$env:TEMP\ql_popup_test.txt",
  # Compare the clipboard's formats and text before and after the run (the
  # simulated copy must put back what was there, risk R-24).
  [switch]$CheckClipboard
)
$ErrorActionPreference = 'Continue'
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text;
public class QW {
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  public static IntPtr Find(int pid, string title) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { int p; GetWindowThreadProcessId(h, out p); if (p == pid && Title(h) == title) { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  public static IntPtr FindTitle(string part) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { if (IsWindowVisible(h) && Title(h).Contains(part)) { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  public static string Title(IntPtr h) { var sb = new StringBuilder(256); GetWindowText(h, sb, 256); return sb.ToString(); }
  public static int Pid(IntPtr h) { int p; GetWindowThreadProcessId(h, out p); return p; }
}
'@
$CTRL = 0x11; $ALT = 0x12; $SHIFT = 0x10; $HOME_ = 0x24; $END = 0x23; $DOWN = 0x28; $ESC = 0x1B; $D = 0x44
$script:targetWindow = [IntPtr]::Zero; $script:popup = [IntPtr]::Zero
function Allowed { $fg = [QW]::GetForegroundWindow(); return ($fg -eq $script:targetWindow -or $fg -eq $script:popup) }
function Key([byte]$vk, [bool]$up = $false) {
  if (-not $up -and -not (Allowed)) { throw "foreground is '$([QW]::Title([QW]::GetForegroundWindow()))'; stopping" }
  $sc = [byte][QW]::MapVirtualKey($vk, 0)
  $ext = if (@(0x23, 0x24, 0x25, 0x26, 0x27, 0x28) -contains $vk) { 1 } else { 0 }
  [QW]::keybd_event($vk, $sc, ($ext -bor $(if ($up) { 2 } else { 0 })), [UIntPtr]::Zero)
}
function Tap([byte]$vk) { Key $vk; Key $vk $true; Start-Sleep -Milliseconds 25 }
function Combo([byte[]]$mods, [byte]$vk) {
  try { foreach ($m in $mods) { Key $m }; Start-Sleep -Milliseconds 20; Tap $vk }
  finally { foreach ($m in $mods) { Key $m $true } }
  Start-Sleep -Milliseconds 25
}
$log = Join-Path $env:TEMP 'ql_desktop.log'
$words = @('house', 'run', 'give up', 'Haus', 'Zeit', 'nhà', '学习', 'comprehensive', 'bank', 'anrufen')
$out = New-Object Collections.Generic.List[string]
function Say($s) { $out.Add($s); $s }

# 1. App, resident in the tray (started in the background).
$name = [IO.Path]::GetFileNameWithoutExtension($Exe)
$app = Get-Process $name -ErrorAction SilentlyContinue
if (-not $app) {
  Set-Content $log '' -Encoding UTF8
  $env:QL_DESKTOP_LOG = '1'
  $app = Start-Process $Exe -ArgumentList '--background' -PassThru
  Start-Sleep 15
}
$app = Get-Process $name | Select-Object -First 1
$script:popup = [QW]::Find($app.Id, 'Quick Lookup')
Say "app pid=$($app.Id) window=$($script:popup) workingSet=$([int]($app.WorkingSet64/1MB)) MB"

# 2. Target.
$stamp = Get-Date -Format HHmmss
if ($Target -eq 'notepad') {
  $file = Join-Path $env:TEMP "ql_popup_words_$stamp.txt"
  [IO.File]::WriteAllText($file, (($words -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding $true))
  Start-Process notepad.exe $file | Out-Null
} else {
  $file = Join-Path $env:TEMP "ql_popup_words_$stamp.html"
  $html = '<html><meta charset="utf-8"><body style="font-size:28px">' + (($words | ForEach-Object { "<div>$_</div>" }) -join '') + '</body></html>'
  [IO.File]::WriteAllText($file, $html, (New-Object Text.UTF8Encoding $false))
  Start-Process 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe' @('--new-window', '--no-first-run', $file) | Out-Null
}
# The test window may open behind; bring it forward. Owning the last input
# event (an unassigned key, 0xE8) lets SetForegroundWindow through.
for ($w = 0; $w -lt 40; $w++) {
  Start-Sleep -Milliseconds 250
  $h = [QW]::FindTitle("ql_popup_words_$stamp")
  if ($h -ne [IntPtr]::Zero) {
    [QW]::keybd_event(0xE8, 0, 0, [UIntPtr]::Zero); [QW]::keybd_event(0xE8, 0, 2, [UIntPtr]::Zero)
    [void][QW]::SetForegroundWindow($h); Start-Sleep -Milliseconds 200
    if ([QW]::GetForegroundWindow() -eq $h) { break }
  }
}
$script:targetWindow = [QW]::GetForegroundWindow()
$title = [QW]::Title($script:targetWindow)
Say "target '$title'"
if ($title -notmatch 'ql_popup_words') { Say 'target window not in front; stopping'; $out | Set-Content $Report; exit 1 }
$r = New-Object QW+RECT; [void][QW]::GetWindowRect($script:targetWindow, [ref]$r)
[void][QW]::SetCursorPos([int](($r.L + $r.R) / 2), [int](($r.T + $r.B) / 2))

function ClipState {
  Add-Type -AssemblyName System.Windows.Forms
  $o = [Windows.Forms.Clipboard]::GetDataObject()
  if (-not $o) { return 'empty' }
  $formats = ($o.GetFormats($false) | Sort-Object) -join ','
  $text = if ($o.GetDataPresent('UnicodeText')) { [string]$o.GetData('UnicodeText') } else { '' }
  $hash = [BitConverter]::ToString((New-Object Security.Cryptography.SHA256Managed).ComputeHash([Text.Encoding]::UTF8.GetBytes($text))).Substring(0, 11)
  "formats=[$formats] textLength=$($text.Length) textHash=$hash"
}
if ($CheckClipboard) { $clipBefore = ClipState; Say "clipboard before: $clipBefore" }

# 3. Trials.
$rows = @()
try {
  for ($i = 0; $i -lt $Trials; $i++) {
    [void][QW]::SetForegroundWindow($script:targetWindow); Start-Sleep -Milliseconds 150
    $idx = $i % $words.Count
    if ($Target -eq 'notepad') {
      Combo @($CTRL) $HOME_
      for ($k = 0; $k -lt $idx; $k++) { Tap $DOWN }
      Tap $HOME_; Combo @($SHIFT) $END
    } else {
      if (-not (Allowed)) { throw 'target lost' }
      [void][QW]::SetCursorPos($r.L + 220, $r.T + 128 + ($idx * 40))
      for ($c = 0; $c -lt 3; $c++) { [QW]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [QW]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 40 }
    }
    Start-Sleep -Milliseconds 200
    $before = @(Get-Content $log).Count
    Combo @($CTRL, $ALT) $D
    $placed = $null; $content = $null; $source = ''; $chars = 0
    for ($w = 0; $w -lt 100; $w++) {
      Start-Sleep -Milliseconds 30
      $new = (Get-Content $log | Select-Object -Skip $before) -join "`n"
      if ($new -match 'placed ([\d.]+) ms; source (\w+), (\d+) chars') { $placed = [double]$Matches[1]; $source = $Matches[2]; $chars = [int]$Matches[3] }
      if ($new -match 'content ([\d.]+) ms after hotkey') { $content = [double]$Matches[1]; break }
    }
    $focused = ([QW]::GetForegroundWindow() -eq $script:popup)
    Start-Sleep -Milliseconds 150
    Tap $ESC; Start-Sleep -Milliseconds 300
    $back = ([QW]::GetForegroundWindow() -eq $script:targetWindow)
    $pr = New-Object QW+RECT; [void][QW]::GetWindowRect($script:popup, [ref]$pr)
    $rows += [pscustomobject]@{ n = $i; word = $words[$idx]; source = $source; chars = $chars; expected = $words[$idx].Length; placedMs = $placed; contentMs = $content; focused = $focused; focusBack = $back; parked = ($pr.L -lt -10000) }
  }
} catch { Say "stopped: $_" }
finally { foreach ($m in @($CTRL, $ALT, $SHIFT)) { Key $m $true } }

if ($CheckClipboard) { $clipAfter = ClipState; Say "clipboard after:  $clipAfter"; Say "clipboard unchanged: $($clipBefore -eq $clipAfter)" }
$rows | Format-Table -AutoSize | Out-String -Width 200 | ForEach-Object { Say $_ }
function P($v, $p) { $s = @($v | Sort-Object); if ($s.Count -eq 0) { return 'n/a' }; $s[[math]::Min($s.Count - 1, [math]::Floor(($s.Count - 1) * $p))] }
$c = $rows | Where-Object { $_.contentMs }
Say ("SUMMARY target=$Target trials=$($rows.Count) content=$($c.Count) textOk=$(($rows | ? { $_.chars -eq $_.expected -or $_.chars -eq $_.expected + 1 }).Count) " +
  "uia=$(($rows | ? { $_.source -eq 'uia' }).Count) copy=$(($rows | ? { $_.source -eq 'copy' }).Count) " +
  "focused=$(($rows | ? { $_.focused }).Count) focusBack=$(($rows | ? { $_.focusBack }).Count) parked=$(($rows | ? { $_.parked }).Count)")
Say "content ms p50=$(P $c.contentMs .5) p95=$(P $c.contentMs .95) max=$(P $c.contentMs 1)"
$p = Get-Process $name | Select-Object -First 1
Say "memory workingSet=$([int]($p.WorkingSet64/1MB)) MB private=$([int]($p.PrivateMemorySize64/1MB)) MB handles=$($p.HandleCount) threads=$($p.Threads.Count)"
$out | Set-Content $Report -Encoding UTF8
