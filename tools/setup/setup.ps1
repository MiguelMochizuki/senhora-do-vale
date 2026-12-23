# Prepares a Windows computer to work on the game: fetches the official Godot
# into .godot-engine\, checks its sum and imports the project.
#   powershell -ExecutionPolicy Bypass -File tools\setup\setup.ps1 [-Templates]
# -Templates also fetches the export templates (1.3 GB), to build the game.
# Deletes nothing.
param([switch]$Templates)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$version = '4.8'
$base = "https://github.com/godotengine/godot/releases/download/$version-stable"
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$place = Join-Path $root ".godot-engine\$version"
$editor = Join-Path $place "Godot_v$version-stable_win64_console.exe"
$sums = Join-Path $place 'SHA512-SUMS.txt'

# Downloads a file into $place and stops if the sum differs.
function Save-Checked([string]$name) {
    $file = Join-Path $place $name
    Invoke-WebRequest "$base/$name" -OutFile $file -UseBasicParsing
    $want = Get-Content $sums | Where-Object { ($_ -split '\s+')[1] -eq $name } | ForEach-Object { ($_ -split '\s+')[0] }
    if (-not $want -or (Get-FileHash $file -Algorithm SHA512).Hash -ne $want) {
        throw "A soma de $name nao confere. Nada foi instalado."
    }
    $file
}

New-Item -ItemType Directory -Force $place | Out-Null
if (-not (Test-Path $sums)) { Invoke-WebRequest "$base/SHA512-SUMS.txt" -OutFile $sums -UseBasicParsing }
if (-not (Test-Path $editor)) {
    Expand-Archive (Save-Checked "Godot_v$version-stable_win64.exe.zip") $place -Force
}
if ($Templates) {
    $target = Join-Path $env:APPDATA "Godot\export_templates\$version.stable"
    if (-not (Test-Path (Join-Path $target 'version.txt'))) {
        $pack = Save-Checked "Godot_v$version-stable_export_templates.tpz"
        New-Item -ItemType Directory -Force $target | Out-Null
        tar -xf $pack -C $target --strip-components 1
    }
}
& $editor --headless --path $root --import | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'A importacao do projeto falhou.' }
Write-Output 'Pronto. Para jogar, abra Jogar.cmd.'
