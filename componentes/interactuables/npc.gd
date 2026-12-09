
extends Area2D
class_name NPC

@export_group("Identidad")
@export var nombre_npc: String = "NPC"
## Usa "idle" para el reposo y "hablar" para la conversación.
@export var animaciones: SpriteFrames

@export_group("Dialogo")
@export_multiline var dialogos: Array[String] = []
@export_multiline var hablantes: Array[String] = []

@export_group("Recompensa")
@export var objeto_entregado: String = ""

var jugador_cerca: bool = false
var dialogo_completado: bool = false
var conversando: bool = false:
	set(valor):
		conversando = valor
		if is_node_ready():
			_actualizar_indicador()
			if not conversando:
				actualizar_animacion_dialogo(false)

@onready var indicador: Label = $InterfazNPC/Indicador
@onready var punto_indicador: Marker2D = $PuntoIndicador
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("npcs")

	if animaciones != null:
		sprite.sprite_frames = animaciones

	_actualizar_indicador()
	actualizar_animacion_dialogo(false)

	body_entered.connect(_al_entrar_jugador)
	body_exited.connect(_al_salir_jugador)
	visibility_changed.connect(_actualizar_indicador)


func puede_hablar() -> bool:
	return jugador_cerca and not conversando and not dialogos.is_empty()


func _process(_delta: float) -> void:
	_posicionar_indicador()


func _actualizar_indicador() -> void:
	indicador.visible = is_visible_in_tree() and puede_hablar()
	set_process(indicador.visible)
	if indicador.visible:
		_posicionar_indicador()


func _posicionar_indicador() -> void:
	indicador.position = punto_indicador.get_global_transform_with_canvas().origin.round()


func actualizar_animacion_dialogo(habla: bool) -> void:
	var fotogramas := sprite.sprite_frames
	if fotogramas == null:
		return

	if habla and fotogramas.has_animation(&"hablar") and fotogramas.get_frame_count(&"hablar") > 0:
		sprite.play(&"hablar")
	elif fotogramas.has_animation(&"idle") and fotogramas.get_frame_count(&"idle") > 0:
		sprite.play(&"idle")
	else:
		sprite.stop()


func _al_entrar_jugador(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = true
		_actualizar_indicador()


func _al_salir_jugador(body: Node2D) -> void:
	if body.is_in_group("jugador"):
		jugador_cerca = false
		_actualizar_indicador()


func completar_dialogo() -> void:
	if dialogo_completado:
		return

	dialogo_completado = true

	if objeto_entregado != "":
		EstadoJuego.obtener_objeto(objeto_entregado)
