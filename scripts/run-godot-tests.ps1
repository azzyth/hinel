param(
  [string]$GodotBin = ""
)

$ErrorActionPreference = "Stop"

if (-not $GodotBin) {
  $cmd = Get-Command godot_console, godot -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
  if ($cmd) {
    $GodotBin = $cmd
  } else {
    $GodotBin = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine*" -Recurse -Filter "*console.exe" -ErrorAction SilentlyContinue |
      Select-Object -First 1 -ExpandProperty FullName
  }
}

if (-not $GodotBin -or -not (Test-Path $GodotBin)) {
  throw "Godot 4 console binary not found."
}

Write-Output "=== Godot 4.8 Import ==="
& $GodotBin --headless --path godot --import
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== Static Project Check ==="
python "$PSScriptRoot\..\.agents\skills\godot-nodes-scenes\scripts\check_godot_project.py" godot
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== GDScript Compile Check ==="
& $GodotBin --headless --path godot --script "$PSScriptRoot\..\.agents\skills\godot-gdscript\assets\check_scripts_compile.gd"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== Shader Compile Check ==="
& $GodotBin --headless --path godot --script res://tests/compile_shaders.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== 3D Scene Check ==="
& $GodotBin --headless --path godot --script "$PSScriptRoot\..\.agents\skills\godot-3d-essentials\assets\check_3d_scene.gd" -- res://main.tscn
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== Content Validator ==="
& $GodotBin --headless --path godot --script res://content/content_validator.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== Headless Unit Tests ==="
& $GodotBin --headless --path godot --script res://tests/run_tests.gd
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "=== End-to-End Runtime Integration ==="
& $GodotBin --headless --path godot --scene res://tests/integration_runner.tscn
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Output "ALL HINEL v1.31 GODOT GATES PASSED!"
