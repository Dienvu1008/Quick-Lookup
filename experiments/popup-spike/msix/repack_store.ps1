# Spike S5: repack the existing layout with the Partner Center identity.
# Produces an unsigned .msix for Store upload and a test-signed copy for local WACK.
$ErrorActionPreference = 'Continue'
$log = "$env:TEMP\s5_repack.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
$dir = 'C:\Users\Dienv\ql-msix'
$layout = "$dir\layout_152940"
Copy-Item 'C:\Users\Dienv\ql-experiments\popup_spike\msix\AppxManifest.xml' "$layout\AppxManifest.xml" -Force
$makeappx = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\makeappx.exe'
$st = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\signtool.exe'
$store = "$dir\QuickLookupDictionary_1.0.0.0_x64_store.msix"
$test = "$dir\QuickLookupDictionary_1.0.0.0_x64_testsigned.msix"
$sw = [Diagnostics.Stopwatch]::StartNew()
& $makeappx pack /d $layout /p $store /o *>> $log
"makeappx exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds) MB=$([int]((Get-Item $store).Length/1MB))" | Add-Content $log
Copy-Item $store $test -Force
$subject = 'CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485'
$cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object Subject -eq $subject | Select-Object -First 1
if (-not $cert) {
  $cert = New-SelfSignedCertificate -Type Custom -Subject $subject -KeyUsage DigitalSignature `
    -FriendlyName 'Quick Lookup spike S5 local test signing (not the Store certificate)' `
    -CertStoreLocation Cert:\CurrentUser\My -NotAfter (Get-Date).AddDays(30) `
    -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
}
Export-Certificate -Cert $cert -FilePath "$dir\store_identity_test.cer" | Out-Null
& $st sign /fd SHA256 /sha1 $cert.Thumbprint /s My $test *>> $log
"sign exit=$LASTEXITCODE thumb=$($cert.Thumbprint)" | Add-Content $log
"store=$store" | Add-Content $log
"test=$test" | Add-Content $log
'ALLDONE' | Add-Content $log
