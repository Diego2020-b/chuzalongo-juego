extends Node2D

@export var textura_izquierda: Texture2D
@export var textura_derecha: Texture2D

@onready var sprite = $Sprite2D


func configurar(es_izquierda: bool):

	if es_izquierda:
		sprite.texture = textura_izquierda
	else:
		sprite.texture = textura_derecha
