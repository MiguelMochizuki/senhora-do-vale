extends RefCounted
## What can be changed on Eleonora's face, within which limits, and what makes
## a face read from disk acceptable. A face is
## {"versao": 1, "forma": {uniform: value}, "expressoes": {feeling: pose}},
## with only what differs from the tables here and in face.gd.

const Face = preload("res://scripts/characters/face.gd")
## The face she has until a player changes it, made in tools/face_room.gd.
const OFFICIAL := "res://data/characters/rosto.json"
## The last face this player made: new journeys begin with it.
const LAST := "user://rosto.json"

## Features: uniform of face.gdshader, name, lowest, highest, as she is.
## The limits are where the face still meets the hair and the neck:
## tests/face_sweep.gd shows both ends of each.
const FEATURES := {
	"Rosto": [
		["face_wide", "Largura do rosto", -0.05, 0.08, 0.0], ["face_long", "Comprimento", -0.05, 0.10, 0.0],
		["jaw_wide", "Largura da mandíbula", -0.16, 0.16, 0.0], ["jaw_curve", "Mandíbula arredondada", -0.10, 0.20, 0.0], ["chin_wide", "Largura do queixo", -0.30, 0.30, 0.0],
		["chin_long", "Altura do queixo", -10.0, 14.0, 0.0], ["chin_out", "Queixo para a frente", -12.0, 13.0, 0.0],
		["cheek_out", "Maçãs do rosto", -11.0, 12.0, 0.0], ["cheek_hollow", "Bochecha mais funda", -12.0, 10.0, 0.0],
		["plump", "Rosto cheio", -1.0, 1.0, 0.0], ["apple", "Bochechas redondas", -0.6, 1.0, 0.0], ["soft_shade", "Traços suaves", 0.0, 1.0, 0.0]
	],
	"Pele e cabelo": [
		["skin_tone", "Tom de pele", null, null, ""], ["hair_tone", "Cor do cabelo", null, null, ""],
		["freckles", "Sardas", 0.0, 1.0, 0.0], ["mole", "Pinta", 0.0, 1.0, 0.0]
	],
	"Olhos": [
		["eye_deep", "Profundidade", -7.0, 12.0, 0.0], ["eye_ball", "Volume do globo", -1.0, 1.0, 0.0], ["eye_size", "Tamanho", 0.82, 1.22, 1.0],
		["eye_tall", "Abertura", 0.62, 1.40, 1.10], ["eye_long", "Comprimento", 0.86, 1.14, 1.0],
		["eye_round", "Mais redondo", -1.0, 1.0, 0.0], ["eye_tilt", "Canto puxado", -6.0, 8.0, 0.0],
		["eye_apart", "Distância entre eles", -6.0, 7.0, 0.0], ["eye_high", "Altura", -11.0, 9.0, 0.0],
		["crease_line", "Dobra da pálpebra", 0.0, 1.0, 1.0], ["crease_high", "Altura da dobra", -3.0, 5.0, 0.0],
		["hood", "Pálpebra caída", 0.0, 1.0, 0.0], ["lash_long", "Cílios", 0.4, 1.7, 1.0],
		["iris_size", "Tamanho da íris", 0.85, 1.35, 1.10], ["iris", "Cor dos olhos", null, null, "698aa1"], ["shadow", "Sombra", null, null, ""]
	],
	"Sobrancelhas": [
		["brow_high", "Altura", -5.0, 7.0, 0.0], ["brow_curve", "Arco", -6.0, 8.0, 0.0],
		["brow_slope", "Inclinação", -8.0, 9.0, 0.0], ["brow_thick", "Grossura", 0.45, 1.50, 1.0],
		["brow_long", "Comprimento", -14.0, 10.0, 0.0], ["brow_apart", "Distância entre elas", -6.0, 8.0, 0.0],
		["brow_dark", "Força", 0.40, 1.0, 1.0], ["brow_dye", "Cor", null, null, "3c1d14"]
	],
	"Nariz": [
		["nose_wide", "Largura", -7.0, 9.0, 0.0], ["nose_long", "Comprimento", -7.0, 7.0, 0.0],
		["nose_out", "Projeção", -9.0, 9.0, 0.0], ["nose_bridge", "Raiz do nariz", -8.0, 11.0, 0.0],
		["nose_hump", "Curva do osso", -6.0, 8.0, 0.0], ["nose_tip", "Ponta redonda", -6.0, 9.0, 0.0],
		["nose_lift", "Ponta para cima", -6.0, 7.0, 0.0]
	],
	"Boca": [
		["mouth_wide", "Largura", -8.0, 9.0, 0.0], ["mouth_high", "Altura", -5.0, 5.0, 0.0],
		["lip_upper", "Lábio de cima", 0.55, 1.45, 1.0], ["lip_lower", "Lábio de baixo", 0.55, 1.40, 1.0],
		["bow_deep", "Arco do cupido", 0.0, 2.6, 1.0], ["lip_heart", "Cheio no meio", -1.0, 1.0, 0.0],
		["mouth_curve", "Cantos", -0.35, 0.40, 0.0], ["lips_out", "Volume", -4.0, 6.0, 0.0], ["lip", "Batom", null, null, ""]
	]
}
## Ready-made shapes of each region, to start from and then adjust. What a
## style does not name goes back to the middle; colours are never touched.
const STYLES := {
	"Rosto": {
		"Oval": {"jaw_wide": -0.04, "chin_wide": -0.06, "cheek_out": 2.0},
		"Redondo": {"face_wide": 0.07, "face_long": -0.05, "jaw_wide": 0.05, "chin_wide": 0.10, "chin_long": -5.0, "cheek_out": 5.0, "cheek_hollow": -4.0, "plump": 0.8, "apple": 0.6},
		"Quadrado": {"face_wide": 0.03, "jaw_wide": 0.15, "chin_wide": 0.24, "chin_out": 3.0, "cheek_hollow": -2.0},
		"Coração": {"face_wide": 0.05, "jaw_wide": -0.11, "chin_wide": -0.22, "chin_long": 2.0, "cheek_out": 5.0, "plump": 0.25, "apple": 0.4},
		"Longo": {"face_wide": -0.03, "face_long": 0.09, "chin_long": 4.0, "cheek_hollow": 3.0},
		"Diamante": {"face_wide": 0.02, "jaw_wide": -0.07, "chin_wide": -0.14, "cheek_out": 11.0, "cheek_hollow": 5.0, "plump": -0.5},
		"Delicado": {"face_wide": -0.02, "face_long": -0.04, "jaw_wide": -0.08, "chin_wide": -0.10, "chin_long": -6.0, "chin_out": -3.0, "soft_shade": 0.5},
		"Forte": {"jaw_wide": 0.10, "chin_wide": 0.12, "chin_long": 5.0, "chin_out": 9.0, "cheek_out": 6.0, "cheek_hollow": 6.0}
	},
	"Olhos": {
		"Amendoados": {"eye_tall": 1.0, "eye_long": 1.08, "eye_round": -0.35, "eye_tilt": 2.5},
		"Redondos": {"eye_tall": 1.34, "eye_long": 0.93, "eye_round": 0.8, "iris_size": 1.20, "crease_high": 1.0},
		"Fundos": {"eye_deep": 10.5, "eye_ball": -0.5, "eye_tall": 1.02, "crease_high": 2.5, "eye_high": -1.0},
		"Salientes": {"eye_deep": -5.0, "eye_ball": 0.9, "eye_size": 1.10, "eye_tall": 1.22, "eye_round": 0.35, "crease_high": 2.0},
		"Pálpebra lisa": {"eye_deep": -3.5, "eye_tall": 0.86, "eye_long": 1.06, "eye_round": -0.2, "eye_tilt": 2.5, "crease_line": 0.0, "lash_long": 0.7},
		"Encapuzados": {"hood": 1.0, "eye_tall": 0.98, "eye_deep": 3.0, "crease_high": -0.5},
		"De gata": {"eye_tilt": 7.0, "eye_tall": 0.94, "eye_long": 1.10, "eye_round": -0.3, "lash_long": 1.5},
		"Caídos": {"eye_tilt": -5.0, "eye_tall": 1.08, "eye_round": 0.3, "hood": 0.35}
	},
	"Sobrancelhas": {
		"Retas": {"brow_curve": -5.0, "brow_slope": -1.0, "brow_thick": 1.10},
		"Arqueadas": {"brow_curve": 6.5, "brow_thick": 0.85, "brow_long": 4.0},
		"Suaves": {"brow_curve": 1.5, "brow_thick": 0.80, "brow_dark": 0.65},
		"Finas": {"brow_curve": 4.0, "brow_thick": 0.48, "brow_high": 1.5},
		"Cheias": {"brow_thick": 1.48, "brow_apart": -2.0},
		"Subindo": {"brow_slope": 8.0, "brow_curve": 1.5, "brow_long": 4.0},
		"Caídas": {"brow_slope": -7.5, "brow_high": 2.0, "brow_thick": 0.95},
		"Curtas": {"brow_long": -13.0, "brow_apart": 2.0, "brow_thick": 1.15, "brow_curve": -1.0}
	},
	"Nariz": {
		"Reto": {"nose_bridge": 5.0, "nose_out": 2.0, "nose_wide": -1.5},
		"Botão": {"nose_long": -5.5, "nose_out": -4.0, "nose_tip": 5.0, "nose_lift": 3.0, "nose_bridge": -3.0},
		"Arrebitado": {"nose_lift": 6.5, "nose_long": -4.0, "nose_hump": -4.5, "nose_out": 1.0, "nose_wide": -2.0},
		"Aquilino": {"nose_hump": 7.5, "nose_bridge": 4.0, "nose_out": 4.0, "nose_lift": -4.5, "nose_long": 3.0},
		"Largo": {"nose_wide": 8.0, "nose_tip": 6.0, "nose_bridge": -4.0, "nose_out": -2.0},
		"Fino": {"nose_wide": -6.0, "nose_tip": -5.0, "nose_bridge": 3.0},
		"Longo": {"nose_long": 6.5, "nose_out": 6.0, "nose_lift": -2.0, "nose_wide": -1.0},
		"Arredondado": {"nose_tip": 8.5, "nose_wide": 3.0, "nose_long": 1.0}
	},
	"Boca": {
		"Coração": {"lip_heart": 0.95, "bow_deep": 2.4, "lip_upper": 1.25, "lip_lower": 1.15, "mouth_wide": -4.0, "lips_out": 2.0},
		"Cheia": {"lip_upper": 1.42, "lip_lower": 1.38, "lips_out": 5.0, "lip_heart": -0.3},
		"Fina": {"lip_upper": 0.60, "lip_lower": 0.62, "lips_out": -3.0},
		"Larga": {"mouth_wide": 8.5, "lip_heart": -0.5, "lip_upper": 0.95},
		"Pequena": {"mouth_wide": -7.5, "lip_upper": 1.10, "lip_lower": 1.15, "lip_heart": 0.3},
		"Arco marcado": {"bow_deep": 2.6, "lip_upper": 1.15, "lip_heart": -0.4},
		"Sorridente": {"mouth_curve": 0.36, "mouth_wide": 3.0, "bow_deep": 0.6},
		"Beicinho": {"mouth_curve": -0.24, "lip_lower": 1.40, "lip_upper": 0.85, "lips_out": 4.0, "lip_heart": 0.4, "mouth_wide": -2.0}
	}
}
## Colours at hand beside the picker. "" is what the dress asks for.
const COLOURS := {
	"skin_tone": ["", "f0cdb4", "d9a98c", "c08a66", "9c6a49", "74492f", "4f3021"],
	"hair_tone": ["", "6e2c18", "8f4322", "3a2016", "1d1412", "9a6a3c", "c9a266"],
	"iris": ["698aa1", "8fa3ad", "5f8f6a", "7a8450", "a07a3c", "6f4a2a", "3a2416", "6d6a9c"],
	"brow_dye": ["3c1d14", "1c1210", "5a3520", "7d4a28", "a8793f", "8a3a1e"],
	"shadow": ["", "a87868", "8a5a50", "b8a3c4", "7d86a8", "c79a6a", "6a4a48"],
	"lip": ["", "a8504a", "bb6862", "94434f", "c98078", "8a2f34", "c26a4e"]
}
## Where each region is grabbed with the mouse, in mm of the face from its
## middle, how close counts, the page it opens, and what the pointer moves:
## outwards and upwards from the front, forwards and upwards from the side.
## A minus sign turns the direction.
const HANDLES := [
	["Olhos", Vector2(50, 5), 24.0, ["eye_apart", "eye_high"], ["-eye_deep", "eye_high"]],
	["Sobrancelhas", Vector2(52, 34), 20.0, ["brow_long", "brow_high"], ["brow_slope", "brow_high"]],
	["Nariz", Vector2(0, -34), 24.0, ["nose_wide", "-nose_long"], ["nose_out", "nose_lift"]],
	["Raiz do nariz", Vector2(0, 0), 16.0, ["eye_apart", "nose_bridge"], ["nose_bridge", "nose_hump"]],
	["Boca", Vector2(0, -80), 30.0, ["mouth_wide", "mouth_high"], ["lips_out", "mouth_high"]],
	["Queixo", Vector2(0, -126), 24.0, ["chin_wide", "-chin_long"], ["chin_out", "-chin_long"]],
	["Mandíbula", Vector2(62, -96), 24.0, ["jaw_wide", "-face_long"], ["jaw_wide", "-face_long"]],
	["Bochecha", Vector2(70, -48), 28.0, ["face_wide", "cheek_out"], ["cheek_out", "-cheek_hollow"]]
]
const PAGE_OF := {"Raiz do nariz": "Nariz", "Queixo": "Rosto", "Mandíbula": "Rosto", "Bochecha": "Rosto"}

