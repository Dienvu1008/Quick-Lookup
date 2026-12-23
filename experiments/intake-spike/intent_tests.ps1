# Spike S6: drive the intake paths with adb (no touch input) and collect the log.
$ErrorActionPreference = 'Continue'
$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
$d = '192.168.1.113:33159'
$pkg = 'dev.dienvu.ql_intake_spike'
$act = "$pkg/.MainActivity"
$out = "$env:TEMP\s6_tests.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $out
function Am([string[]]$a) { $r = & $adb -s $d shell am start -W @a 2>&1 | Out-String; ($r -split "`n" | Where-Object { $_ -match 'TotalTime|WaitTime|LaunchState|Error|Warning' }) -join ' ' }
function Cold { & $adb -s $d shell am force-stop $pkg | Out-Null; Start-Sleep 2 }
& $adb -s $d logcat -c
& $adb -s $d shell input keyevent KEYCODE_WAKEUP

# 0. warm-up: first open verifies the packs (SHA-256 of about 1 GB)
Cold; "warmup: $(Am @('-n', $act))" | Add-Content $out; Start-Sleep 40
$long = ('lorem ipsum dolor sit amet ' * 400)
$cases = @(
  @('share en', @('-a', 'android.intent.action.SEND', '-t', 'text/plain', '--es', 'android.intent.extra.TEXT', "'give up'", '-n', $act)),
  @('processText de', @('-a', 'android.intent.action.PROCESS_TEXT', '-t', 'text/plain', '--es', 'android.intent.extra.PROCESS_TEXT', 'Haus', '--ez', 'android.intent.extra.PROCESS_TEXT_READONLY', 'true', '-n', $act)),
  @('deepLink vi', @('-a', 'android.intent.action.VIEW', '-d', "'quicklookup://lookup?q=nh%C3%A0&lang=vi'")),
  @('processText zh', @('-a', 'android.intent.action.PROCESS_TEXT', '-t', 'text/plain', '--es', 'android.intent.extra.PROCESS_TEXT', "'学习'", '-n', $act)),
  @('share empty', @('-a', 'android.intent.action.SEND', '-t', 'text/plain', '--es', 'android.intent.extra.TEXT', "''", '-n', $act)),
  @('share no extra', @('-a', 'android.intent.action.SEND', '-t', 'text/plain', '-n', $act)),
  @('share long 10800 chars', @('-a', 'android.intent.action.SEND', '-t', 'text/plain', '--es', 'android.intent.extra.TEXT', "'$long'", '-n', $act)),
  @('deepLink bad lang', @('-a', 'android.intent.action.VIEW', '-d', "'quicklookup://lookup?q=house&lang=%%%'"))
)
foreach ($mode in 'cold', 'warm') {
  foreach ($c in $cases) {
    if ($mode -eq 'cold') { Cold }
    "$mode | $($c[0]) | $(Am $c[1])" | Add-Content $out
    Start-Sleep 4
  }
}
# 3 rounds of warm repeated lookups for timing
for ($i = 0; $i -lt 10; $i++) {
  "warm-repeat $i | $(Am @('-a', 'android.intent.action.PROCESS_TEXT', '-t', 'text/plain', '--es', 'android.intent.extra.PROCESS_TEXT', 'house', '-n', $act))" | Add-Content $out
  Start-Sleep 2
}
"--- logcat" | Add-Content $out
& $adb -s $d logcat -d -s SPIKE flutter AndroidRuntime *>> $out
'ALLDONE' | Add-Content $out
