param(
  [string]$SourceRoot = "docs/8bits visual/characters",
  [string]$PublicRoot = "public/assets/sprites"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$assets = @(
  @{ Slug = "hinel-danka"; Source = "Hinel Danka Steampunk Pixel Character Sheet.png" },
  @{ Slug = "hinel-0"; Source = "Hinel-0 Steampunk Automaton Character Sheet.png" },
  @{ Slug = "bob-the-slayer"; Source = "Bob the Slayer Pixel Character Sheet.png" }
)

# Grid sprite bergerak di sheet: 4 kolom (frame) x 4 baris (arah).
$columns = @(155, 260, 365, 470)
$rows = @(635, 770, 905, 1040)
$cellWidth = 100
$cellHeight = 135
$tolerance = 24

function Remove-PanelBackground {
  param([System.Drawing.Bitmap]$Bitmap, [int]$Tolerance)

  $width = $Bitmap.Width
  $height = $Bitmap.Height
  $background = $Bitmap.GetPixel(1, 1)
  $visited = New-Object 'bool[,]' $width, $height
  $stack = New-Object 'System.Collections.Generic.Stack[System.Drawing.Point]'

  for ($x = 0; $x -lt $width; $x++) {
    $stack.Push((New-Object System.Drawing.Point($x, 0)))
    $stack.Push((New-Object System.Drawing.Point($x, ($height - 1))))
  }
  for ($y = 0; $y -lt $height; $y++) {
    $stack.Push((New-Object System.Drawing.Point(0, $y)))
    $stack.Push((New-Object System.Drawing.Point(($width - 1), $y)))
  }

  while ($stack.Count -gt 0) {
    $point = $stack.Pop()
    $px = $point.X
    $py = $point.Y
    if ($px -lt 0 -or $py -lt 0 -or $px -ge $width -or $py -ge $height) { continue }
    if ($visited[$px, $py]) { continue }
    $visited[$px, $py] = $true

    $color = $Bitmap.GetPixel($px, $py)
    $distance =
      [Math]::Abs($color.R - $background.R) +
      [Math]::Abs($color.G - $background.G) +
      [Math]::Abs($color.B - $background.B)
    if ($distance -gt $Tolerance) { continue }

    $Bitmap.SetPixel($px, $py, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    $stack.Push((New-Object System.Drawing.Point(($px + 1), $py)))
    $stack.Push((New-Object System.Drawing.Point(($px - 1), $py)))
    $stack.Push((New-Object System.Drawing.Point($px, ($py + 1))))
    $stack.Push((New-Object System.Drawing.Point($px, ($py - 1))))
  }
}

New-Item -ItemType Directory -Force -Path $PublicRoot | Out-Null

foreach ($asset in $assets) {
  $sourcePath = Join-Path $SourceRoot $asset.Source
  if (-not (Test-Path $sourcePath)) {
    throw "Sumber tidak ditemukan: $sourcePath"
  }

  $resolved = (Resolve-Path $sourcePath).Path
  $image = [System.Drawing.Image]::FromFile($resolved)
  $sheet = New-Object System.Drawing.Bitmap(($cellWidth * 4), ($cellHeight * 4))
  $sheetGraphics = [System.Drawing.Graphics]::FromImage($sheet)
  $sheetGraphics.Clear([System.Drawing.Color]::Transparent)

  for ($row = 0; $row -lt 4; $row++) {
    for ($col = 0; $col -lt 4; $col++) {
      $cell = New-Object System.Drawing.Bitmap($cellWidth, $cellHeight)
      $cellGraphics = [System.Drawing.Graphics]::FromImage($cell)
      $sourceRect = New-Object System.Drawing.Rectangle($columns[$col], $rows[$row], $cellWidth, $cellHeight)
      $destRect = New-Object System.Drawing.Rectangle(0, 0, $cellWidth, $cellHeight)
      $cellGraphics.DrawImage($image, $destRect, $sourceRect, [System.Drawing.GraphicsUnit]::Pixel)
      $cellGraphics.Dispose()

      Remove-PanelBackground -Bitmap $cell -Tolerance $tolerance
      $sheetGraphics.DrawImage($cell, ($col * $cellWidth), ($row * $cellHeight))
      $cell.Dispose()
    }
  }

  $sheetGraphics.Dispose()

  # Bersihkan sisa border panel di tepi sheet.
  $border = 3
  $transparent = [System.Drawing.Color]::FromArgb(0, 0, 0, 0)
  for ($x = 0; $x -lt $sheet.Width; $x++) {
    for ($b = 0; $b -lt $border; $b++) {
      $sheet.SetPixel($x, $b, $transparent)
      $sheet.SetPixel($x, ($sheet.Height - 1 - $b), $transparent)
    }
  }
  for ($y = 0; $y -lt $sheet.Height; $y++) {
    for ($b = 0; $b -lt $border; $b++) {
      $sheet.SetPixel($b, $y, $transparent)
      $sheet.SetPixel(($sheet.Width - 1 - $b), $y, $transparent)
    }
  }

  # Hapus baris border panel yang membentang penuh di dekat dasar sheet.
  $lineThreshold = [int]($sheet.Width * 0.6)
  for ($y = [Math]::Max(0, $sheet.Height - 60); $y -lt $sheet.Height; $y++) {
    $opaque = 0
    for ($x = 0; $x -lt $sheet.Width; $x++) {
      if ($sheet.GetPixel($x, $y).A -gt 0) { $opaque++ }
    }
    if ($opaque -gt $lineThreshold) {
      for ($x = 0; $x -lt $sheet.Width; $x++) {
        $sheet.SetPixel($x, $y, $transparent)
      }
    }
  }

  # Hapus baris border putus-putus yang terpisah dari kaki sprite.
  $gap = 0
  for ($y = $sheet.Height - 1; $y -ge [Math]::Max(0, $sheet.Height - 60); $y--) {
    $opaque = 0
    for ($x = 0; $x -lt $sheet.Width; $x++) {
      if ($sheet.GetPixel($x, $y).A -gt 0) { $opaque++ }
    }
    if ($opaque -eq 0) {
      $gap++
      continue
    }
    if ($gap -ge 2 -and $opaque -ge 80) {
      for ($x = 0; $x -lt $sheet.Width; $x++) {
        $sheet.SetPixel($x, $y, $transparent)
      }
    }
    $gap = 0
  }

  $sheetPath = Join-Path $PublicRoot "$($asset.Slug)-sprite-sheet.png"
  $sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $sheet.Dispose()
  $image.Dispose()
  Write-Output "sprite -> $sheetPath"
}

Write-Output "Selesai: $($assets.Count) sprite sheet."
