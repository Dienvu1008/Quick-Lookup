# Store listing images for Partner Center (Store logos and display images).
#   tool/branding/make_store_art.ps1 [-Out <folder>]
# Poster 720x1080 (2:3), box art 1080x1080, tile icons 300/150/71.
param([string]$Out = (Join-Path $env:USERPROFILE 'ql-store-art'))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
New-Item -ItemType Directory -Force $Out | Out-Null

function Save-Scaled($srcImage, [int]$size, [string]$file) {
  $bmp = New-Object Drawing.Bitmap $size, $size
  $gfx = [Drawing.Graphics]::FromImage($bmp)
  $gfx.InterpolationMode = 'HighQualityBicubic'; $gfx.SmoothingMode = 'HighQuality'; $gfx.PixelOffsetMode = 'HighQuality'
  $gfx.DrawImage($srcImage, 0, 0, $size, $size); $gfx.Dispose()
  $bmp.Save($file, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
}

$icon = [Drawing.Image]::FromFile((Join-Path $root 'assets\branding\icon-1024.png'))

# 1:1 box art and the tile icons.
Save-Scaled $icon 1080 (Join-Path $Out 'box-art-1080x1080.png')
Save-Scaled $icon 300 (Join-Path $Out 'tile-300x300.png')
Save-Scaled $icon 150 (Join-Path $Out 'tile-150x150.png')
Save-Scaled $icon 71 (Join-Path $Out 'tile-71x71.png')

# 2:3 poster: the picture on a background of the icon's edge colour with its
# edges feathered, the name below it. ASCII text only (the file is read by
# Windows PowerShell 5, which would mangle other characters).
$probe = New-Object Drawing.Bitmap $icon
$samples = @(@(512, 12), @(12, 512), @(1011, 512), @(512, 1011)) | ForEach-Object { $probe.GetPixel($_[0], $_[1]) }
$probe.Dispose()
$bg = [Drawing.Color]::FromArgb(
  [int]($samples | ForEach-Object { $_.R } | Measure-Object -Average).Average,
  [int]($samples | ForEach-Object { $_.G } | Measure-Object -Average).Average,
  [int]($samples | ForEach-Object { $_.B } | Measure-Object -Average).Average)
$w = 720; $h = 1080
$poster = New-Object Drawing.Bitmap $w, $h
$gfx = [Drawing.Graphics]::FromImage($poster)
$gfx.InterpolationMode = 'HighQualityBicubic'; $gfx.SmoothingMode = 'HighQuality'; $gfx.TextRenderingHint = 'AntiAliasGridFit'
$gfx.Clear($bg)
$pic = 680; $px = [int](($w - $pic) / 2); $py = 120; $fd = 160
$gfx.DrawImage($icon, $px, $py, $pic, $pic)
$clear = [Drawing.Color]::FromArgb(0, $bg)
# top, bottom, left, right feather strips: (x, y, width, height, angle, opaque first)
$strips = @(
  @($px, $py, $pic, $fd, 90, $true),
  @($px, ($py + $pic - $fd), $pic, $fd, 90, $false),
  @($px, $py, $fd, $pic, 0, $true),
  @(($px + $pic - $fd), $py, $fd, $pic, 0, $false))
foreach ($s in $strips) {
  $rect = New-Object Drawing.Rectangle ([int]$s[0]), ([int]$s[1]), ([int]$s[2]), ([int]$s[3])
  if ($s[5]) { $c1 = $bg; $c2 = $clear } else { $c1 = $clear; $c2 = $bg }
  $lb = New-Object Drawing.Drawing2D.LinearGradientBrush $rect, $c1, $c2, ([single]$s[4])
  $lb.WrapMode = 'TileFlipXY'
  $gfx.FillRectangle($lb, $rect); $lb.Dispose()
}
$fmt = New-Object Drawing.StringFormat; $fmt.Alignment = 'Center'
$font1 = New-Object Drawing.Font 'Segoe UI Semibold', 54, ([Drawing.FontStyle]::Regular), 'Pixel'
$font2 = New-Object Drawing.Font 'Segoe UI', 30, ([Drawing.FontStyle]::Regular), 'Pixel'
$muted = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(210, 225, 245))
$gfx.DrawString('Quick Lookup', $font1, [Drawing.Brushes]::White, (New-Object Drawing.RectangleF 0, 830, $w, 80), $fmt)
$gfx.DrawString('Offline dictionary', $font2, $muted, (New-Object Drawing.RectangleF 0, 905, $w, 50), $fmt)
$gfx.DrawString('English, Vietnamese, German, Chinese', $font2, $muted, (New-Object Drawing.RectangleF 0, 950, $w, 50), $fmt)
$gfx.Dispose()
$poster.Save((Join-Path $Out 'poster-720x1080.png'), [Drawing.Imaging.ImageFormat]::Png); $poster.Dispose()
$icon.Dispose()
Get-ChildItem $Out -Filter *.png | Select-Object Name, Length