## Movements of a feeling: key of NEUTRAL in face.gd, name, lowest, highest.
const MOVEMENTS := {
	"Sobrancelhas": [
		["inner", "Parte de dentro", -9.0, 14.0], ["arch", "Meio", -6.0, 11.0], ["tail", "Ponta de fora", -9.0, 9.0],
		["squeeze", "Franzir", 0.0, 2.0], ["uneven", "Uma mais alta", -8.0, 8.0]
	],
	"Olhos": [
		["open", "Abertura", 0.0, 1.4], ["squint", "Pálpebra de baixo", 0.0, 1.0], ["droop", "Canto caído", 0.0, 1.5],
		["frown_lid", "Pálpebra fechada", 0.0, 1.2], ["look_x", "Olhar para o lado", -9.0, 9.0], ["look_y", "Olhar para cima", -7.0, 6.0],
		["wet", "Lágrimas", 0.0, 1.0]
	],
	"Boca": [
		["smile", "Sorriso", -0.3, 1.3], ["corner", "Cantos", -0.8, 0.5], ["gap", "Abrir", 0.0, 12.0],
		["press", "Apertar", 0.0, 1.0], ["pout", "Bico", 0.0, 1.5], ["round_lips", "Arredondar", 0.0, 1.0],
		["skew", "Um canto mais alto", -0.6, 0.6]
	],
	"Bochechas e queixo": [
		["cheek", "Subir as bochechas", 0.0, 1.5], ["puff", "Encher as bochechas", 0.0, 1.0], ["sneer", "Franzir o nariz", 0.0, 1.2],
		["jaw_side", "Queixo para o lado", -6.0, 6.0], ["blush", "Corar", 0.0, 0.5]
	]
}
const MOODS := {
	"neutral": "Neutra", "feliz": "Alegre", "discreto": "Sorriso discreto", "sorridente": "Sorridente", "surpresa": "Surpresa",
	"triste": "Tristeza", "decepcionada": "Decepcionada", "medo": "Medo", "irritada": "Irritada", "raiva": "Raiva",
	"nojo": "Nojo", "determinada": "Determinada", "desconfiada": "Desconfiada", "terna": "Ternura"
}


