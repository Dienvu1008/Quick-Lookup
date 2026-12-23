# Spike S5: build the release app, lay out an MSIX with the 16 real packs, pack it.
param([switch]$NoPacks, [string]$Root = 'C:\Users\Dienv\ql-msix')
$ErrorActionPreference = 'Continue'
$log = "$env:TEMP\s5_make.txt"
"start $(Get-Date -Format HH:mm:ss)" | Set-Content $log
$proj = 'C:\Users\Dienv\ql-experiments\popup_spike'
Set-Location $proj
Get-Process ql_popup_spike -ErrorAction SilentlyContinue | Stop-Process -Force
flutter build windows --release *>> $log
"build exit=$LASTEXITCODE" | Add-Content $log

$layout = Join-Path $Root ('layout_' + (Get-Date -Format HHmmss))
New-Item -ItemType Directory "$layout\Assets" -Force | Out-Null
Copy-Item "$proj\build\windows\x64\runner\Release\*" $layout -Recurse
Copy-Item "$proj\msix\AppxManifest.xml" $layout

Add-Type -AssemblyName System.Drawing
foreach ($a in @(@('StoreLogo', 50), @('Square150x150Logo', 150), @('Square44x44Logo', 44))) {
  $bmp = New-Object Drawing.Bitmap $a[1], $a[1]
  $g = [Drawing.Graphics]::FromImage($bmp); $g.Clear([Drawing.Color]::FromArgb(63, 81, 181))
  $g.DrawString('QL', (New-Object Drawing.Font 'Segoe UI', ($a[1] / 3)), [Drawing.Brushes]::White, 2, 2)
  $bmp.Save("$layout\Assets\$($a[0]).png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
}

if (-not $NoPacks) {
  $src = 'C:\Users\Dienv\lkp-data\packs-2026.12.18'
  $cat = Get-Content "$src\catalog.json" -Raw | ConvertFrom-Json
  New-Item -ItemType Directory "$layout\packs" -Force | Out-Null
  Copy-Item "$src\catalog.json" "$layout\packs\"
  $sw = [Diagnostics.Stopwatch]::StartNew()
  foreach ($p in $cat.packs) { Copy-Item "$src\$($p.file)" "$layout\packs\" }
  "packs copied: $($cat.packs.Count) in $([int]$sw.Elapsed.TotalSeconds) s" | Add-Content $log
}
"layout=$layout" | Add-Content $log
"layout size MB=$([int]((Get-ChildItem $layout -Recurse -File | Measure-Object Length -Sum).Sum / 1MB))" | Add-Content $log

$makeappx = 'C:\Program Files (x86)\Windows Kits\10\bin\10.0.26100.0\x64\makeappx.exe'
$msix = "$layout.msix"
$sw = [Diagnostics.Stopwatch]::StartNew()
& $makeappx pack /d $layout /p $msix /o *>> $log
"makeappx exit=$LASTEXITCODE secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $log
if (Test-Path $msix) { "msix=$msix MB=$([int]((Get-Item $msix).Length / 1MB))" | Add-Content $log }
'ALLDONE' | Add-Content $log
