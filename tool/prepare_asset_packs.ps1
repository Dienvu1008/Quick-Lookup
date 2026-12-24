# Copies the packs of a dataset release into the Android asset-pack modules
# (ADR 0004). The source directory is only read; files are copied
# byte-identical and their size and SHA-256 are checked against catalog.json.
# The copied files are git-ignored (android/*/src/main/assets/).
#
#   tool/prepare_asset_packs.ps1 -PackDir C:\path\to\packs-2026.12.18 -Packs lang_vi,audio_vi
#
# Prints the -Pql.assetPacks value to pass to `flutter build appbundle`.
param(
  [Parameter(Mandatory = $true)][string]$PackDir,
  [string[]]$Packs = @('lang_en', 'lang_vi', 'lang_de', 'lang_zh', 'audio_en', 'audio_vi', 'audio_de', 'audio_zh'),
  [switch]$SkipHash
)
$ErrorActionPreference = 'Stop'
# A comma-separated value passed through -File arrives as one string.
$Packs = @($Packs | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$root = Split-Path -Parent $PSScriptRoot
$catalog = Get-Content (Join-Path $PackDir 'catalog.json') -Raw | ConvertFrom-Json
function AssetPackOf([string]$packId) {
  $lang, $tier = $packId.Split('-', 2)
  if ($tier -eq 'audio') { "audio_$lang" } else { "lang_$lang" }
}
foreach ($pack in $Packs) {
  $assets = Join-Path $root "android\$pack\src\main\assets"
  New-Item -ItemType Directory $assets -Force | Out-Null
  Get-ChildItem $assets -Filter *.sqlite | ForEach-Object { Remove-Item $_.FullName }
  foreach ($e in $catalog.packs | Where-Object { (AssetPackOf $_.packId) -eq $pack }) {
    $src = Join-Path $PackDir $e.file
    $dst = Join-Path $assets $e.file
    Copy-Item $src $dst
    $len = (Get-Item $dst).Length
    if ($len -ne [int64]$e.size) { throw "$($e.file): size $len, catalog $($e.size)" }
    if (-not $SkipHash) {
      $h = (Get-FileHash $dst -Algorithm SHA256).Hash.ToLower()
      if ($h -ne $e.sha256) { throw "$($e.file): SHA-256 differs from catalog.json" }
    }
    "{0,-10} {1,-40} {2,8:N0} MB" -f $pack, $e.file, ($len / 1MB)
  }
}
"-Pql.assetPacks=$($Packs -join ',')"