## Every feature with the value it has before anyone touches it.
static func plain() -> Dictionary:
	var form := {}
	for group: Array in FEATURES.values():
		for one: Array in group:
			form[one[0]] = one[4]
	return form


## [param form] with [param region] as in [param style]. "" is the middle.
static func styled(form: Dictionary, region: String, style: String) -> Dictionary:
	var result := form.duplicate()
	for one: Array in FEATURES[region]:
		if one[2] != null:
			result[one[0]] = STYLES[region][style].get(one[0], one[4]) if style else one[4]
	return result


## The style [param region] of [param form] has exactly, or "".
static func style_of(form: Dictionary, region: String) -> String:
	for style: String in STYLES[region]:
		var same := styled(form, region, style)
		if FEATURES[region].all(func(one: Array) -> bool: return one[2] == null or is_equal_approx(form[one[0]], same[one[0]])):
			return style
	return ""


## Only what is known and within limits; anything else is left out, so an old
## or damaged file never spoils her face.
static func clean(face: Variant) -> Dictionary:
	var result := {"versao": 1, "forma": {}, "expressoes": {}}
	if not face is Dictionary:
		return result
	var form: Variant = face.get("forma")
	for group: Array in FEATURES.values():
		for one: Array in group:
			var value: Variant = form.get(one[0]) if form is Dictionary else null
			if one[2] == null:
				if value is String and value and Color.html_is_valid(value) and value != one[4]:
					result.forma[one[0]] = value
			elif _number(value):
				value = clampf(value, one[2], one[3])
				if not is_equal_approx(value, one[4]):
					result.forma[one[0]] = value
	var moods: Variant = face.get("expressoes")
	if moods is Dictionary:
		for id: String in Face.POSES:
			if moods.get(id) is Dictionary:
				var pose := _pose(moods[id])
				if not _same(pose, Face.POSES[id]):
					result.expressoes[id] = pose
	return result


static func _number(value: Variant) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and is_finite(value)


static func _pose(given: Dictionary) -> Dictionary:
	var pose := {}
	for group: Array in MOVEMENTS.values():
		for one: Array in group:
			if _number(given.get(one[0])):
				pose[one[0]] = clampf(given[one[0]], one[2], one[3])
	return pose


static func _same(a: Dictionary, b: Dictionary) -> bool:
	for key: String in Face.NEUTRAL:
		if not is_equal_approx(a.get(key, Face.NEUTRAL[key]), b.get(key, Face.NEUTRAL[key])):
			return false
	return true


## A face from a file, or null when there is none to read.
static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var face: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return clean(face) if face is Dictionary else null


static func official() -> Dictionary:
	var face: Variant = read(OFFICIAL)
	return face if face else clean(null)


## Writes beside the file and renames, so a crash keeps the old one.
static func write(face: Dictionary, path: String) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(clean(face), "\t") + "\n")
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK
