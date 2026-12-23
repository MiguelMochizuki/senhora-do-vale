extends RefCounted
## Mission 1 seen from the saved data: what she holds against Mindinho, what
## to do next and how the journey is described.

const LEVERS := ["royce", "carta", "prova_marillion"]


## Whether she has found anything to change Mindinho's mind.
static func lever(state: Dictionary) -> bool:
	for flag: String in LEVERS:
		if state.get(flag, false):
			return true
	return false


## What to do next in the Eyrie.
static func objective(state: Dictionary) -> String:
	match state.result:
		"recusa":
			if lever(state):
				return "Volte a Mindinho com o que encontrei, ou fuja pelo sul."
			return "Busque uma alavanca: Royce a oeste, o baú no meu quarto, as celas a leste. Ou fuja pelo sul."
		"plena", "vigiada": return "Despeça-se e escolha a escolta nos Portões da Lua, ao sul."
	return "Fale com Mindinho no aposento ao norte."


## The diary: what she has found so far.
static func notes(state: Dictionary) -> String:
	var lines := [objective(state), summary(state)]
	for flag: String in ["ouviu_corredor", "luva_arqueira", "carta", "prova_marillion", "royce", "cobertor_robin"]:
		if state.get(flag, false):
			lines.append({"ouviu_corredor": "Lembro do corredor.", "luva_arqueira": "A luva de arqueira, para a mão esquerda.",
				"carta": "A carta de meu pai, com a cera inteira.", "prova_marillion": "Uma moeda nova das celas do céu.",
				"royce": "Royce fará a pergunta no conselho.", "cobertor_robin": "O cobertor de Robin, dobrado muito mal."}[flag])
	return "\n".join(lines)


static func summary(data: Dictionary) -> String:
	return "O Tordo   •   %s\nEscolta   •   %s\nRelatórios   •   %s" % [data.result if data.result else "Em andamento", ", ".join(data.escort) if data.escort else "Sem companhia", "Sim" if data.reports else "Não"]


static func stage(data: Dictionary) -> String:
	if data.departed:
		return "Partida do Vale"
	return "O Tordo • " + str(data.result) if data.result else "Ninho da Águia"
