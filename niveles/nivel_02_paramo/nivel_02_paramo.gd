extends Node2D

signal reflexion_terminada

enum EstadoSombra { PENDIENTE, EN_CURSO, APARECIDA }
enum EstadoRescate { PENDIENTE, CAIDA, NADANDO, SALIENDO, COMPLETADO }

const PULSACIONES_POR_ETAPA := 6
const ETAPAS_RESCATE := ["Recobra el aliento", "Nada hacia la orilla", "Último esfuerzo"]

var estado_sombra := EstadoSombra.PENDIENTE
var estado_rescate := EstadoRescate.PENDIENTE
var pulsaciones_rescate := 0
var avance_rescate: Tween
var material_original_jugador: Material
var escena_huella: PackedScene = preload("res://componentes/huellas/HuellaIndividual.tscn")

@export var cantidad_pisadas: int = 6
@export var distancia_huellas: float = 22.0
@export var desviacion_lateral: float = 5.0
@export var variacion_angulo: float = 0.08

@export_group("Rescate del lago")
## Animación de nado para las dos primeras etapas.
@export var animacion_nado: StringName = &"nado_lago"
## Sus fotogramas avanzan con las pulsaciones de la tercera etapa.
@export var animacion_salida: StringName = &"salida_lago"
## Animación que se repite durante el diálogo en la orilla.
@export var animacion_agotamiento: StringName = &"agotamiento_lago"
@export_storage var material_nado_provisional: ShaderMaterial

@onready var jugador: CharacterBody2D = $jugador
@onready var sombra: Node2D = $CHUZA_SOMBRA
@onready var nino: Node2D = $ZonaFinal/Nino
@onready var sprite_jugador: AnimatedSprite2D = $jugador/AnimatedSprite2D
@onready var panel_reflexion = $Interfaz/PanelReflexion
@onready var etiqueta_texto = $Interfaz/PanelReflexion/VBoxContainer/Texto
@onready var bloqueo_final = $ZonaFinal/Bloqueo/CollisionPolygon2D

@onready var camara_jugador: Camera2D = $jugador/Camera2D
@onready var suelo: TileMapLayer = $CapaSuelo
@onready var suelo_exterior: TileMapLayer = $SueloExterior
@onready var niebla_perimetral: Polygon2D = $jugador/NieblaPerimetral
@onready var aviso_huellas: Label = $Interfaz/AvisoHuellas
@onready var area_lago: Area2D = $"limites naturales/LAGO/AreaCaida"
@onready var punto_en_agua: Marker2D = $"limites naturales/LAGO/PuntoEnAgua"
@onready var punto_orilla: Marker2D = $"limites naturales/LAGO/PuntoOrilla"
@onready var chapuzon: AudioStreamPlayer = $"limites naturales/LAGO/Chapuzon"
@onready var niebla_lago: ColorRect = $Interfaz/NieblaLago
@onready var panel_rescate: PanelContainer = $Interfaz/PanelRescateLago
@onready var texto_etapa: Label = $Interfaz/PanelRescateLago/Contenido/Etapa
@onready var barras_rescate: HBoxContainer = $Interfaz/PanelRescateLago/Contenido/Barras


var textos: Array[String] = []
var indice: int = 0
var hablando: bool = false

@export_file("*.tscn") var ruta_escena_final: String = "res://flujo/separadores/nivel_02/EscenaFinal.tscn"
@export_range(1.0, 1000.0, 1.0, "or_greater") var velocidad_acercamiento: float = 90.0

@onready var area_escondite: Area2D = $ZonaFinal/AreaEscondite
@onready var punto_frente_nino: Marker2D = $ZonaFinal/AreaEscondite/PuntoFrenteNino
@onready var anim_nino: AnimatedSprite2D = $ZonaFinal/Nino/AnimatedSprite2D
@onready var camara_encuentro: Camera2D = $ZonaFinal/CamaraEncuentro

var evento_final_activado := false


func _ready():
	sombra.hide()
	nino.hide()
	panel_reflexion.hide()
	suelo_exterior.transform = suelo.transform
	_ampliar_suelo_para_camara()
	get_viewport().size_changed.connect(_ampliar_suelo_para_camara)

	$ZonasSombra/ZonaA.body_entered.connect(
		_al_entrar_zona.bind(
			$ZonasSombra/ZonaA/PuntoAparicion,
			$ZonasSombra/ZonaA/PuntoDestino
		)
	)
	$ZonasSombra/ZonaB.body_entered.connect(
		_al_entrar_zona.bind(
			$ZonasSombra/ZonaB/PuntoAparicion,
			$ZonasSombra/ZonaB/PuntoDestino
		)
	)
	$ZonasSombra/ZonaC.body_entered.connect(
		_al_entrar_zona.bind(
			$ZonasSombra/ZonaC/PuntoAparicion,
			$ZonasSombra/ZonaC/PuntoDestino
		)
	)

	# Conectamos el botón directamente a la función que avanza la secuencia.
	$Interfaz/PanelReflexion/VBoxContainer/Continuar.pressed.connect(
		_on_continuar_pressed
	)
	area_lago.body_entered.connect(_al_entrar_lago)
	area_escondite.body_entered.connect(_al_llegar_escondite)


