extends Node2D

signal ataque_solicitado
signal supervivencia_completada

enum Estado { ESPERA, ATAQUE, FORCEJEO, RECUPERACION, EXPLORACION, ESCAPANDO, COMPLETADA }

const DURACION_GUIA_VISIBLE := 3.0
const DURACION_GUIA_OCULTA := 5.0
const DURACION_ESCAPE := 3.0

@export_range(0.25, 10.0, 0.05, "suffix:s") var duracion_recuperacion := 1.25

@onready var jugador: CharacterBody2D = $jugador
@onready var sprite_jugador: AnimatedSprite2D = $jugador/AnimatedSprite2D
@onready var presencia = $InterfazPresencia/Panel/Margen/Contenido/FilaBarra/Barra
@onready var niebla = $Ambiente/Niebla
@onready var salida: Area2D = $Salida
@onready var zona_salida: CollisionShape2D = $Salida/Zona
@onready var destino_escape: Marker2D = $Salida/DestinoEscape
@onready var flecha_salida: Control = $InterfazPresencia/FlechaSalida

var estado := Estado.ESPERA
var primer_forcejeo := true
var recuperacion_restante := 0.0
var tiempo_guia := 0.0
var escape_restante := 0.0


func _ready() -> void:
	$Ambiente.show()
	salida.body_entered.connect(_al_llegar_a_salida)
	set_physics_process(false)


func iniciar_ataque() -> void:
	estado = Estado.ATAQUE
	flecha_salida.hide()
	set_physics_process(false)
	jugador.velocity = Vector2.ZERO
	jugador.set_physics_process(false)


func iniciar_forcejeo() -> void:
	if estado == Estado.ATAQUE:
		estado = Estado.FORCEJEO


func reanudar_supervivencia() -> void:
	if estado != Estado.FORCEJEO:
		return
	presencia.restablecer(primer_forcejeo)
	if primer_forcejeo:
		niebla.iniciar()
		$InterfazPresencia.show()
		$Salida/Rotulo.show()
		estado = Estado.EXPLORACION
		primer_forcejeo = false
	else:
		estado = Estado.RECUPERACION
		recuperacion_restante = maxf(0.25, duracion_recuperacion)
	set_physics_process(true)
	if salida.overlaps_body(jugador):
		_al_llegar_a_salida(jugador)
	else:
		_actualizar_flecha(0.0)


func _physics_process(delta: float) -> void:
	if estado == Estado.ESCAPANDO:
		_caminar_hacia_salida(delta)
		return
	_actualizar_flecha(delta)
	var corriendo: bool = jugador.get("corriendo")
	if estado == Estado.RECUPERACION:
		niebla.actualizar(corriendo, delta)
		recuperacion_restante = move_toward(recuperacion_restante, 0.0, delta)
		if recuperacion_restante <= 0.0:
			estado = Estado.EXPLORACION
	elif estado == Estado.EXPLORACION:
		niebla.actualizar(corriendo, delta)
		if presencia.actualizar(corriendo, delta):
			iniciar_ataque()
			ataque_solicitado.emit()


func _actualizar_flecha(delta: float) -> void:
	tiempo_guia = fposmod(tiempo_guia + delta, DURACION_GUIA_VISIBLE + DURACION_GUIA_OCULTA)
	flecha_salida.visible = tiempo_guia < DURACION_GUIA_VISIBLE
	if flecha_salida.visible:
		flecha_salida.rotation = (zona_salida.global_position - jugador.global_position).angle()


func _al_llegar_a_salida(cuerpo: Node2D) -> void:
	if cuerpo != jugador or (estado != Estado.EXPLORACION and estado != Estado.RECUPERACION):
		return
	estado = Estado.ESCAPANDO
	escape_restante = DURACION_ESCAPE
	jugador.set_physics_process(false)
	jugador.corriendo = false
	flecha_salida.hide()
	$InterfazPresencia/Panel.hide()
	$InterfazPresencia/Completado.show()
	$Salida/Rotulo.hide()


func _caminar_hacia_salida(delta: float) -> void:
	var desplazamiento := destino_escape.global_position - jugador.global_position
	var direccion := desplazamiento.normalized()
	jugador.velocity = desplazamiento / maxf(escape_restante, delta)
	jugador.move_and_slide()
	if not desplazamiento.is_zero_approx():
		if absf(direccion.x) > absf(direccion.y):
			jugador.direccion_actual = "derecha" if direccion.x > 0.0 else "izquierda"
		else:
			jugador.direccion_actual = "abajo" if direccion.y > 0.0 else "arriba"
		sprite_jugador.play("caminar_" + jugador.direccion_actual)
	escape_restante = move_toward(escape_restante, 0.0, delta)
	if escape_restante > 0.0:
		return
	estado = Estado.COMPLETADA
	set_physics_process(false)
	jugador.velocity = Vector2.ZERO
	sprite_jugador.play("idle_" + jugador.direccion_actual)
	supervivencia_completada.emit()
