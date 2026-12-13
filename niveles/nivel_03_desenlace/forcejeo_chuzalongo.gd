extends Node2D

signal finalizada

enum Fase { PREPARACION, ATAQUE, FORCEJEO, LIBERACION, HUIDA, RECUPERACION, DIALOGO, TERMINADA, DERROTA }

const SECUENCIA_BASE: Array[Key] = [
	KEY_UP, KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_DOWN, KEY_RIGHT,
	KEY_RIGHT, KEY_UP, KEY_LEFT, KEY_DOWN,
]
const MAX_ERRORES := 3
const ICONOS_FLECHA := {
	KEY_UP: preload("res://niveles/nivel_03_desenlace/forcejeo/flecha_arriba.png"),
	KEY_RIGHT: preload("res://general/flecha_derecha.png"),
	KEY_LEFT: preload("res://niveles/nivel_03_desenlace/forcejeo/flecha_izquierda.png"),
	KEY_DOWN: preload("res://niveles/nivel_03_desenlace/forcejeo/flecha_abajo.png"),
}
const DIRECCIONES := {KEY_UP: "ARRIBA", KEY_RIGHT: "DERECHA", KEY_LEFT: "IZQUIERDA", KEY_DOWN: "ABAJO"}
const RITMO_FORCEJEO := [0, 1, 0, 2]
const COLOR_TECLA := Color("ffe2a0")
const COLOR_ACIERTO := Color("cce4a6")
const COLOR_ERROR := Color("ff927c")
const SOMBRA_CUEVA := Color(0.51, 0.56, 0.73)

@export_group("Fotogramas del protagonista")
## forcejeo: hasta 3 poses de suelo. liberacion: 2–3 poses de empujón e incorporación.
@export var fotogramas_protagonista: SpriteFrames
@export_group("Fotogramas del Chuzalongo")
## preparacion (1), salto_horizontal (1), forcejeo (3) y caida (2). Dibujar el ataque hacia la derecha; se refleja al atacar hacia la izquierda. huida (3), de espaldas.
@export var fotogramas_chuzalongo: SpriteFrames
@export_group("Diálogo tras el primer forcejeo")
@export var dialogo_en_el_suelo: Array[String] = [
	"¡¿Qué fue eso?!",
	"Debo salir de aquí antes de que esa cosa vuelva",
]

@onready var jugador: CharacterBody2D = $Escenario/jugador
@onready var escenario = $Escenario
@onready var sprite_jugador: AnimatedSprite2D = $Escenario/jugador/AnimatedSprite2D
@onready var camara_jugador: Camera2D = $Escenario/jugador/Camera2D
@onready var pose_jugador: AnimatedSprite2D = $PoseProtagonista
@onready var protagonista_en_el_suelo: AnimatedSprite2D = $ProtagonistaEnElSuelo
@onready var panel_dialogo: PanelDialogo = $Pantalla/PanelDialogo
@onready var chuzalongo: AnimatedSprite2D = $Chuzalongo
@onready var camara: Camera2D = $CamaraSecuencia
@onready var inicio_protagonista: Marker2D = $Marcas/InicioProtagonista
@onready var inicio_chuzalongo: Marker2D = $Marcas/InicioChuzalongo
@onready var centro_inicial: Marker2D = $Marcas/CentroInicial
@onready var niebla: ColorRect = $Escenario/Ambiente/Niebla
@onready var sonido_acecho: AudioStreamPlayer = $Sonidos/Acecho
@onready var sonido_agarre: AudioStreamPlayer = $Sonidos/Agarre
@onready var sonido_caida: AudioStreamPlayer = $Sonidos/Caida
@onready var sonido_huida: AudioStreamPlayer = $Sonidos/Huida
@onready var sonido_tension: AudioStreamPlayer = $Sonidos/TensionQTE
@onready var sonido_acierto: AudioStreamPlayer = $Sonidos/AciertoQTE
@onready var sonido_fallo: AudioStreamPlayer = $Sonidos/FalloQTE
@onready var flash: ColorRect = $Pantalla/Impacto
@onready var interfaz: Control = $Pantalla/QTE
@onready var tecla: HBoxContainer = $Pantalla/QTE/Panel/Margen/Contenido/Tecla
@onready var flecha_qte: TextureRect = $Pantalla/QTE/Panel/Margen/Contenido/Tecla/Icono
@onready var direccion_qte: Label = $Pantalla/QTE/Panel/Margen/Contenido/Tecla/Direccion
@onready var progreso: Label = $Pantalla/QTE/Panel/Margen/Contenido/Progreso
@onready var barras: HBoxContainer = $Pantalla/QTE/Panel/Margen/Contenido/Barras
@onready var pantalla_derrota: ColorRect = $InterfazDerrota/Oscurecer
@onready var boton_reintentar: Button = $InterfazDerrota/Oscurecer/Centro/Panel/Margen/Contenido/Reintentar

