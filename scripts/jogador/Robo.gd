class_name Robo
extends RefCounted
## Parceiro de treino. Joga só com Comando, igual a uma pessoa.

enum Modo { PARADO, PASSEIA, BRIGA }

var modo := Modo.PARADO
var inimigo: Jogador
var centro := Vector3.ZERO
var _t := 0.0
var _dir := Vector2.ZERO


func comando(j: Jogador) -> Comando:
	var c := Comando.new()
	_t -= 1.0 / 60.0
	if j.estado == Jogador.Estado.CARREGADO:
		if _t <= 0.0:
			_t = 0.22
			c.botoes |= Comando.PULAR
		return c
	match modo:
		Modo.PASSEIA:
			if _t <= 0.0:
				_t = randf_range(0.8, 2.2)
				_dir = Vector2.from_angle(randf() * TAU) * (1.0 if randf() < 0.75 else 0.0)
				if randf() < 0.3:
					c.botoes |= Comando.PULAR
			c.mover = _dir
			var volta := centro - j.global_position
			if Vector2(volta.x, volta.z).length() > 5.0:
				c.mover = Vector2(volta.x, volta.z).normalized()
		Modo.BRIGA:
			if inimigo == null or not is_instance_valid(inimigo):
				return c
			var d := inimigo.global_position - j.global_position
			var h := Vector2(d.x, d.z)
			if inimigo.estado == Jogador.Estado.MOLE:
				c.mover = -h.normalized() * 0.5 if h.length() < 2.5 else Vector2.ZERO
				return c
			c.mover = h.normalized()
			if h.length() > 3.0:
				c.botoes |= Comando.CORRER
			if h.length() < 1.25 and _t <= 0.0:
				_t = randf_range(0.9, 1.7)
				c.botoes |= Comando.EMPURRAR if j.carga != null or randf() < 0.75 else Comando.AGARRAR
			elif j.carga != null and _t <= 0.0:
				c.botoes |= Comando.EMPURRAR
	return c
