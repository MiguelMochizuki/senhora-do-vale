#!/usr/bin/env bash
# Builds the private game in build/, one folder per system with its installer.
#   bash tools/export.sh [windows] [linux] [macos]    default: windows linux
#   PACK=1 also leaves a zip of each, named with the version, in build/release/
# Needs the official export templates of the same Godot version. The results
# are a gift: never publish them.
set -u
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
fail() { echo "failed: $1"; grep ERROR build/export.txt; exit 1; }

mkdir -p build
"$GODOT" --headless --import > build/export.txt 2>&1 || fail import
[ $# -gt 0 ] || set -- windows linux
for system in "$@"; do
  folder="build/$system"; file="$folder"
  case "$system" in
    windows) preset=Windows; file="$folder/Senhora do Vale.exe"; extra=(tools/install/install.ps1 tools/install/Instalar.cmd) ;;
    linux) preset=Linux; file="$folder/senhora_do_vale.x86_64"; extra=(tools/install/install.sh) ;;
    macos) preset=macOS; file="build/macos.zip"; extra=(tools/install/install.sh) ;;
    *) fail "unknown system $system" ;;
  esac
  mkdir -p "$folder"
  # An older file left there must not pass for the new one.
  touch build/started
  "$GODOT" --headless --export-release "$preset" "$file" > build/export.txt 2>&1
  if [ ! -s "$file" ] || [ "$file" -ot build/started ]; then fail "$file"; fi
  if [ "$system" = macos ]; then unzip -qo "$file" -d "$folder" || fail "$file"; fi
  "$GODOT" --headless --script tools/licenses.gd -- "$PWD/$folder/LICENCAS.txt" > /dev/null || fail licences
  cp "${extra[@]}" "$folder/"
  if [ "${PACK:-}" = 1 ]; then
    mkdir -p build/release
    pack="$PWD/build/release/senhora-do-vale-$version-$system.zip"
    (cd "$folder" && zip -qryFS "$pack" .) || fail "$pack"
  fi
  ls -lh "$folder"
done
