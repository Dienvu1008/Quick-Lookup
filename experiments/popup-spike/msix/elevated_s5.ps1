# Spike S5, elevated part. Touches only the spike's own test certificate and package.
#  1. trust the test certificate (LocalMachine\TrustedPeople)
#  2. run the Windows App Certification Kit on the signed MSIX
#  3. install the MSIX (into WindowsApps) and time it
#  4. remove the test certificate from the trusted store again
$ErrorActionPreference = 'Continue'
$log = 'C:\Users\Dienv\ql-msix\s5_elevated.txt'
"start $(Get-Date -Format HH:mm:ss) admin=$(([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))" | Set-Content $log
$msix = 'C:\Users\Dienv\ql-msix\layout_152940.msix'
$cer = 'C:\Users\Dienv\ql-msix\spike_test.cer'
try {
  $c = Import-Certificate -FilePath $cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople
  "cert trusted: $($c.Thumbprint)" | Add-Content $log
  "signature now: $((Get-AuthenticodeSignature $msix).Status)" | Add-Content $log

  $wack = 'C:\Program Files (x86)\Windows Kits\10\App Certification Kit\appcert.exe'
  $report = 'C:\Users\Dienv\ql-msix\wack_' + (Get-Date -Format HHmmss) + '.xml'
  & $wack reset *>> $log
  $sw = [Diagnostics.Stopwatch]::StartNew()
  & $wack test -appxpackagepath $msix -reportoutputpath $report *>> $log
  "wack exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds) report=$report" | Add-Content $log

  Get-AppxPackage -Name QuickLookup.Spike -User Dienv -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    Add-AppxPackage -Path $msix -ErrorAction Stop
    "install ok secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $log
  } catch { "install FAILED secs=$([int]$sw.Elapsed.TotalSeconds): $($_.Exception.Message)" | Add-Content $log }
  $p = Get-AppxPackage -Name QuickLookup.Spike
  "installed: $($p.PackageFullName) at $($p.InstallLocation) signature=$($p.SignatureKind)" | Add-Content $log
} catch {
  "ERROR $($_.Exception.Message)" | Add-Content $log
} finally {
  Get-ChildItem Cert:\LocalMachine\TrustedPeople | Where-Object Subject -eq 'CN=QuickLookupSpike' | Remove-Item
  "cert still trusted: $([bool](Get-ChildItem Cert:\LocalMachine\TrustedPeople | Where-Object Subject -eq 'CN=QuickLookupSpike'))" | Add-Content $log
  'ALLDONE' | Add-Content $log
}
