extends Control

const CINEMATICA := "res://niveles/nivel_03_desenlace/CinematicaChuzalongo.tscn"


func _ready() -> void:
	await get_tree().create_timer(0.85).timeout
	TransicionEscenas.cambiar(CINEMATICA)
