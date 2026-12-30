# Builds the Microsoft Store package: release build, layout with the packs,
# windows/msix/AppxManifest.xml and Assets, then makeappx. The Store signs
# the package after certification, so the output is unsigned; -TestSign also
# writes a copy signed with a local test certificate for WACK and sideloading.
#
#   tool/windows/make_msix.ps1 -PackDir C:\...\packs-2026.12.18 [-TestSign] [-SkipBuild]
param(
  [Parameter(Mandatory = $true)][string]$PackDir,
  [string]$Out = (Join-Path $env:USERPROFILE 'ql-msix'),
  [switch]$TestSign,
  [switch]$SkipBuild,
  [string]$Sdk = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $root

# Version: pubspec "x.y.z+n" becomes the MSIX "x.y.z.0" (the Store needs the
# last part to be 0).
$v = (Select-String -Path pubspec.yaml -Pattern '^version:\s*(\d+)\.(\d+)\.(\d+)').Matches[0].Groups
$version = "$($v[1].Value).$($v[2].Value).$($v[3].Value).0"

if (-not $SkipBuild) {
  # No QL_PACK_DIR define: the packaged app reads packs\ next to the exe.
  flutter build windows --release
  if ($LASTEXITCODE -ne 0) { throw 'flutter build failed' }
}
$release = Join-Path $root 'build\windows\x64\runner\Release'
$layout = Join-Path $Out "layout_$version"
if (Test-Path $layout) { throw "$layout exists; move it away first" }
New-Item -ItemType Directory $layout | Out-Null
Copy-Item "$release\*" $layout -Recurse
# The runner links the MSVC runtime dynamically. The manifest declares no
# VCLibs framework, so the package carries the DLLs app-locally; without them
# the app does not start on a PC that has no Visual C++ Redistributable.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$crt = Get-ChildItem (Join-Path $vs 'VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT') -Directory |
  Sort-Object FullName -Descending | Select-Object -First 1
if (-not $crt) { throw "no VC++ redist CRT folder under $vs" }
foreach ($dll in 'vcruntime140.dll', 'vcruntime140_1.dll', 'msvcp140.dll') {
  Copy-Item (Join-Path $crt.FullName $dll) $layout
}
Copy-Item "$root\windows\msix\Assets" "$layout\Assets" -Recurse
$manifest = (Get-Content "$root\windows\msix\AppxManifest.xml" -Raw -Encoding UTF8).Replace('__VERSION__', $version)
[IO.File]::WriteAllText("$layout\AppxManifest.xml", $manifest, (New-Object Text.UTF8Encoding $false))

# Packs: the files of catalog.json, read in place by the app (ADR 0004).
$catalog = Get-Content (Join-Path $PackDir 'catalog.json') -Raw | ConvertFrom-Json
New-Item -ItemType Directory "$layout\packs" | Out-Null
Copy-Item (Join-Path $PackDir 'catalog.json') "$layout\packs\"
foreach ($p in $catalog.packs) { Copy-Item (Join-Path $PackDir $p.file) "$layout\packs\" }

# Resource index for the scaled assets (scale-100/200/400, targetsize).
& "$Sdk\makepri.exe" createconfig /cf "$layout\priconfig.xml" /dq en-US /o | Out-Null
& "$Sdk\makepri.exe" new /pr $layout /cf "$layout\priconfig.xml" /of "$layout\resources.pri" /o | Out-Null
Move-Item "$layout\priconfig.xml" (Join-Path $Out "priconfig_$version.xml") -Force

$msix = Join-Path $Out "QuickLookupDictionary_${version}_x64.msix"
& "$Sdk\makeappx.exe" pack /d $layout /p $msix /o
if ($LASTEXITCODE -ne 0) { throw 'makeappx failed' }
"package: $msix ($([int]((Get-Item $msix).Length / 1MB)) MB)"

if ($TestSign) {
  $subject = 'CN=6EEFC71B-DF39-4D0E-91FB-8C7C92F84485'
  $cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Subject -eq $subject -and $_.NotAfter -gt (Get-Date) } | Select-Object -First 1
  if (-not $cert) {
    $cert = New-SelfSignedCertificate -Type Custom -Subject $subject -KeyUsage DigitalSignature `
      -FriendlyName 'Quick Lookup local test signing (not the Store certificate)' `
      -CertStoreLocation Cert:\CurrentUser\My -NotAfter (Get-Date).AddDays(30) `
      -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
  }
  $test = $msix -replace '\.msix$', '_testsigned.msix'
  Copy-Item $msix $test -Force
  & "$Sdk\signtool.exe" sign /fd SHA256 /sha1 $cert.Thumbprint /s My $test
  "test-signed: $test (trust the certificate in Local Machine\Trusted People to install)"
}
