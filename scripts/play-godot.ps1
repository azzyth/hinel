param(
  [string]$GodotBin = ""
)

$ErrorActionPreference = "Stop"

if (-not $GodotBin) {
  $cmd = Get-Command godot, godot_console -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
  if ($cmd) {
    $GodotBin = $cmd
  } else {
    $GodotBin = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine*" -Recurse -Filter "Godot_*win64.exe" -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -notmatch 'console' } |
      Select-Object -First 1 -ExpandProperty FullName
  }
}

if (-not $GodotBin -or -not (Test-Path $GodotBin)) {
  throw "Godot 4 binary not found. Install via: winget install GodotEngine.GodotEngine"
}

Write-Output "Launching HINEL v1.40 with $GodotBin ..."
& $GodotBin --path godot
