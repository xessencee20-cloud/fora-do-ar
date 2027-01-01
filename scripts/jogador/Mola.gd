class_name Mola
extends RefCounted
## Mola de animação: passa do ponto e assenta. Conta exata, igual em qualquer taxa de quadros.

var x := 0.0
var v := 0.0
var _w: float
var _f: float


func _init(hz: float, freio: float) -> void:
	_w = TAU * hz
	_f = clampf(freio, 0.02, 0.98)


func passo(alvo: float, delta: float) -> float:
	var wd := _w * sqrt(1.0 - _f * _f)
	var e := exp(-_f * _w * delta)
	var co := cos(wd * delta)
	var se := sin(wd * delta)
	var d := x - alvo
	var q := (v + d * _f * _w) / wd
	var n := (d * co + q * se) * e
	v = (q * co - d * se) * wd * e - n * _f * _w
	x = alvo + n
	return x


func bater(quanto: float) -> void:
	v += quanto


func zerar() -> void:
	x = 0.0
	v = 0.0
