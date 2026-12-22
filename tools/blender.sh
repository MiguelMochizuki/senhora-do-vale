# Rebuilds Eleonora's modular pieces, up to five at a time.
#   bash tools/blender.sh hair vale rede     (hairstyles; see STYLES in hairstyles.py)
#   bash tools/blender.sh dress corte luto   (dresses; see OUTFITS in wardrobe.py)
# Reports go to build/blender/. Set BLENDER to use another installation.
export BLENDER="${BLENDER:-C:/Program Files/Blender Foundation/Blender 5.3/blender.exe}"
case "$1" in
  hair) export SCRIPT=tools/portrait.py STYLE=--style ;;
  dress) export SCRIPT=tools/wardrobe.py STYLE= ;;
  *) echo "usage: bash tools/blender.sh hair|dress ID..."; exit 2 ;;
esac
shift
mkdir -p build/blender
printf '%s\n' "$@" | xargs -P 5 -I{} sh -c '"$BLENDER" --background --factory-startup --python-exit-code 1 --python $SCRIPT -- $STYLE {} > build/blender/{}.txt 2>&1 || { echo "failed: {}"; grep -A12 Traceback build/blender/{}.txt; exit 1; }'
