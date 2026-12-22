# Builds the private executables in build/windows and build/linux.
#   bash tools/export.sh
# Needs the official export templates of the same Godot version. The results
# are a gift: never publish or upload them.
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
"$GODOT" --headless --import > /dev/null 2>&1 || { echo "failed: import"; exit 1; }
for target in "Windows|build/windows/A Senhora do Vale.exe" "Linux|build/linux/a_senhora_do_vale.x86_64"; do
  file="${target#*|}"
  mkdir -p "$(dirname "$file")"; rm -f "$file"
  "$GODOT" --headless --export-release "${target%%|*}" "$file" > build/export.txt 2>&1
  [ -s "$file" ] || { echo "failed: $file"; grep ERROR build/export.txt; exit 1; }
  "$GODOT" --headless --script tools/licenses.gd -- "$PWD/$(dirname "$file")/LICENCAS.txt" > /dev/null || { echo "failed: licences"; exit 1; }
  ls -lh "$file"
done
