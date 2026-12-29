param(
  [string]$PublicRoot = "public/assets",
  [string]$GodotAssetsRoot = "godot/assets"
)

$ErrorActionPreference = "Stop"

$mappings = @(
  @{ Src = (Join-Path $PublicRoot "sprites");          Dst = (Join-Path $GodotAssetsRoot "sprites") },
  @{ Src = (Join-Path $PublicRoot "characters");       Dst = (Join-Path $GodotAssetsRoot "portraits") },
  @{ Src = (Join-Path $PublicRoot "character-sheets"); Dst = (Join-Path $GodotAssetsRoot "sheets") }
)

foreach ($m in $mappings) {
  if (-not (Test-Path $m.Src)) {
    throw "Source assets missing: $($m.Src)"
  }
  New-Item -ItemType Directory -Force -Path $m.Dst | Out-Null
  Copy-Item -Path (Join-Path $m.Src "*.png") -Destination $m.Dst -Force
  $count = (Get-ChildItem -Path $m.Dst -Filter "*.png").Count
  Write-Output "Synced $count PNGs -> $($m.Dst)"
}

Write-Output "Godot asset sync complete."