func _ampliar_suelo_para_camara() -> void:
	var celdas_suelo := suelo.get_used_rect()
	var tamano_celda := suelo.tile_set.tile_size
	# La semidiagonal cubre cualquier ángulo de la cámara.
	var semivista := get_viewport_rect().size / (2.0 * camara_jugador.zoom)
	var margen := ceili(semivista.length() / mini(tamano_celda.x, tamano_celda.y)) + 1
	var celdas_ampliadas := celdas_suelo.grow(margen)
	if suelo_exterior.get_used_rect() == celdas_ampliadas:
		return

	suelo_exterior.clear()
	for y in range(celdas_ampliadas.position.y, celdas_ampliadas.end.y):
		var origen_y := floori(pingpong(y - celdas_suelo.position.y + 0.5, celdas_suelo.size.y))
		for x in range(celdas_ampliadas.position.x, celdas_ampliadas.end.x):
			var celda := Vector2i(x, y)
			if celdas_suelo.has_point(celda):
				continue
			var origen_x := floori(pingpong(x - celdas_suelo.position.x + 0.5, celdas_suelo.size.x))
			var origen := celdas_suelo.position + Vector2i(origen_x, origen_y)
			suelo_exterior.set_cell(
				celda,
				suelo.get_cell_source_id(origen),
				suelo.get_cell_atlas_coords(origen),
				suelo.get_cell_alternative_tile(origen)
			)

	var mitad_celda := Vector2(tamano_celda) * 0.5
	var esquina_min := suelo.to_global(suelo.map_to_local(celdas_ampliadas.position) - mitad_celda)
	var esquina_max := suelo.to_global(suelo.map_to_local(celdas_ampliadas.end - Vector2i.ONE) + mitad_celda)
	camara_jugador.limit_left = floori(esquina_min.x)
	camara_jugador.limit_top = floori(esquina_min.y)
	camara_jugador.limit_right = ceili(esquina_max.x)
	camara_jugador.limit_bottom = ceili(esquina_max.y)

	var alcance := esquina_max - esquina_min
	niebla_perimetral.polygon = PackedVector2Array([
		-alcance, Vector2(alcance.x, -alcance.y), alcance, Vector2(-alcance.x, alcance.y)
	])


func _al_entrar_zona(cuerpo, punto_aparicion, punto_destino):
	if cuerpo != jugador or estado_sombra != EstadoSombra.PENDIENTE:
		return

	estado_sombra = EstadoSombra.EN_CURSO

	$ZonasSombra/ZonaA.set_deferred("monitoring", false)
	$ZonasSombra/ZonaB.set_deferred("monitoring", false)
	$ZonasSombra/ZonaC.set_deferred("monitoring", false)

	var inicio = punto_aparicion.global_position
	var destino = punto_destino.global_position

	await get_tree().create_timer(1.0).timeout

	sombra.global_position = punto_aparicion.global_position
	sombra.show()
	estado_sombra = EstadoSombra.APARECIDA

	var tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN)
	tween.tween_property(
		sombra,
		"global_position",
		punto_destino.global_position,
		0.40
	)

	await tween.finished
	sombra.hide()

	generar_huellas(inicio, destino)

	mostrar_reflexion([
		"¿Qué fue eso...?",
		"¿Huellas?",
		"Vi algo que se movió hacia la izquierda",
		"Pero..., estas huellas apuntan hacia la derecha..."
	])

	# Esperamos a que el jugador termine todos los cuadros de texto.
	await reflexion_terminada

	# Ahora sí desbloqueamos el acceso y mostramos al niño.
	bloqueo_final.set_deferred("disabled", true)
	area_escondite.set_deferred("monitoring", true)
	nino.show()
	camara_jugador.activar_rotacion()
	niebla_perimetral.show()
	create_tween().tween_property(niebla_perimetral, "modulate:a", 0.75, 1.25)
	aviso_huellas.show()


