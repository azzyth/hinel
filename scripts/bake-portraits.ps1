$ErrorActionPreference = "Stop"

$GodotConsole = "C:\Users\PONGO AMD\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$GodotDir = Join-Path $ProjectRoot "godot"

if (-not (Test-Path $GodotConsole)) {
    throw "Godot 4.8 console binary not found at: $GodotConsole"
}

Write-Host "[1/2] Baking 3D animated expression portrait sprite sheets (7 characters x 6 expressions x 6 frames)..." -ForegroundColor Cyan
& $GodotConsole --path $GodotDir --scene res://tools/bake_3d_portraits.tscn
if ($LASTEXITCODE -ne 0) {
    throw "Portrait bake failed with exit code $LASTEXITCODE"
}

Write-Host "[2/2] Running headless --import so Godot registers fresh portrait PNGs..." -ForegroundColor Cyan
& $GodotConsole --headless --path $GodotDir --import
if ($LASTEXITCODE -ne 0) {
    throw "Godot --import failed with exit code $LASTEXITCODE"
}

Write-Host "Done! Portrait sprite sheets updated in godot/assets/portraits_3d/." -ForegroundColor Green
