extends RefCounted
## The clock and her nights. Each chapter opens only after she sleeps, and she
## may sleep only from nine in the evening. Between places of a journey she may
## stay awake instead. Tiredness goes from 0 to WORST and is felt in every
## mission through the functions under "what it costs".
##
## Kept in the save as "noites"; a save from before begins on the day its
## chapter begins.

const WAKE := 7.0
const EVENING := 21.0
## Hours she passes awake: nine, midnight, three, daylight.
const VIGIL := [21.0, 24.0, 27.0, 31.0]
const WORST := 3
## First and last hour of an ordinary day in the world.
const DAY := Vector2(7.0, 18.5)
const NAMES := ["Descansada", "Cansada", "Exausta", "No limite"]

## Nights spent before the next place, by where she lies down. The road takes
## two weeks; Winterfell, the six days Roose counts; the Wall is four days
## from the salt.
const LENGTHS := {
	"portao": 1,
	"estrada_portoes": 1, "estrada_montanhas": 3, "estrada_estalagem": 2, "estrada_corvo": 1, "estrada_gemeas": 3,
	"estrada_gargalo": 3, "estrada_fosso": 3, "estrada_estrada": 2,
	"norte_solar": 1, "norte_canil": 1, "norte_cozinha": 2, "norte_bosque": 2, "norte_saida": 1,
	"muralha_latidos": 0, "muralha_fogueira": 1, "muralha_trilha": 0, "muralha_segredo": 3, "muralha_sal": 3, "muralha_norte": 0, "muralha_toupeira": 1,
	"castelo": 1,
}
const WINTER_BEDS := ["norte_solar", "norte_canil", "norte_cozinha", "norte_bosque", "norte_saida"]
const TOTAL := 31
## The day on which each part of a save begins.
const FIRST_DAY := {"road": 2, "winter": 16, "wall": 23, "castle": 31}


## Her nights in [param state], created if missing.
static func of(state: Dictionary) -> Dictionary:
	if not state.has("noites"):
		var day := 1
		for id: String in FIRST_DAY:
			if state.has(id):
				day = FIRST_DAY[id]
		state["noites"] = {"dia": day, "hora": WAKE, "cansaco": 0, "dormidas": 0, "em_claro": 0, "sonhos": 0}
	return state.noites


static func tired(state: Dictionary) -> int:
	return int(of(state).cansaco)


## How many nights pass at [param bed].
static func length(state: Dictionary, bed: String) -> int:
	# Lothor's raven splits the two nights after the inn.
	if bed == "estrada_estalagem" and state.get("lothor_na_escolta", false):
		return 1
	# Alone, she rides the whole way at once.
	if bed == "muralha_latidos" and state.get("theon_final", "") == "ficou":
		return 7
	return LENGTHS.get(bed, 0)


# --- the clock ------------------------------------------------------------


## A minute for each second she walks, within the hours [param span] of the
## place. The light of a place never changes, so its clock waits for her.
static func pass_time(state: Dictionary, seconds: float, span: Vector2) -> void:
	var night := of(state)
	night.hora = clampf(float(night.hora) + seconds / 60.0, span.x, span.y)


static func dusk(state: Dictionary) -> void:
	of(state).hora = maxf(EVENING, float(of(state).hora))


static func may_sleep(state: Dictionary) -> bool:
	return float(of(state).hora) >= EVENING


static func clock(state: Dictionary) -> String:
	var minutes := int(float(of(state).hora) * 60.0)
	return "%02d:%02d" % [minutes / 60 % 24, minutes % 60]


static func caption(state: Dictionary) -> String:
	return "Dia %d   •   %s\n%s" % [int(of(state).dia), clock(state), NAMES[tired(state)]]


# --- the night ------------------------------------------------------------


## The next hour of a sleepless night.
static func stay_up(state: Dictionary) -> void:
	for hour: float in VIGIL:
		if hour > float(of(state).hora):
			of(state).hora = hour
			return


## At her limit the body decides.
static func may_stay_up(state: Dictionary) -> bool:
	return tired(state) < WORST


## Sleeps until morning. Before midnight she rests; at midnight, only a
## little; at three it is too late to rest.
static func sleep(state: Dictionary, count: int) -> void:
	var night := of(state)
	var worn := tired(state)
	if float(night.hora) < VIGIL[1]:
		worn = 0
	elif float(night.hora) < VIGIL[2]:
		worn -= 1
	else:
		worn += 1
	night.dormidas = int(night.dormidas) + count
	_wake(night, worn, count)


## The nights of this bed without sleep.
static func vigil(state: Dictionary, count: int) -> void:
	var night := of(state)
	night.em_claro = int(night.em_claro) + count
	_wake(night, tired(state) + (1 if count == 1 else 2), count)


static func _wake(night: Dictionary, worn: int, count: int) -> void:
	night.cansaco = clampi(worn, 0, WORST)
	night.dia = int(night.dia) + count
	night.hora = WAKE


# --- what it costs --------------------------------------------------------


## Points won by patience, such as Theon's Nome: fewer, never none.
static func gain(state: Dictionary, points: int) -> int:
	return maxi(1, points - tired(state)) if points > 0 else points


## Composure she brings to a table or to Jon's desk.
static func poise(state: Dictionary) -> int:
	return -5 * tired(state)


## Her breath when a fight begins.
static func breath(state: Dictionary) -> float:
	return 100.0 - 20.0 * tired(state)


## How much faster whoever sees her grows suspicious.
static func notice(state: Dictionary) -> float:
	return 1.0 + 0.15 * tired(state)


## Metres of a head start lost.
static func delay(state: Dictionary) -> float:
	return 2.0 * tired(state)


# --- saved games ----------------------------------------------------------


static func valid(data: Dictionary) -> bool:
	if not data.has("noites"):
		return true
	var night: Variant = data.noites
	if not night is Dictionary:
		return false
	for field: String in ["dia", "hora", "cansaco", "dormidas", "em_claro", "sonhos"]:
		if typeof(night.get(field)) not in [TYPE_FLOAT, TYPE_INT] or night[field] < 0:
			return false
	return night.cansaco <= WORST and night.dia >= 1 and night.hora <= VIGIL.back()
