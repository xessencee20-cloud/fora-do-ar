class_name Elenco
extends RefCounted
## Os 7 amigos. "cadeira" muda só o desenho e a animação: as regras de Jogador.gd são as mesmas para todos.

const LISTA := [
	{"id": "buiu", "nome": "Buiu", "altura": 1.62, "cadeira": false, "cor": Color("f2b632")},
	{"id": "windust", "nome": "Windust", "altura": 1.62, "cadeira": false, "cor": Color("4aa3ff")},
	{"id": "essency", "nome": "Essency", "altura": 1.52, "cadeira": true, "cor": Color("37d6c0")},
	{"id": "juju", "nome": "Juju", "altura": 1.62, "cadeira": false, "cor": Color("ff6fa5")},
	{"id": "nynxy", "nome": "Nynxy", "altura": 1.62, "cadeira": false, "cor": Color("b184ff")},
	{"id": "remix", "nome": "Remix", "altura": 1.62, "cadeira": false, "cor": Color("7ddb5a")},
	{"id": "fainho", "nome": "Fainho", "altura": 1.62, "cadeira": false, "cor": Color("ff8a4a")},
]


static func achar(id: String) -> Dictionary:
	for p in LISTA:
		if p["id"] == id:
			return p
	return LISTA[0]
