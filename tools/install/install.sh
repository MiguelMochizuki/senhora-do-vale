#!/usr/bin/env bash
# Installs or updates the game for this person only, with an entry among the
# programs. Goes along with the game in the Linux and macOS packages. Deletes
# nothing, and never touches the saved games.
#   bash install.sh
set -euo pipefail
cd "$(dirname "$0")"
name="Senhora do Vale"

if [ "$(uname -s)" = Darwin ]; then
  [ -d "$name.app" ] || { echo "Falta $name.app ao lado deste arquivo." >&2; exit 1; }
  mkdir -p "$HOME/Applications"
  ditto "$name.app" "$HOME/Applications/$name.app"
  # A private gift has no Apple signature: without this the system refuses it.
  xattr -dr com.apple.quarantine "$HOME/Applications/$name.app" 2> /dev/null || true
  echo "Instalado em $HOME/Applications/$name.app"
  exit
fi

share="${XDG_DATA_HOME:-$HOME/.local/share}"
place="$share/senhora-do-vale"
[ -s senhora_do_vale.x86_64 ] || { echo "Falta senhora_do_vale.x86_64 ao lado deste arquivo." >&2; exit 1; }
mkdir -p "$place" "$share/applications"
install -m 755 senhora_do_vale.x86_64 "$place/"
install -m 644 LICENCAS.txt "$place/"
printf '[Desktop Entry]\nType=Application\nName=%s\nExec="%s"\nCategories=Game;\nTerminal=false\n' \
  "$name" "$place/senhora_do_vale.x86_64" > "$share/applications/senhora-do-vale.desktop"
echo "Instalado em $place"
