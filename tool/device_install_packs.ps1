# Builds the app bundle with the given asset packs and installs it on a
# connected device in Play Asset Delivery local-testing mode (bundletool).
# Local testing simulates Play delivery on the device; it is not the Play Store.
#
#   tool/device_install_packs.ps1 -PackDir C:\path\to\packs-2026.12.18 `
#       -Packs lang_en,lang_vi,lang_zh,audio_vi -Device 192.168.1.113:40665 `
#       -Bundletool C:\tools\bundletool.jar
param(
  [Parameter(Mandatory = $true)][string]$PackDir,
  [Parameter(Mandatory = $true)][string[]]$Packs,
  [Parameter(Mandatory = $true)][string]$Device,
  [Parameter(Mandatory = $true)][string]$Bundletool,
  [string]$Java = 'C:\Program Files\Android\Android Studio\jbr\bin\java.exe',
  [string]$Adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe",
  [string]$Log = "$env:TEMP\ql_device_install.txt"
)
$ErrorActionPreference = 'Continue'
# A comma-separated value passed through -File arrives as one string.
$Packs = @($Packs | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $Log
$sw = [Diagnostics.Stopwatch]::StartNew()
& (Join-Path $PSScriptRoot 'prepare_asset_packs.ps1') -PackDir $PackDir -Packs $Packs *>> $Log
"prepare secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $Log
$sw.Restart()
flutter build appbundle --release "--android-project-arg=ql.assetPacks=$($Packs -join ',')" *>> $Log
"build exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $Log
$aab = 'build\app\outputs\bundle\release\app-release.aab'
"aab MB=$([int]((Get-Item $aab).Length / 1MB))" | Add-Content $Log
$apks = "build\app\outputs\ql_$(Get-Date -Format HHmmss).apks"
$ks = "$env:USERPROFILE\.android\debug.keystore"
$sw.Restart()
& $Java -jar $Bundletool build-apks "--bundle=$aab" "--output=$apks" --local-testing --connected-device "--adb=$Adb" "--device-id=$Device" "--ks=$ks" --ks-pass=pass:android --ks-key-alias=androiddebugkey --key-pass=pass:android *>> $Log
"build-apks exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $Log
$sw.Restart()
& $Java -jar $Bundletool install-apks "--apks=$apks" "--adb=$Adb" "--device-id=$Device" *>> $Log
"install-apks exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $Log
'ALLDONE' | Add-Content $Log
