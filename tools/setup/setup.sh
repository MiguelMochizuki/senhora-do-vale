#!/usr/bin/env bash
# Prepares a Linux or macOS computer to work on the game: fetches the official
# Godot into .godot-engine/, checks its sum and imports the project.
#   bash tools/setup/setup.sh [--templates]
# --templates also fetches the export templates (1.3 GB), to build the game.
# Prints the path of the editor in its last line. Deletes nothing.
set -euo pipefail
cd "$(dirname "$0")/../.."
version=4.8
base="https://github.com/godotengine/godot/releases/download/$version-stable"
place="$PWD/.godot-engine/$version"

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) pack="Godot_v$version-stable_linux.x86_64.zip"; editor="$place/Godot_v$version-stable_linux.x86_64" ;;
  Linux-aarch64) pack="Godot_v$version-stable_linux.arm64.zip"; editor="$place/Godot_v$version-stable_linux.arm64" ;;
  Darwin-arm64) pack="Godot_v$version-stable_macos.arm64.zip"; editor="$place/Godot.app/Contents/MacOS/Godot" ;;
  Darwin-x86_64) pack="Godot_v$version-stable_macos.x86_64.zip"; editor="$place/Godot.app/Contents/MacOS/Godot" ;;
  *) echo "Sistema sem suporte: $(uname -s) $(uname -m)" >&2; exit 1 ;;
esac

# fetch FILE: downloads it into $place and stops if the sum differs.
fetch() {
  local want got
  want=$(awk -v name="$1" '$2 == name { print $1 }' "$place/SHA512-SUMS.txt")
  curl -fL --retry 3 --no-progress-meter -o "$place/$1" "$base/$1"
  if command -v sha512sum > /dev/null; then got=$(sha512sum "$place/$1"); else got=$(shasum -a 512 "$place/$1"); fi
  if [ -z "$want" ] || [ "$want" != "${got%% *}" ]; then
    echo "A soma de $1 não confere. Nada foi instalado." >&2; exit 1
  fi
}

mkdir -p "$place"
[ -s "$place/SHA512-SUMS.txt" ] || curl -fsSL --retry 3 -o "$place/SHA512-SUMS.txt" "$base/SHA512-SUMS.txt"
if [ ! -x "$editor" ]; then
  fetch "$pack"
  unzip -qo "$place/$pack" -d "$place"
  chmod +x "$editor"
fi

if [ "${1:-}" = --templates ]; then
  if [ "$(uname -s)" = Darwin ]; then
    templates="$HOME/Library/Application Support/Godot/export_templates/$version.stable"
  else
    templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version.stable"
  fi
  if [ ! -s "$templates/version.txt" ]; then
    fetch "Godot_v$version-stable_export_templates.tpz"
    mkdir -p "$templates"
    unzip -qjo "$place/Godot_v$version-stable_export_templates.tpz" 'templates/version.txt' \
      'templates/linux_release.x86_64' 'templates/windows_release_x86_64*' 'templates/macos*' -d "$templates"
  fi
fi

"$editor" --headless --import > "$place/import.txt" 2>&1 || { tail -20 "$place/import.txt" >&2; exit 1; }
echo "Pronto. Para jogar: \"$editor\" --path ."
echo "$editor"
