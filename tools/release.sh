#!/usr/bin/env bash
# Makes the next release: version.py decides the number, this commits it and
# creates the tag. Pushing the tag builds the game on GitHub.
#   bash tools/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(git branch --show-current)" = main ] || { echo "Só a partir da main." >&2; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Há mudanças sem commit." >&2; exit 1; }
python="$(command -v python3 || command -v python)"
version=$("$python" -X utf8 tools/version.py --apply)
if [ -n "$(git status --porcelain)" ]; then
  git commit -qam "chore(release): $version"
fi
git tag -a "v$version" -m "Senhora do Vale $version"
echo "v$version está pronta. Para lançar: git push origin main v$version"
