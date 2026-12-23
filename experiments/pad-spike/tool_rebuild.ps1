$ErrorActionPreference = 'Continue'
Set-Location C:\Users\Dienv\ql-experiments\pad_spike
$log = "$env:TEMP\pad_rebuild.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
flutter build appbundle --release *>> $log
"build exit=$LASTEXITCODE" | Add-Content $log
$java = 'C:\Program Files\Android\Android Studio\jbr\bin\java.exe'
$bt = "$env:TEMP\nuget_tool\bundletool.jar"
$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
$ks = "$env:USERPROFILE\.android\debug.keystore"
$dev = '192.168.1.107:39091'
$apks = 'build\spike_' + (Get-Date -Format HHmmss) + '.apks'
& $java -jar $bt build-apks "--bundle=build\app\outputs\bundle\release\app-release.aab" "--output=$apks" --local-testing --connected-device "--adb=$adb" "--device-id=$dev" "--ks=$ks" --ks-pass=pass:android --ks-key-alias=androiddebugkey --key-pass=pass:android *>> $log
"build-apks exit=$LASTEXITCODE" | Add-Content $log
& $java -jar $bt install-apks "--apks=$apks" "--adb=$adb" "--device-id=$dev" *>> $log
"install-apks exit=$LASTEXITCODE" | Add-Content $log
"ALLDONE" | Add-Content $log