var fase := Fase.PREPARACION
var secuencia: Array[Key] = []
var paso := 0
var errores := 0
var zoom_inicial: Vector2
var centro_cercano: Vector2
var posicion_agarre: Vector2
var posicion_inicial_ataque: Vector2
var centro_ataque: Vector2
var direccion_ataque: float
var tiempo_forcejeo := 0.0
var impulso := 0.0
var sacudida := 0.0
var feedback: Tween
var impacto: Tween
var pose_forcejeo_chuzalongo := false
var pose_forcejeo_protagonista := false


func _ready() -> void:
	niebla.hide()
	jugador.global_position = inicio_protagonista.global_position
	pose_jugador.sprite_frames = fotogramas_protagonista
	chuzalongo.sprite_frames = fotogramas_chuzalongo
	zoom_inicial = camara_jugador.zoom
	escenario.ataque_solicitado.connect(_repetir_ataque)
	escenario.supervivencia_completada.connect(_ir_escena_final, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	finalizada.connect(escenario.reanudar_supervivencia)
	boton_reintentar.pressed.connect(_reintentar)
	for _paso in SECUENCIA_BASE:
		var segmento := ColorRect.new()
		segmento.custom_minimum_size = Vector2(0, 5)
		segmento.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		segmento.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barras.add_child(segmento)
	_iniciar_ataque(inicio_chuzalongo.global_position, centro_inicial.global_position)


func _ir_escena_final() -> void:
	TransicionEscenas.cambiar("res://flujo/escena_final/EscenaFinal.tscn")


func _repetir_ataque() -> void:
	if fase != Fase.TERMINADA:
		return
	var centro := camara_jugador.get_screen_center_position()
	var semivista := get_viewport_rect().size / (2.0 * zoom_inicial)
	var encuadre := Rect2(centro - semivista, semivista * 2.0).grow(-20.0)
	for distancia in [75.0, 45.0, 22.0]:
		for lado in [Vector2(-1, -0.45), Vector2(1, -0.45), Vector2(1, 0.4), Vector2(-1, 0.4)]:
			var avance: Vector2 = lado.normalized() * distancia
			var candidato := jugador.global_position + avance
			if encuadre.has_point(candidato) and not jugador.test_move(jugador.global_transform, avance):
				_iniciar_ataque(candidato, centro)
				return
	var hacia_centro := -1.0 if jugador.global_position.x > centro.x else 1.0
	_iniciar_ataque(jugador.global_position + Vector2(hacia_centro * 14.0, 0.0), centro)


func _iniciar_ataque(origen: Vector2, encuadre: Vector2) -> void:
	var nueva_secuencia := SECUENCIA_BASE.duplicate()
	nueva_secuencia.shuffle()
	while nueva_secuencia == secuencia:
		nueva_secuencia.shuffle()
	secuencia = nueva_secuencia
	paso = 0
	tiempo_forcejeo = 0.0
	impulso = 0.0
	sacudida = 0.0
	if feedback and feedback.is_running():
		feedback.kill()
	tecla.scale = Vector2.ONE
	tecla.modulate = COLOR_TECLA
	escenario.iniciar_ataque()
	posicion_inicial_ataque = origen
	centro_ataque = encuadre
	chuzalongo.global_position = origen
	chuzalongo.scale = Vector2.ONE
	chuzalongo.rotation = 0.0
	direccion_ataque = signf(jugador.global_position.x - origen.x)
	sprite_jugador.play(&"idle_izquierda" if direccion_ataque > 0.0 else &"idle_derecha")
	pose_jugador.flip_h = direccion_ataque > 0.0
	chuzalongo.flip_h = direccion_ataque < 0.0
	chuzalongo.self_modulate = SOMBRA_CUEVA
	chuzalongo.show()
	camara.zoom = zoom_inicial
	camara.global_position = centro_ataque
	camara.make_current()
	_cambiar_fase(Fase.PREPARACION)


func _cambiar_fase(nueva_fase: Fase) -> void:
	if fase == Fase.FORCEJEO:
		sonido_tension.stop()
	fase = nueva_fase
	match fase:
		Fase.PREPARACION: _preparar_ataque()
		Fase.ATAQUE: _atacar()
		Fase.FORCEJEO: _iniciar_forcejeo()
		Fase.LIBERACION: _liberar()
		Fase.HUIDA: _huir()
		Fase.RECUPERACION: _recuperar_camara()
		Fase.DIALOGO: _mostrar_dialogo_en_el_suelo()
		Fase.TERMINADA: _devolver_control()
		Fase.DERROTA: _mostrar_derrota()


func _preparar_ataque() -> void:
	var pose_especifica := _reproducir(chuzalongo, &"preparacion")
	if not pose_especifica:
		_reproducir(chuzalongo, &"acecho")
	var anticipacion := create_tween().set_trans(Tween.TRANS_SINE)
	anticipacion.tween_interval(0.38)
	anticipacion.tween_callback(sonido_acecho.play)
	anticipacion.tween_property(chuzalongo, "scale", Vector2(1.12, 0.86), 0.34)
	anticipacion.parallel().tween_property(chuzalongo, "global_position", chuzalongo.global_position - Vector2(direccion_ataque * 5.0, 4.0), 0.34)
	anticipacion.tween_interval(0.08)
	await anticipacion.finished
	_cambiar_fase(Fase.ATAQUE)


func _atacar() -> void:
	var pose_especifica := _reproducir(chuzalongo, &"salto_horizontal")
	if not pose_especifica:
		chuzalongo.pause()
	var salida := chuzalongo.global_position
	posicion_agarre = jugador.global_position + Vector2(-direccion_ataque * 10.0, 2.0)
	var salto := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	salto.tween_method(_dibujar_salto.bind(salida, pose_especifica), 0.0, 1.0, 0.37)
	await salto.finished
	centro_cercano = camara.global_position
	sonido_agarre.play()
	_golpe(0.19)
	_cambiar_fase(Fase.FORCEJEO)


func _dibujar_salto(avance: float, salida: Vector2, pose_especifica: bool) -> void:
	var aire := sin(avance * PI)
	chuzalongo.global_position = salida.lerp(posicion_agarre, avance) + Vector2(0.0, -19.0 * aire)
	chuzalongo.rotation = 0.0 if pose_especifica else direccion_ataque * 0.82 * aire
	chuzalongo.scale = Vector2(1.12, 0.86).lerp(Vector2.ONE, avance)
	chuzalongo.self_modulate = SOMBRA_CUEVA.lerp(Color.WHITE, smoothstep(0.08, 0.65, avance))
	var centro := (chuzalongo.global_position + jugador.global_position) * 0.5
	camara.global_position = centro_ataque.lerp(centro + Vector2(0.0, -2.0), minf(avance * 2.5, 1.0))
	var separacion := (chuzalongo.global_position - jugador.global_position).abs() + Vector2(56.0, 55.0)
	var vista := get_viewport_rect().size / separacion
	var acercamiento := minf(zoom_inicial.x * 1.65, minf(vista.x, vista.y))
	camara.zoom = zoom_inicial.lerp(Vector2.ONE * acercamiento, minf(avance * 3.4, 1.0))


func _iniciar_forcejeo() -> void:
	escenario.iniciar_forcejeo()
	pose_forcejeo_protagonista = _reproducir(pose_jugador, &"forcejeo")
	sprite_jugador.pause()
	if pose_forcejeo_protagonista:
		pose_jugador.pause()
		sprite_jugador.hide()
		pose_jugador.show()
	pose_forcejeo_chuzalongo = _reproducir(chuzalongo, &"forcejeo")
	if not pose_forcejeo_chuzalongo:
		_reproducir(chuzalongo, &"acecho")
	chuzalongo.pause()
	sonido_tension.play()
	interfaz.show()
	_actualizar_qte()


func _process(delta: float) -> void:
	if fase != Fase.FORCEJEO:
		return
	tiempo_forcejeo += delta
	impulso = move_toward(impulso, 0.0, delta * 3.8)
	sacudida = move_toward(sacudida, 0.0, delta * 3.4)
	var pulso := sin(tiempo_forcejeo * 15.0)
	var tension := Vector2(pulso * 1.5, sin(tiempo_forcejeo * 19.0) * 0.8)
	var pose: int = RITMO_FORCEJEO[floori(tiempo_forcejeo * 8.0) % RITMO_FORCEJEO.size()]
	if pose_forcejeo_protagonista:
		pose_jugador.global_position = jugador.global_position + tension * 0.6 + Vector2(direccion_ataque * (8.0 - impulso * 3.0), 6.0)
		pose_jugador.rotation = direccion_ataque * 0.63 + pulso * 0.07
		_fijar_fotograma(pose_jugador, pose)
	else:
		sprite_jugador.rotation = direccion_ataque * 1.16 + pulso * 0.07
	chuzalongo.global_position = posicion_agarre - tension + Vector2(-direccion_ataque * impulso * 3.0, -1.0)
	chuzalongo.rotation = pulso * 0.06 if pose_forcejeo_chuzalongo else direccion_ataque * 0.39 + pulso * 0.11
	chuzalongo.scale = Vector2.ONE if pose_forcejeo_chuzalongo else Vector2(1.02, 0.88 - pulso * 0.03)
	_fijar_fotograma(chuzalongo, pose)
	var temblor := Vector2(sin(tiempo_forcejeo * 71.0), cos(tiempo_forcejeo * 54.0)) * sacudida * 2.8
	camara.global_position = centro_cercano + tension * 0.65 + temblor


func _input(evento: InputEvent) -> void:
	if fase != Fase.FORCEJEO or not evento is InputEventKey:
		return
	var pulsacion := evento as InputEventKey
	var flecha := pulsacion.keycode if pulsacion.keycode != KEY_NONE else pulsacion.physical_keycode
	if not DIRECCIONES.has(flecha):
		return
	get_viewport().set_input_as_handled()
	if not pulsacion.pressed or pulsacion.echo:
		return
	if flecha != secuencia[paso]:
		sonido_fallo.play()
		paso = maxi(0, paso - 1)
		errores += 1
		_actualizar_qte()
		if errores >= MAX_ERRORES:
			_cambiar_fase(Fase.DERROTA)
			return
		_reaccion_qte(false)
		return
	sonido_acierto.play()
	paso += 1
	if paso == secuencia.size():
		_cambiar_fase(Fase.LIBERACION)
		return
	_actualizar_qte()
	_reaccion_qte(true)


func _actualizar_qte() -> void:
	var siguiente := secuencia[paso]
	flecha_qte.texture = ICONOS_FLECHA[siguiente]
	direccion_qte.text = DIRECCIONES[siguiente]
	progreso.text = "%d/%d  |  Fallos %d/%d" % [paso, secuencia.size(), errores, MAX_ERRORES]
	for i in barras.get_child_count():
		var segmento := barras.get_child(i) as ColorRect
		segmento.color = COLOR_ACIERTO if i < paso else (COLOR_TECLA if i == paso else Color("4f4a3b"))


func _mostrar_derrota() -> void:
	interfaz.hide()
	pantalla_derrota.show()
	boton_reintentar.grab_focus()


func _reintentar() -> void:
	TransicionEscenas.recargar()


func _reaccion_qte(acierto: bool) -> void:
	impulso = 0.85 if acierto else -0.65
	sacudida = 0.42 if acierto else 0.72
	if feedback and feedback.is_running():
		feedback.kill()
	tecla.pivot_offset = tecla.size * 0.5
	tecla.scale = Vector2.ONE * (1.08 if acierto else 0.93)
	tecla.modulate = COLOR_ACIERTO if acierto else COLOR_ERROR
	feedback = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	feedback.tween_property(tecla, "scale", Vector2.ONE, 0.23)
	feedback.tween_property(tecla, "modulate", COLOR_TECLA, 0.32)


func _liberar() -> void:
	interfaz.hide()
	camara.global_position = centro_cercano
	var empujon := _reproducir(pose_jugador, &"liberacion")
	if empujon:
		sprite_jugador.hide()
		pose_jugador.show()
		pose_jugador.global_position = jugador.global_position
		pose_jugador.rotation = 0.0
	var caida := _reproducir(chuzalongo, &"caida")
	if caida:
		chuzalongo.rotation = 0.0
	chuzalongo.scale = Vector2.ONE
	var salida := chuzalongo.global_position
	var giro_inicial := chuzalongo.rotation
	var retroceso := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	retroceso.tween_method(_dibujar_retroceso.bind(salida, giro_inicial, caida), 0.0, 1.0, 0.36)
	if not empujon and pose_jugador.visible:
		retroceso.parallel().tween_property(pose_jugador, "global_position", jugador.global_position + Vector2(direccion_ataque * 13.0, 6.0), 0.28)
		retroceso.parallel().tween_property(pose_jugador, "rotation", direccion_ataque * 0.22, 0.28)
	var rebote := create_tween().set_trans(Tween.TRANS_SINE)
	rebote.tween_property(camara, "global_position", centro_cercano + Vector2(4.0, -2.0), 0.055)
	rebote.tween_property(camara, "global_position", centro_cercano - Vector2(2.0, 0.0), 0.075)
	rebote.tween_property(camara, "global_position", centro_cercano, 0.13)
	_golpe(0.13)
	await retroceso.finished
	sonido_caida.play()
	await get_tree().create_timer(0.20).timeout
	var incorporacion := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	incorporacion.tween_property(chuzalongo, "rotation", 0.0, 0.24)
	incorporacion.parallel().tween_property(chuzalongo, "scale", Vector2.ONE, 0.24)
	await incorporacion.finished
	pose_jugador.hide()
	pose_jugador.stop()
	sprite_jugador.rotation = 0.0
	if escenario.primer_forcejeo and _reproducir(protagonista_en_el_suelo, &"en_el_suelo"):
		protagonista_en_el_suelo.global_position = jugador.global_position
		protagonista_en_el_suelo.flip_h = pose_jugador.flip_h
		protagonista_en_el_suelo.show()
		sprite_jugador.hide()
	else:
		sprite_jugador.show()
		sprite_jugador.play(&"idle_izquierda" if direccion_ataque > 0.0 else &"idle_derecha")
	_cambiar_fase(Fase.HUIDA)


func _dibujar_retroceso(avance: float, salida: Vector2, giro_inicial: float, caida: bool) -> void:
	chuzalongo.global_position = salida + Vector2(-direccion_ataque * 45.0 * avance, -19.0 * sin(avance * PI) - 6.0 * avance)
	if not caida:
		chuzalongo.rotation = lerpf(giro_inicial, -direccion_ataque * 1.35, avance)
		chuzalongo.scale = Vector2(1.0, lerpf(0.94, 0.79, avance))


func _huir() -> void:
	var tiene_huida := _reproducir(chuzalongo, &"huida")
	if tiene_huida:
		chuzalongo.flip_h = false
	camara.force_update_scroll()
	var limite_superior := camara.get_screen_center_position().y - get_viewport_rect().size.y / (2.0 * camara.zoom.y)
	var espacio_sprite := 25.0
	if tiene_huida:
		for indice in chuzalongo.sprite_frames.get_frame_count(&"huida"):
			var textura := chuzalongo.sprite_frames.get_frame_texture(&"huida", indice)
			if textura:
				espacio_sprite = maxf(espacio_sprite, textura.get_height() * 0.5 + absf(chuzalongo.offset.y))
	var salida := chuzalongo.global_position
	var destino := Vector2(posicion_inicial_ataque.x, minf(posicion_inicial_ataque.y, limite_superior - espacio_sprite))
	var carrera := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	sonido_huida.play()
	carrera.tween_method(_dibujar_huida.bind(salida, destino), 0.0, 1.0, 0.63)
	await carrera.finished
	chuzalongo.hide()
	chuzalongo.stop()
	_cambiar_fase(Fase.RECUPERACION)


func _dibujar_huida(avance: float, salida: Vector2, destino: Vector2) -> void:
	chuzalongo.global_position = salida.lerp(destino, avance) + Vector2(0.0, -absf(sin(avance * 19.0)) * 2.0)
	chuzalongo.self_modulate = Color.WHITE.lerp(SOMBRA_CUEVA, smoothstep(0.55, 1.0, avance))


func _recuperar_camara() -> void:
	var recuperacion := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	recuperacion.tween_property(camara, "zoom", zoom_inicial, 1.65)
	recuperacion.tween_property(camara, "global_position", _centro_del_jugador(), 1.65)
	await recuperacion.finished
	camara.zoom = zoom_inicial
	_cambiar_fase(Fase.DIALOGO if escenario.primer_forcejeo else Fase.TERMINADA)


func _mostrar_dialogo_en_el_suelo() -> void:
	if panel_dialogo.mostrar_dialogo(dialogo_en_el_suelo, [], "Antonio"):
		await panel_dialogo.dialogo_terminado
	protagonista_en_el_suelo.hide()
	protagonista_en_el_suelo.stop()
	sprite_jugador.show()
	sprite_jugador.play(&"idle_izquierda" if direccion_ataque > 0.0 else &"idle_derecha")
	_cambiar_fase(Fase.TERMINADA)


func _centro_del_jugador() -> Vector2:
	var semivista := get_viewport_rect().size / (2.0 * zoom_inicial)
	var minimo := Vector2(camara_jugador.limit_left, camara_jugador.limit_top) + semivista
	var maximo := Vector2(camara_jugador.limit_right, camara_jugador.limit_bottom) - semivista
	return camara_jugador.global_position.clamp(minimo, maximo.max(minimo))


func _devolver_control() -> void:
	camara_jugador.zoom = zoom_inicial
	camara_jugador.make_current()
	camara_jugador.reset_smoothing()
	jugador.set("direccion_actual", "izquierda" if direccion_ataque > 0.0 else "derecha")
	jugador.set_physics_process(true)
	finalizada.emit()


func _golpe(opacidad: float) -> void:
	if impacto and impacto.is_running():
		impacto.kill()
	flash.color.a = opacidad
	impacto = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	impacto.tween_property(flash, "color:a", 0.0, 0.16)
	sacudida = 1.0


func _reproducir(sprite: AnimatedSprite2D, animacion: StringName) -> bool:
	var fotogramas := sprite.sprite_frames
	if not fotogramas or not fotogramas.has_animation(animacion) or fotogramas.get_frame_count(animacion) == 0:
		return false
	sprite.play(animacion)
	return true


func _fijar_fotograma(sprite: AnimatedSprite2D, indice: int) -> void:
	var fotogramas := sprite.sprite_frames
	if fotogramas and fotogramas.has_animation(sprite.animation):
		var cantidad := fotogramas.get_frame_count(sprite.animation)
		if cantidad > 0:
			sprite.frame = mini(indice, cantidad - 1)
