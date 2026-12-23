# Spike S6: build a release APK (arm64), install it, push the four core packs
# with a trimmed catalog to the app's external files directory.
param([switch]$SkipPacks)
$ErrorActionPreference = 'Continue'
$log = "$env:TEMP\s6_build.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
$dev = '192.168.1.113:33159'
$pkg = 'dev.dienvu.ql_intake_spike'
Set-Location C:\Users\Dienv\ql-experiments\intake_spike
flutter pub get *>> $log
flutter build apk --release --target-platform android-arm64 *>> $log
"build exit=$LASTEXITCODE" | Add-Content $log
& $adb -s $dev install -r build\app\outputs\flutter-apk\app-release.apk *>> $log
"install exit=$LASTEXITCODE" | Add-Content $log
if (-not $SkipPacks) {
  $src = 'C:\Users\Dienv\lkp-data\packs-2026.12.18'
  $cat = Get-Content "$src\catalog.json" -Raw | ConvertFrom-Json
  $want = 'en-core', 'vi-core', 'de-core', 'zh-core'
  $cat.packs = @($cat.packs | Where-Object { $want -contains $_.packId })
  $tmpCat = "$env:TEMP\s6_catalog.json"
  [IO.File]::WriteAllText($tmpCat, ($cat | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
  $dst = "/sdcard/Android/data/$pkg/files/packs"
  & $adb -s $dev shell mkdir -p $dst *>> $log
  & $adb -s $dev push $tmpCat "$dst/catalog.json" *>> $log
  $sw = [Diagnostics.Stopwatch]::StartNew()
  foreach ($p in $cat.packs) { & $adb -s $dev push "$src\$($p.file)" "$dst/$($p.file)" *>> $log }
  "packs pushed: $($cat.packs.Count) in $([int]$sw.Elapsed.TotalSeconds) s" | Add-Content $log
  & $adb -s $dev shell ls -l $dst *>> $log
}
'ALLDONE' | Add-Content $log
