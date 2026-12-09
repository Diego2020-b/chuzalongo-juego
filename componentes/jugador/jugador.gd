extends CharacterBody2D

@export var velocidad: float = 90.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var direccion_actual: String = "abajo"

func _ready() -> void:
	add_to_group("jugador")
	
func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
        "ui_down"
	)
	velocity = dir * velocidad
	move_and_slide()

	if dir != Vector2.ZERO:
		if abs(dir.x) > abs(dir.y):
			direccion_actual = "derecha" if dir.x > 0 else "izquierda"
		else:
			direccion_actual = "abajo" if dir.y > 0 else "arriba"
		anim.play("caminar_" + direccion_actual)
	else:
		anim.play("idle_" + direccion_actual)
