param(
  [string]$SourceRoot = "docs/8bits visual/characters",
  [string]$PublicRoot = "public/assets"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$assets = @(
  @{ Slug = "hinel-danka"; Source = "Hinel Danka Steampunk Pixel Character Sheet.png" },
  @{ Slug = "hinel-0"; Source = "Hinel-0 Steampunk Automaton Character Sheet.png" },
  @{ Slug = "bob-the-slayer"; Source = "Bob the Slayer Pixel Character Sheet.png" }
)

# Area potret di dalam frame. Kalibrasi ulang bila frame ikut ter-crop.
$crop = @{ X = 30; Y = 75; W = 478; H = 478 }
$sizes = @(256, 32)

$characterDir = Join-Path $PublicRoot "characters"
$sheetDir = Join-Path $PublicRoot "character-sheets"
New-Item -ItemType Directory -Force -Path $characterDir | Out-Null
New-Item -ItemType Directory -Force -Path $sheetDir | Out-Null

foreach ($asset in $assets) {
  $sourcePath = Join-Path $SourceRoot $asset.Source
  if (-not (Test-Path $sourcePath)) {
    throw "Sumber tidak ditemukan: $sourcePath"
  }

  $resolved = (Resolve-Path $sourcePath).Path
  $image = [System.Drawing.Image]::FromFile($resolved)
  $sourceRect = New-Object System.Drawing.Rectangle($crop.X, $crop.Y, $crop.W, $crop.H)

  foreach ($size in $sizes) {
    $bitmap = New-Object System.Drawing.Bitmap($size, $size)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $graphics.DrawImage(
      $image,
      (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
      $sourceRect,
      [System.Drawing.GraphicsUnit]::Pixel
    )
    $graphics.Dispose()

    $suffix = if ($size -eq 32) { "portrait-32" } else { "portrait" }
    $outputPath = Join-Path $characterDir "$($asset.Slug)-$suffix.png"
    $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bitmap.Dispose()
    Write-Output "potret  -> $outputPath"
  }

  $image.Dispose()

  $sheetPath = Join-Path $sheetDir "$($asset.Slug).png"
  Copy-Item -Path $resolved -Destination $sheetPath -Force
  Write-Output "sheet   -> $sheetPath"
}

Write-Output "Selesai: $($assets.Count) karakter."
