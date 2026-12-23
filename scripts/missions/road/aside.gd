extends RefCounted
## What the road offers away from the story, in a few minutes and free to
## ignore: signs to read at the inn before the broken men strike, and a cart
## to defend on the King's Road. road.gd owns the stage; this decides what is
## there, what has been done and what it changes.

const Actor = preload("res://scripts/characters/actor.gd")
## The signs around the inn. Each one rules out a place or gives one away.
const CLUES := {
	"forca": {"label": "Olhar a forca", "title": "A forca", "at": Vector3(-5, 0, 2),
		"text": "A corda é nova. Daqui a estrada aparece inteira, e está vazia até a curva."},
	"rastros": {"label": "Olhar os rastros", "title": "Os rastros", "at": Vector3(-5.5, 0, -7),
		"text": "Botas remendadas, muitas. Vão para o campo queimado. Nenhuma volta."},
	"degrau": {"label": "Olhar o degrau", "title": "O degrau", "at": Vector3(2.3, 0, -15.6),
		"text": "Lama seca, com marcas de tamancos pequenos. Homem nenhum entrou aqui hoje."}}
const RIGHT := "No campo queimado"
const PLACES := ["Dentro da estalagem", RIGHT, "Na curva da estrada"]
const RIDDLE := "O campo queimado"
const CART := "Defender a carroça"
## Fights off the story, as FIGHTS in road.gd, with the way to "leave" a lost
## one and the way "back" from a won one.
const FIGHTS := {
	"carroca": {"title": "A carroça tombada", "foe": "Desertor", "role": "Desertor", "land": "estrada",
		"intro": "Desertores, em volta de uma carroça e de uma mulher sozinha.", "lost": "Desarmada. Eles voltam a revirar os sacos.",
		"won": "Os homens somem entre os pinheiros. A mulher promete não ter visto senhora nenhuma nesta estrada.",
		"leave": "Deixar a carroça", "back": "Voltar à estrada"}}
const CART_AT := Vector3(5.6, 0, -13)

var world: Dictionary
var r: Dictionary


## Attaches to the road's part of a save; older ones have no asides yet.
func bind(data: Dictionary) -> void:
	world = data
	r = data.road
	if not r.has("asides"):
		r["asides"] = {}


## What came of [param id]: "" while open.
func outcome(id: String) -> String:
	return r.asides.get(id, "")


func read_clues() -> Array:
	return r.asides.get("sinais", [])


## Whether the signs matter here: only while the broken men still wait.
func riddle_open(danger: String) -> bool:
	return r.stop == "estalagem" and danger == "salteadores" and outcome("campo") == ""


func cart_open() -> bool:
	return r.stop == "estrada" and outcome("carroca") == ""


## Where she can act, as {label: position}.
func places(danger: String) -> Dictionary:
	var found := {}
	if riddle_open(danger):
		for id: String in CLUES:
			if id not in read_clues():
				found[CLUES[id].label] = CLUES[id].at
	if cart_open():
		found[CART] = CART_AT + Vector3(-1.6, 0, 0.6)
	return found


## What using a place answers: {fight} to begin, or a page with {title, text}
## and, when it asks something, its answers.
func use(label: String) -> Dictionary:
	if label == CART:
		return {"fight": "carroca"}
	for id: String in CLUES:
		if CLUES[id].label == label:
			if id not in read_clues():
				r.asides["sinais"] = read_clues() + [id]
			if read_clues().size() < CLUES.size():
				return {"title": CLUES[id].title, "text": CLUES[id].text}
			return {"title": RIDDLE, "text": CLUES[id].text + "\n\nHá homens escondidos por perto. Onde eles esperam?", "answers": PLACES}
	return {}


## Takes her guess, once.
func answer(place: String) -> Dictionary:
	r.asides["campo"] = "certo" if place == RIGHT else "errado"
	if place == RIGHT:
		return {"title": RIDDLE, "text": "Ela dá a volta no campo e chega por trás. Um deles larga a arma e corre antes de começar."}
	return {"title": RIDDLE, "text": "Nada se mexe ali. Atrás dela, o campo queimado estala."}


