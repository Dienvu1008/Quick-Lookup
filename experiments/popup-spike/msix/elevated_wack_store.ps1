# Spike S5, elevated: WACK on the package with the Partner Center identity.
# Trusts the local test certificate only for the duration of the run. No install.
$ErrorActionPreference = 'Continue'
$dir = 'C:\Users\Dienv\ql-msix'
$log = "$dir\s5_wack_store.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
$msix = "$dir\QuickLookupDictionary_1.0.0.0_x64_testsigned.msix"
$subject = 'CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485'
try {
  $c = Import-Certificate -FilePath "$dir\store_identity_test.cer" -CertStoreLocation Cert:\LocalMachine\TrustedPeople
  "cert trusted: $($c.Thumbprint); signature: $((Get-AuthenticodeSignature $msix).Status)" | Add-Content $log
  $wack = 'C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe'
  $report = "$dir\wack_store_" + (Get-Date -Format HHmmss) + '.xml'
  & $wack reset *>> $log
  $sw = [Diagnostics.Stopwatch]::StartNew()
  & $wack test -appxpackagepath $msix -reportoutputpath $report *>> $log
  "wack exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds) report=$report" | Add-Content $log
} catch {
  "ERROR $($_.Exception.Message)" | Add-Content $log
} finally {
  Get-ChildItem Cert:\LocalMachine\TrustedPeople | Where-Object Subject -eq $subject | Remove-Item
  "cert still trusted: $([bool](Get-ChildItem Cert:\LocalMachine\TrustedPeople | Where-Object Subject -eq $subject))" | Add-Content $log
  'ALLDONE' | Add-Content $log
}
