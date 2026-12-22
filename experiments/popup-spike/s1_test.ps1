param(
  [string]$Target = 'notepad',   # notepad | edge
  [int]$Trials = 30,
  [string]$Exe = 'C:\Users\Dienv\ql-experiments\popup_spike\build\windows\x64\runner\Release\ql_popup_spike.exe'
)
$ErrorActionPreference = 'Continue'
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text;
public class W {
  [DllImport("user32.dll")] public static extern uint MapVirtualKey(uint c, uint t);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowThreadProcessId(IntPtr h, out int pid);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  public static IntPtr FindPopup(int pid) { IntPtr found = IntPtr.Zero; EnumWindows((h, l) => { int p; GetWindowThreadProcessId(h, out p); if (p == pid && Title(h) == "ql_popup_spike") { found = h; return false; } return true; }, IntPtr.Zero); return found; }
  public static string Title(IntPtr h) { var sb = new StringBuilder(256); GetWindowText(h, sb, 256); return sb.ToString(); }
  public static int Pid(IntPtr h) { int p; GetWindowThreadProcessId(h, out p); return p; }
}
'@
function Key([byte]$vk, [bool]$up = $false) { $sc = [byte][W]::MapVirtualKey($vk, 0); $ext = if (@(0x23,0x24,0x25,0x26,0x27,0x28) -contains $vk) { 1 } else { 0 }; [W]::keybd_event($vk, $sc, ($ext -bor $(if ($up) { 2 } else { 0 })), [UIntPtr]::Zero) }
function Tap([byte]$vk) { Key $vk; Key $vk $true; Start-Sleep -Milliseconds 25 }
function Combo([byte[]]$mods, [byte]$vk) { foreach ($m in $mods) { Key $m }; Start-Sleep -Milliseconds 20; Tap $vk; foreach ($m in $mods) { Key $m $true }; Start-Sleep -Milliseconds 25 }
$CTRL = 0x11; $ALT = 0x12; $SHIFT = 0x10; $HOME_ = 0x24; $END = 0x23; $DOWN = 0x28; $ESC = 0x1B; $D = 0x44
$log = Join-Path $env:TEMP 'ql_popup_spike.log'
$words = @('house', 'run', 'give up', 'Haus', 'Zeit', 'nhà', '学习', 'comprehensive', 'bank', 'anrufen')

# 1. start the popup app (once) and wait for the SDK
$app = Get-Process ql_popup_spike -ErrorAction SilentlyContinue
if (-not $app) {
  Set-Content $log '' -Encoding UTF8
  $app = Start-Process $Exe -PassThru
  for ($i = 0; $i -lt 120; $i++) { Start-Sleep 2; if ((Get-Content $log -Raw) -match 'sdk open') { break } }
}
Get-Content $log | Select-String 'hotkey|sdk open|RegisterHotKey' | ForEach-Object { $_.Line }
$popup = [W]::FindPopup((Get-Process ql_popup_spike).Id)
"popup hwnd=$popup visibleAtStart=$([W]::IsWindowVisible($popup))"; $p0 = Get-Process ql_popup_spike; "memory0: workingSet=$([int]($p0.WorkingSet64/1MB)) MB private=$([int]($p0.PrivateMemorySize64/1MB)) MB handles=$($p0.HandleCount) threads=$($p0.Threads.Count)"

