extends Node2D

const SIGUIENTE := "res://flujo/separadores/nivel_02/SeparadorNivel2.tscn"
const DURACION_CAMINATA_SALIDA := 3.0

@onready var panel_dialogo: PanelDialogo = $Interfaz/PanelDialogo
@onready var jugador: CharacterBody2D = $jugador
@onready var sprite_jugador: AnimatedSprite2D = $jugador/AnimatedSprite2D
@onready var salida: Area2D = $SalidaComunidad
@onready var objetivo: Label = $Interfaz/Objetivo/Texto
@onready var flecha_objetivo: TextureRect = $Interfaz/Objetivo/Flecha

var npc_hablando: NPC = null
var vecinos: Array[NPC] = []
var salida_habilitada := false
var saliendo := false


func _ready() -> void:
	panel_dialogo.linea_mostrada.connect(_al_mostrar_linea)
	panel_dialogo.dialogo_terminado.connect(_al_terminar_dialogo)
	for nodo in $NPCs.get_children():
		if nodo is NPC and not nodo.dialogos.is_empty():
			vecinos.append(nodo)
	salida.body_entered.connect(_al_llegar_salida)
	_actualizar_salida()


func _physics_process(_delta: float) -> void:
	if saliendo:
		jugador.velocity = Vector2.RIGHT * jugador.velocidad
		jugador.move_and_slide()


func _unhandled_input(evento: InputEvent) -> void:
	if saliendo or not evento.is_action_pressed("interactuar") or panel_dialogo.esta_activo():
		return

	var npc := _obtener_npc_cercano()
	if npc == null:
		return

	npc_hablando = npc
	npc.conversando = true
	if not panel_dialogo.mostrar_dialogo(npc.dialogos, npc.hablantes, npc.nombre_npc):
		npc.conversando = false
		npc_hablando = null
		return

	get_viewport().set_input_as_handled()
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)


func _obtener_npc_cercano() -> NPC:
	var mas_cercano: NPC
	var distancia_minima := INF

	for npc in vecinos:
		if not npc.puede_hablar():
			continue

		var distancia := jugador.global_position.distance_squared_to(npc.global_position)
		if distancia < distancia_minima:
			mas_cercano = npc
			distancia_minima = distancia

	return mas_cercano


func _al_mostrar_linea(hablante: String) -> void:
	if not is_instance_valid(npc_hablando):
		return

	var habla_jugador := hablante.strip_edges().to_lower() in ["tú", "tu", "jugador"]
	var prefijo := "hablar_" if habla_jugador else "idle_"
	sprite_jugador.play(prefijo + jugador.direccion_actual)
	npc_hablando.actualizar_animacion_dialogo(not habla_jugador)


func _al_terminar_dialogo() -> void:
	if is_instance_valid(npc_hablando):
		npc_hablando.completar_dialogo()
		npc_hablando.conversando = false
		_actualizar_salida()

	npc_hablando = null
	sprite_jugador.play("idle_" + jugador.direccion_actual)
	jugador.set_physics_process(true)


func _actualizar_salida() -> void:
	var conversaciones := 0
	for npc in vecinos:
		if npc.dialogo_completado:
			conversaciones += 1
	salida_habilitada = conversaciones == vecinos.size()
	salida.set_deferred("monitoring", salida_habilitada)
	$SalidaComunidad/Rotulo.visible = salida_habilitada
	objetivo.text = "Ve hacia el páramo" if salida_habilitada else \
		"Habla con los vecinos (%d/%d)" % [conversaciones, vecinos.size()]
	flecha_objetivo.visible = salida_habilitada


func _al_llegar_salida(cuerpo: Node2D) -> void:
	if cuerpo != jugador or not salida_habilitada or saliendo:
		return
	saliendo = true
	jugador.set_physics_process(false)
	jugador.direccion_actual = "derecha"
	jugador.corriendo = false
	sprite_jugador.play("caminar_derecha")
	await get_tree().create_timer(DURACION_CAMINATA_SALIDA, false, true).timeout
	TransicionEscenas.cambiar(SIGUIENTE)
