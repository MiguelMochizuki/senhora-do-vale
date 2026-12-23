# Runs every test, five at a time (JOBS), each with a profile of its own so that
# nobody's saved games are touched. From five to eight minutes.
#   bash tests/run_all.sh
# Reports go to build/tests/. Set GODOT to use another executable.
cd "$(dirname "$0")/.."
export GODOT="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
export OUT="$PWD/build/tests"
rm -rf "$OUT"; mkdir -p "$OUT"; rm -f build/castelo_partida_*.json

# one NAME FPS SCRIPT [ARGS]: names sharing what comes before + share a profile.
one() {
  local name=$1 fps=$2 script=$3 pace="" started=$SECONDS code; shift 3
  export APPDATA="$OUT/${name%%+*}" XDG_DATA_HOME="$OUT/${name%%+*}"; mkdir -p "$APPDATA"
  [ "$fps" != 0 ] && pace="--fixed-fps $fps"
  timeout "${LIMIT:-400}" "$GODOT" --headless $pace --script "tests/$script.gd" -- "$@" > "$OUT/$name.txt" 2>&1; code=$?
  echo "$name | saída $code | $((SECONDS-started)) s"
  grep -E "FALHA|SCRIPT ERROR" "$OUT/$name.txt" | sort | uniq -c | head -8
  [ $code = 0 ] || echo "$name" >> "$OUT/falhas"
}
export -f one

# The game reads the copies that Godot imports of the models.
"$GODOT" --headless --import > "$OUT/importar.txt" 2>&1 || { echo "FALHOU: importação"; exit 1; }

# The Eyrie walk is sensitive to a busy machine: alone, first.
one vale 60 game_test; one vale+ler 0 game_test --read
{
  for i in 0 1 2 3 4 5 6 7 8 9; do echo "one castelo-partida$i 60 castle_test --partida=$i"; done
  for i in 1 2 3 4 5 6 7; do echo "one castelo$i 60 castle_test --viagem=$i"; done
  for i in 0 1 2 3 4; do echo "one muro$i 60 wall_test --viagem=$i"; done
  for i in 1 2 3; do echo "one estrada$i 60 road_test --viagem=$i"; done
  echo "one guarda-roupa 0 wardrobe_test"
  echo "one rotina-norte 60 winter_routine"
  echo "one fluxo 60 winter_flow; one fluxo+ler 60 winter_flow --read"
  echo "one aceite 60 acceptance; one aceite+ler 60 acceptance --read"
  echo "one luta 60 melee_test"
  echo "one luta-cuidadosa 60 melee_test --style=cuidadosa"
  echo "one luta-afobada 60 melee_test --style=afobada"
  echo "one paralelas 60 aside_test"
  echo "one duelo 0 duel_test; one contrato 0 mission_test; one controles 60 controls_test; one passos 60 steps_test"
  echo "one noites 0 night_test"
  echo "one cena 60 stage_test"
  for i in vale estrada norte muro castelo; do echo "one presenca-$i 60 presence_test --parte=$i"; done
  echo "one rosto 0 face_test"
  echo "one leitura 0 reader_test"
  echo "one atelie 0 face_room_test; one atelie+ler 0 face_room_test --read"
  echo "one movimento 30 motion"
  echo "one rig 30 rig_test"
  echo "one rotina 0 routine_test; one partidas 0 library_test; one lembrancas 0 memory_test"
  echo "one guardas 60 guard_test; one circulos 60 marker_test; one winterfell 60 winter_test; one caminhada 60 winter_walk"
} | xargs -P "${JOBS:-5}" -d '\n' -I{} bash -c "{}"
one castelo-soma 60 castle_test --soma

if [ -s "$OUT/falhas" ]; then echo "FALHOU: $(tr '\n' ' ' < "$OUT/falhas")"; exit 1; fi
echo "Tudo passou em $SECONDS s"
