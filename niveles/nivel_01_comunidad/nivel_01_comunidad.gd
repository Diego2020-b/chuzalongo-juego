extends Node2D

@onready var panel_dialogo: PanelDialogo = $Interfaz/PanelDialogo
@onready var jugador: CharacterBody2D = $jugador
@onready var sprite_jugador: AnimatedSprite2D = $jugador/AnimatedSprite2D

var npc_hablando: NPC = null


func _ready() -> void:
	panel_dialogo.linea_mostrada.connect(_al_mostrar_linea)
	panel_dialogo.dialogo_terminado.connect(_al_terminar_dialogo)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("interactuar") or panel_dialogo.esta_activo():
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

	for nodo in get_tree().get_nodes_in_group("npcs"):
		var npc := nodo as NPC
		if npc == null or not npc.puede_hablar():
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

	npc_hablando = null
	sprite_jugador.play("idle_" + jugador.direccion_actual)
	jugador.set_physics_process(true)
