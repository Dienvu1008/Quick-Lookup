param([string]$Target = 'notepad', [int]$Trials = 3, [string]$Out = 'run.txt', [string]$Variant = 'hide', [switch]$Build)
$ErrorActionPreference = 'Continue'
Set-Location C:\Users\Dienv\ql-experiments\popup_spike
$o = Join-Path $env:TEMP $Out
'' | Set-Content $o
Get-Process ql_popup_spike -ErrorAction SilentlyContinue | Stop-Process -Force
Get-Process | Where-Object { $_.MainWindowTitle -like 'ql_s1_words*' } | ForEach-Object { [void]$_.CloseMainWindow() }
Start-Sleep 2
if ($Build) {
  flutter build windows --release *> "$env:TEMP\pop_build2.txt"
  "build exit=$LASTEXITCODE" | Add-Content $o
}
Set-Content "$env:TEMP\ql_popup_spike.log" ''
$env:QL_VARIANT = $Variant
& powershell -NoProfile -ExecutionPolicy Bypass -File .\s1_test.ps1 -Target $Target -Trials $Trials *>> $o
"--- native log" | Add-Content $o
Get-Content "$env:TEMP\ql_popup_spike.log" -Encoding UTF8 | Select-Object -First 40 | Add-Content $o
'ALLDONE' | Add-Content $o
