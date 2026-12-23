# Installs or updates the game for this person only, with shortcuts on the
# desktop and in the Start menu. Goes along with the game in the Windows
# package, opened by Instalar.cmd. Deletes nothing, and never touches the
# saved games. -Place and -Links choose other folders.
param(
    [string]$Place = (Join-Path $env:LOCALAPPDATA 'Programs\Senhora do Vale'),
    [string[]]$Links = @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))
)
$ErrorActionPreference = 'Stop'
$name = 'Senhora do Vale'
$files = "$name.exe", 'LICENCAS.txt'

foreach ($file in $files) {
    if (-not (Test-Path (Join-Path $PSScriptRoot $file))) { throw "Falta $file ao lado deste arquivo." }
}
New-Item -ItemType Directory -Force $Place | Out-Null
foreach ($file in $files) { Copy-Item (Join-Path $PSScriptRoot $file) $Place -Force }
$shell = New-Object -ComObject WScript.Shell
foreach ($folder in $Links) {
    $shortcut = $shell.CreateShortcut((Join-Path $folder "$name.lnk"))
    $shortcut.TargetPath = Join-Path $Place "$name.exe"
    $shortcut.WorkingDirectory = $Place
    $shortcut.Save()
}
Write-Output "Instalado em $Place"
