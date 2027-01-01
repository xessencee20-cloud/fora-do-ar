class_name Comando
extends RefCounted
## O que um jogador pede num instante. É só isto que viaja do PC do amigo até quem abriu a sala.

const CORRER := 1
const PULAR := 2
const AGACHAR := 4
const EMPURRAR := 8
const AGARRAR := 16

## Direção no chão do mundo (x, z), com tamanho de 0 a 1
var mover := Vector2.ZERO
var botoes := 0


func tem(b: int) -> bool:
	return (botoes & b) != 0


## 3 bytes: direção x, direção z e botões
func empacotar() -> PackedByteArray:
	var b := PackedByteArray([0, 0, 0])
	b.encode_s8(0, roundi(clampf(mover.x, -1.0, 1.0) * 127.0))
	b.encode_s8(1, roundi(clampf(mover.y, -1.0, 1.0) * 127.0))
	b.encode_u8(2, botoes & 0xFF)
	return b


## Nunca confia no que chega: tamanho errado vira "parado", e a direção não passa de 1
static func desempacotar(b: PackedByteArray) -> Comando:
	var c := Comando.new()
	if b.size() != 3:
		return c
	c.mover = Vector2(b.decode_s8(0), b.decode_s8(1)) / 127.0
	c.mover = c.mover.limit_length(1.0)
	c.botoes = b.decode_u8(2) & 31
	return c