func _al_entrar_lago(cuerpo: Node2D) -> void:
	if cuerpo != jugador or estado_rescate != EstadoRescate.PENDIENTE:
		return
	if estado_sombra != EstadoSombra.APARECIDA or sombra.visible or hablando:
		return

	estado_rescate = EstadoRescate.CAIDA
	aviso_huellas.hide()
	material_original_jugador = sprite_jugador.material
	_detener_jugador()
	sprite_jugador.pause()
	niebla_lago.show()
		
	# La niebla cubre la pantalla
	await _transicionar_niebla(1.0)

	if chapuzon.stream != null:
		chapuzon.play()

	jugador.global_position = punto_en_agua.global_position
	camara_jugador.reset_smoothing()
	_reproducir_nado()

	# La pantalla permanece cubierta durante 5 segundos
	await get_tree().create_timer(3.0).timeout

	# La niebla desaparece gradualmente
	await _transicionar_niebla(0.0)
	niebla_lago.hide()
	
	_actualizar_indicador_rescate()
	panel_rescate.show()
	estado_rescate = EstadoRescate.NADANDO


func _transicionar_niebla(opacidad: float) -> void:
	var transicion := create_tween()
	transicion.tween_property(niebla_lago, "modulate:a", opacidad, 0.85)
	await transicion.finished


func _reproducir_nado() -> void:
	if _tiene_fotogramas(animacion_nado):
		sprite_jugador.play(animacion_nado)
	else:
		sprite_jugador.material = material_nado_provisional
		sprite_jugador.play(&"caminar_abajo", 0.8)


func _input(evento: InputEvent) -> void:
	if estado_rescate != EstadoRescate.NADANDO:
		return
	var tecla := evento as InputEventKey
	if tecla == null or (tecla.keycode != KEY_SPACE and tecla.physical_keycode != KEY_SPACE):
		return

	get_viewport().set_input_as_handled()
	if tecla.is_pressed() and not tecla.is_echo():
		_avanzar_rescate_lago()


func _avanzar_rescate_lago() -> void:
	pulsaciones_rescate += 1
	_actualizar_indicador_rescate()
	_actualizar_animacion_salida()

	var total := PULSACIONES_POR_ETAPA * ETAPAS_RESCATE.size()
	var progreso := float(pulsaciones_rescate) / total
	var destino := punto_en_agua.global_position.lerp(punto_orilla.global_position, progreso)
	if avance_rescate and avance_rescate.is_running():
		avance_rescate.kill()
	avance_rescate = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	avance_rescate.tween_property(jugador, "global_position", destino, 0.18)

	if pulsaciones_rescate == total:
		estado_rescate = EstadoRescate.SALIENDO
		await avance_rescate.finished
		await _finalizar_rescate_lago()


func _actualizar_indicador_rescate() -> void:
	var etapas := float(pulsaciones_rescate) / PULSACIONES_POR_ETAPA
	var etapa_actual := mini(floori(etapas), ETAPAS_RESCATE.size() - 1)
	texto_etapa.text = ETAPAS_RESCATE[etapa_actual]
	for i in ETAPAS_RESCATE.size():
		var barra := barras_rescate.get_child(i) as ProgressBar
		barra.value = clampf(etapas - i, 0.0, 1.0)


func _actualizar_animacion_salida() -> void:
	var inicio_salida := PULSACIONES_POR_ETAPA * (ETAPAS_RESCATE.size() - 1)
	if pulsaciones_rescate < inicio_salida or not _tiene_fotogramas(animacion_salida):
		return

	if pulsaciones_rescate == inicio_salida:
		sprite_jugador.material = material_original_jugador
		sprite_jugador.animation = animacion_salida
		sprite_jugador.pause()

	var progreso := float(pulsaciones_rescate - inicio_salida) / PULSACIONES_POR_ETAPA
	var ultimo_fotograma := sprite_jugador.sprite_frames.get_frame_count(animacion_salida) - 1
	sprite_jugador.frame = floori(progreso * ultimo_fotograma)


func _finalizar_rescate_lago() -> void:
	panel_rescate.hide()
	sprite_jugador.material = material_original_jugador
	var rotacion_original := sprite_jugador.rotation
	_reproducir_agotamiento()
	await get_tree().create_timer(0.45).timeout
	mostrar_reflexion([
		"El agua estaba helada. Por un instante pensé que no volvería a tocar tierra.",
		"Ya estoy en la orilla. Tengo que recuperar el aliento antes de seguir."
	], true)
	await reflexion_terminada

	sprite_jugador.stop()
	sprite_jugador.rotation = rotacion_original
	estado_rescate = EstadoRescate.COMPLETADO
	area_lago.set_deferred("monitoring", false)
	aviso_huellas.show()


