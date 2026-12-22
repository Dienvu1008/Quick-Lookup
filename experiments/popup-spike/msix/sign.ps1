$ErrorActionPreference = 'Continue'
$log = "$env:TEMP\s5_sign.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
$msix = 'C:\Users\Dienv\ql-msix\layout_152940.msix'
$st = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
$cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object Subject -eq 'CN=QuickLookupSpike' | Select-Object -First 1
$sw = [Diagnostics.Stopwatch]::StartNew()
& $st sign /fd SHA256 /sha1 $cert.Thumbprint /s My $msix *>> $log
"sign exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $log
"signature: $((Get-AuthenticodeSignature $msix).Status)" | Add-Content $log
Get-AppxPackage -Name QuickLookup.Spike | Remove-AppxPackage *>> $log
"dev registration present: $([bool](Get-AppxPackage -Name QuickLookup.Spike))" | Add-Content $log
'ALLDONE' | Add-Content $log