# 2. target window
if ($Target -eq 'notepad') {
  $file = Join-Path $env:TEMP ('ql_s1_words_' + (Get-Date -Format HHmmss) + '.txt')
  [IO.File]::WriteAllText($file, (($words -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding $true))
  Start-Process notepad.exe $file | Out-Null
} else {
  $file = Join-Path $env:TEMP ('ql_s1_words_' + (Get-Date -Format HHmmss) + '.html')
  $html = '<html><meta charset="utf-8"><body style="font-size:28px">' + (($words | ForEach-Object { "<div>$_</div>" }) -join '') + '</body></html>'
  [IO.File]::WriteAllText($file, $html, (New-Object Text.UTF8Encoding $false))
  Start-Process 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe' @('--new-window','--no-first-run','--disable-features=msEdgeSidebarV2', $file) | Out-Null
}
Start-Sleep 4
$tgt = [W]::GetForegroundWindow()
"target hwnd=$tgt title='$([W]::Title($tgt))' pid=$([W]::Pid($tgt))"
$r = New-Object W+RECT; [void][W]::GetWindowRect($tgt, [ref]$r)
[void][W]::SetCursorPos([int](($r.L + $r.R) / 2), [int](($r.T + $r.B) / 2))

# 3. trials
$res = @()
for ($i = 0; $i -lt $Trials; $i++) {
  [void][W]::SetForegroundWindow($tgt); Start-Sleep -Milliseconds 150
  $idx = $i % $words.Count
  if ($Target -eq 'notepad') {
    Combo @($CTRL) $HOME_
    for ($k = 0; $k -lt $idx; $k++) { Tap $DOWN }
    Tap $HOME_; Combo @($SHIFT) $END
  } else {
    # Edge: double-click the word is not scriptable without mouse; use caret browsing off: select via mouse triple-click on line
    $y = $r.T + 128 + ($idx * 40)
    [void][W]::SetCursorPos($r.L + 220, $y)
    Add-Type -Name M -Namespace N -MemberDefinition '[DllImport("user32.dll")] public static extern void mouse_event(uint f,int x,int y,uint d,UIntPtr e);' -ErrorAction SilentlyContinue
    for ($c = 0; $c -lt 3; $c++) { [N.M]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [N.M]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 40 }
  }
  Start-Sleep -Milliseconds 200
  $before = (Get-Content $log).Count
  $t = [Diagnostics.Stopwatch]::StartNew()
  Combo @($CTRL, $ALT) $D
  $content = $null; $shell = $null; $shown = $null
  for ($w = 0; $w -lt 100; $w++) {
    Start-Sleep -Milliseconds 30
    $new = (Get-Content $log | Select-Object -Skip $before) -join "`n"
    if ($new -match 'stage content at ([\d.]+)') { $content = [double]$Matches[1]; if ($new -match 'stage shell at ([\d.]+)') { $shell = [double]$Matches[1] }; if ($new -match 'placed at ([\d.]+) ms') { $shown = [double]$Matches[1] }; break }
  }
  $fgPopup = ([W]::GetForegroundWindow() -eq $popup)
  $pr = New-Object W+RECT; [void][W]::GetWindowRect($popup, [ref]$pr); $vis = ([W]::IsWindowVisible($popup) -and $pr.L -gt -10000)
  $lookup = ((Get-Content $log | Select-Object -Skip $before) | Select-String 'capture ok=(\d)' | ForEach-Object { $_.Matches[0].Groups[1].Value })
  $capText = ((Get-Content $log | Select-Object -Skip $before) | Select-String 'text=(.*)$' | ForEach-Object { $_.Matches[0].Groups[1].Value }) -join ''
  Tap $ESC; Start-Sleep -Milliseconds 250
  $fgNow = [W]::GetForegroundWindow(); $fgBack = ($fgNow -eq $tgt); $fgTitle = [W]::Title($fgNow)
  $pr2 = New-Object W+RECT; [void][W]::GetWindowRect($popup, [ref]$pr2); $visAfter = ([W]::IsWindowVisible($popup) -and $pr2.L -gt -10000)
  $res += [pscustomobject]@{ n = $i; word = $words[$idx]; capOk = $lookup; captured = $capText; shownMs = $shown; shellMs = $shell; contentMs = $content; popupVisible = $vis; popupFocused = $fgPopup; focusReturned = $fgBack; fgAfter = $fgTitle; hiddenAfterEsc = (-not $visAfter) }
}
$res | Format-Table -AutoSize | Out-String -Width 220
$ok = $res | Where-Object { $_.contentMs }
function P($v, $p) { $s = @($v | Sort-Object); if ($s.Count -eq 0) { return 'n/a' }; $s[[math]::Min($s.Count - 1, [math]::Floor(($s.Count - 1) * $p))] }
"SUMMARY target=$Target trials=$Trials contentSeen=$($ok.Count) captureOk=$(($res | ? { $_.capOk -eq '1' }).Count) focusReturned=$(($res | ? { $_.focusReturned }).Count) popupFocused=$(($res | ? { $_.popupFocused }).Count) hiddenAfterEsc=$(($res | ? { $_.hiddenAfterEsc }).Count)"
"placed ms p50=$(P ($res.shownMs | ? { $_ }) .5) p95=$(P ($res.shownMs | ? { $_ }) .95)"
"shell ms     p50=$(P ($res.shellMs | ? { $_ }) .5) p95=$(P ($res.shellMs | ? { $_ }) .95)"
"content ms   p50=$(P ($res.contentMs | ? { $_ }) .5) p95=$(P ($res.contentMs | ? { $_ }) .95) max=$(P ($res.contentMs | ? { $_ }) 1)"
$p = Get-Process ql_popup_spike
"memory: workingSet=$([int]($p.WorkingSet64/1MB)) MB private=$([int]($p.PrivateMemorySize64/1MB)) MB handles=$($p.HandleCount) threads=$($p.Threads.Count)"
