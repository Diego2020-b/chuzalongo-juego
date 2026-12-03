@tool
extends Area2D

@export var textura: Texture2D:
	set(valor):
		textura = valor
		if is_node_ready() and sprite:
			sprite.texture = textura

@export var escala_sprite: Vector2 = Vector2(0.06, 0.06):
	set(valor):
		escala_sprite = valor
		if is_node_ready() and sprite:
			sprite.scale = escala_sprite

@export var lineas_reflexion: Array[String] = [
	"Hay algo raro aquí..."
]
@export var recolectable: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var indicador: CanvasItem = get_node_or_null("Label")

var jugador_cerca := false
var ya_recogido := false
var esperando_decision_recoger := false

func _ready() -> void:
	if sprite:
		if textura:
			sprite.texture = textura
		sprite.scale = escala_sprite

	if indicador:
		indicador.hide()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(cuerpo: Node) -> void:
	if ya_recogido or cuerpo.name != "jugador":
		return

	jugador_cerca = true
	_actualizar_indicador()

func _on_body_exited(cuerpo: Node) -> void:
	if cuerpo.name != "jugador":
		return

	jugador_cerca = false
	esperando_decision_recoger = false
	if indicador:
		indicador.hide()

func _actualizar_indicador() -> void:
	if not indicador:
		return

	if not jugador_cerca or ya_recogido:
		indicador.hide()
		return

	indicador.show()
	if indicador is Label:
		if esperando_decision_recoger:
			indicador.text = "[E] Recoger"
		else:
			indicador.text = "[E] Examinar"

func _unhandled_input(event: InputEvent) -> void:
	if ya_recogido or not jugador_cerca:
		return

	if not event.is_action_pressed("interactuar"):
		return

	var escena_principal := get_tree().current_scene
	if escena_principal == null or escena_principal.hablando:
		return

	get_viewport().set_input_as_handled()

	# Si ya vio la reflexión y el objeto se puede recoger, esta pulsación de E lo recoge.
	if recolectable and esperando_decision_recoger:
		_recoger_objeto()
		return

	# Si aún no ha visto la reflexión (o el objeto no es recolectable), muestra la reflexión.
	escena_principal.mostrar_reflexion(lineas_reflexion)

	if recolectable:
		await escena_principal.reflexion_terminada
		# Solo queda listo para recoger si el jugador sigue cerca y no fue recogido.
		if jugador_cerca and not ya_recogido:
			esperando_decision_recoger = true
			_actualizar_indicador()

func _recoger_objeto() -> void:
	ya_recogido = true
	esperando_decision_recoger = false
	jugador_cerca = false
	hide()
	set_deferred("monitoring", false)
	if indicador:
		indicador.hide()