## How many of the broken men still stand and fight.
func fewer(count: int, danger: String) -> int:
	return maxi(1, count - 1) if danger == "salteadores" and outcome("campo") == "certo" else count


## A fight was won. Whoever owns the cart will not have seen a lady here.
func won(id: String) -> void:
	if id == "carroca":
		r.asides[id] = "salva"
		world["olhos_bolton"] = maxi(0, int(world.get("olhos_bolton", 0)) - 1)


## She rode on from a fight she might have won.
func left(id: String) -> void:
	r.asides[id] = "deixada"


## What the diary keeps of all this.
func notes() -> Array:
	var told := {"campo": {"certo": "Li os sinais da estalagem: eles esperavam no campo queimado."},
		"carroca": {"salva": "Uma carroceira na Estrada do Rei não me viu passar.", "deixada": "Deixei uma mulher sozinha com os desertores."}}
	var found := []
	for id: String in told:
		if told[id].has(outcome(id)):
			found.append(told[id][outcome(id)])
	return found


## Puts on stage what belongs to this stop. [param fighting] leaves the men
## out: they are already in the fight.
func dress(stage: Node3D, land: Node3D, danger: String, fighting: bool) -> void:
	if r.stop == "estalagem" and danger == "salteadores":
		for i in 14:
			var at: Vector3 = CLUES.rastros.at + Vector3(-0.42 * i + 1.2, 0.03, 0.35 * sin(i * 2.1) - 0.1 * i)
			land.box(at, Vector3(0.3, 0.03, 0.13), "1f1712", false, Vector3(0, 0.25, 0))
	if r.stop != "estrada" or outcome("carroca") == "deixada":
		return
	_cart(land)
	var owner_of := Actor.new("Ajudante")
	owner_of.name = "Carroceira"
	stage.add_child(owner_of)
	owner_of.position = CART_AT + Vector3(0.3, 0, 1.7)
	owner_of.rotation.y = -PI / 2
	if cart_open() and not fighting:
		for i in 2:
			var man := Actor.new("Desertor")
			man.name = "Desertor%d" % i
			stage.add_child(man)
			man.position = CART_AT + [Vector3(-1.5, 0, 1.6), Vector3(-0.9, 0, 3.0)][i]
			man.look_at_from_position(man.position, Vector3(owner_of.position.x, man.position.y, owner_of.position.z), Vector3.UP, true)


## A cart on its side, one wheel in the air, its sacks in the snow.
func _cart(land: Node3D) -> void:
	land.box(CART_AT + Vector3(0, 0.75, 0), Vector3(0.16, 1.5, 2.6), "5f4631", true)
	for z in [-1.2, 1.2]:
		land.box(CART_AT + Vector3(0.45, 0.75, z), Vector3(0.9, 1.4, 0.1), "6d5139", true)
	land.box(CART_AT + Vector3(0.45, 0.08, 0), Vector3(0.9, 0.12, 2.5), "54402d")
	for z in [-0.8, 0.8]:
		var wheel := CylinderMesh.new()
		wheel.top_radius = 0.5
		wheel.bottom_radius = 0.5
		wheel.height = 1.0
		for ring: Array in [[1.0, 0.09, "3d2d20"], [0.72, 0.1, "7b6045"], [0.22, 0.16, "3d2d20"]]:
			land.piece(wheel, CART_AT + Vector3(-0.16, 1.0, z), Vector3(ring[0], ring[1], ring[0]), ring[2], false, Vector3(0, 0, PI / 2))
	for at: Vector3 in [Vector3(1.4, 0.2, -0.6), Vector3(1.7, 0.2, 0.3), Vector3(1.2, 0.2, 0.9)]:
		land.ball(CART_AT + at, Vector3(0.6, 0.42, 0.45), "a08d6c")
