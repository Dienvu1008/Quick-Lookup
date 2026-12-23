# Copies the Vietnamese packs from the external dataset directory into the two
# asset-pack modules and writes a trimmed catalog.json (same entries, only vi).
# The source dataset is only read. Run after `flutter create` (see README.md).
param(
  [string]$PackDir = "$env:USERPROFILE\lkp-data\packs-2026.12.18",
  [string]$Project = "."
)
$cat = Get-Content "$PackDir\catalog.json" -Raw | ConvertFrom-Json
$fast = "$Project\android\vi_pack\src\main\assets"
$demand = "$Project\android\vi_audio_pack\src\main\assets"
New-Item -ItemType Directory $fast, $demand -Force | Out-Null
foreach ($n in 'vi-core', 'vi-ext', 'vi-media') {
  $e = $cat.packs | Where-Object packId -eq $n
  Copy-Item "$PackDir\$($e.file)" $fast
}
$e = $cat.packs | Where-Object packId -eq 'vi-audio'
Copy-Item "$PackDir\$($e.file)" $demand
$cat.packs = @($cat.packs | Where-Object { $_.language -eq 'vi' })
[IO.File]::WriteAllText("$fast\catalog.json", ($cat | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
Get-ChildItem $fast, $demand | Select-Object Name, Length