func _reproducir_agotamiento() -> void:
	if _tiene_fotogramas(animacion_agotamiento):
		var fotogramas := sprite_jugador.sprite_frames
		if fotogramas.get_animation_loop_mode(animacion_agotamiento) != SpriteFrames.LOOP_LINEAR:
			var fotogramas_en_bucle := fotogramas.duplicate() as SpriteFrames
			fotogramas_en_bucle.set_animation_loop_mode(animacion_agotamiento, SpriteFrames.LOOP_LINEAR)
			sprite_jugador.sprite_frames = fotogramas_en_bucle
		sprite_jugador.play(animacion_agotamiento)
	else:
		sprite_jugador.animation = &"idle_abajo"
		sprite_jugador.stop()
		sprite_jugador.rotation += deg_to_rad(65.0)


func _tiene_fotogramas(animacion: StringName) -> bool:
	var fotogramas := sprite_jugador.sprite_frames
	return fotogramas.has_animation(animacion) and fotogramas.get_frame_count(animacion) > 0


func _detener_jugador() -> void:
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)


func mostrar_reflexion(nuevos_textos: Array[String], conservar_animacion: bool = false) -> void:
	if hablando or nuevos_textos.is_empty():
		return

	hablando = true
	textos = nuevos_textos
	indice = 0

	_detener_jugador()
	if not conservar_animacion:
		sprite_jugador.stop()
		sprite_jugador.frame = 0

	etiqueta_texto.text = textos[0]
	panel_reflexion.show()


func _on_continuar_pressed() -> void:
	if not hablando:
		return

	indice += 1
	if indice < textos.size():
		etiqueta_texto.text = textos[indice]
	else:
		panel_reflexion.hide()
		hablando = false
		if not evento_final_activado:
			jugador.set_physics_process(true)
		reflexion_terminada.emit()


func generar_huellas(inicio: Vector2, destino: Vector2):
	var direccion = (inicio - destino).normalized()

	if direccion.length_squared() < 0.001:
		return

	var perpendicular = Vector2(-direccion.y, direccion.x)
	var hacia_destino = destino - jugador.global_position
	var centro = jugador.global_position

	if hacia_destino.length() > 0.001:
		centro += hacia_destino.normalized() * min(
			hacia_destino.length(),
			40.0
		)

	for i in range(cantidad_pisadas):
		var huella = escena_huella.instantiate()
		add_child(huella)

		huella.configurar(i % 2 == 0)
		huella.scale = Vector2(0.05, 0.05)

		var avance = (i - (cantidad_pisadas - 1) / 2.0) * distancia_huellas
		var lado = 1.0 if i % 2 == 0 else -1.0
		var lateral = lado * randf_range(
			desviacion_lateral * 0.5,
			desviacion_lateral
		)

		avance += randf_range(-2.0, 2.0)

		huella.global_position = (
			centro
			+ direccion * avance
			+ perpendicular * lateral
		)

		huella.global_rotation = (
			direccion.angle()
			+ randf_range(
				-variacion_angulo,
				variacion_angulo
			)
		)


func _al_llegar_escondite(cuerpo: Node) -> void:
	if cuerpo != jugador or evento_final_activado:
		return

	evento_final_activado = true
	area_escondite.set_deferred("monitoring", false)
	_detener_jugador()
	aviso_huellas.hide()
	if hablando:
		await reflexion_terminada

	anim_nino.play(&"respiracion_forzada")
	var objetivo := punto_frente_nino.global_position
	var avance := objetivo - jugador.global_position
	if not avance.is_zero_approx():
		sprite_jugador.play("caminar_" + _direccion_sprite(avance))
		var acercamiento := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		var duracion := avance.length() / maxf(velocidad_acercamiento, 1.0)
		acercamiento.tween_property(jugador, "global_position", objetivo, duracion)
		await acercamiento.finished

	var hacia_nino := anim_nino.global_position - objetivo
	sprite_jugador.play("idle_" + _direccion_sprite(hacia_nino))
	# El centro queda un poco más abajo para dejar sitio al diálogo.
	camara_encuentro.global_position = objetivo + hacia_nino * 0.5 + Vector2(0.0, 40.0)
	camara_encuentro.enabled = true
	camara_encuentro.make_current()
	mostrar_reflexion([
		"...",
		"Ese poncho...",
		"Es el de mi hermano.",
		"¿Qué está pasando aquí...?"
	], true)
	await reflexion_terminada

	await get_tree().create_timer(0.6).timeout
	get_tree().change_scene_to_file(ruta_escena_final)


func _direccion_sprite(direccion: Vector2) -> String:
	if absf(direccion.x) > absf(direccion.y):
		return "derecha" if direccion.x > 0.0 else "izquierda"
	return "abajo" if direccion.y > 0.0 else "arriba"
