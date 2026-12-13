extends CharacterBody2D

@export var velocidad: float = 90.0
@export var puede_correr := false
@export_range(1.01, 3.0, 0.01) var multiplicador_carrera := 1.65

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var direccion_actual: String = "abajo"
var corriendo := false

func _ready() -> void:
	add_to_group("jugador")
	
func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector(
		"ui_left",
		"ui_right",
		"ui_up",
		"ui_down"
	)
	var intenta_correr := puede_correr and Input.is_key_pressed(KEY_X)
	velocity = dir * velocidad * (multiplicador_carrera if intenta_correr else 1.0)
	move_and_slide()
	corriendo = intenta_correr and not dir.is_zero_approx() and not get_real_velocity().is_zero_approx()

	if dir != Vector2.ZERO:
		if abs(dir.x) > abs(dir.y):
			direccion_actual = "derecha" if dir.x > 0 else "izquierda"
		else:
			direccion_actual = "abajo" if dir.y > 0 else "arriba"
		anim.play("caminar_" + direccion_actual, multiplicador_carrera if corriendo else 1.0)
	else:
		anim.play("idle_" + direccion_actual)
