extends Control

signal finalizada

const APARICION := 31.74
const SUSTO := 35.10
const CORTE := 35.53
const NEGRO_FINAL := 0.90
const PASOS := [
	2.28, 3.14, 3.92, 4.71, 5.53, 6.29, 7.17, 7.94, 8.81, 9.73, 10.48,
	12.27, 13.10, 13.89, 14.59, 15.06, 15.91, 16.66, 17.42, 18.12, 18.82,
	19.49, 19.94, 20.49, 21.26, 22.13, 23.13, 29.88, 30.99, 32.08,
]
const SONIDOS_PASO: Array[AudioStream] = [
	preload("res://niveles/nivel_03_desenlace/sonido/paso_1.wav"),
	preload("res://niveles/nivel_03_desenlace/sonido/paso_2.wav"),
	preload("res://niveles/nivel_03_desenlace/sonido/paso_3.wav"),
]
const DIALOGOS := [
	[4.55, 2.40, "¿Adrián...?"],
	[8.00, 2.75, "¡Sé que estás ahí! ¿Por qué no me respondes?"],
	[11.30, 2.80, "¿Estas... son tus huellas? ¿Por qué te quitaste los zapatos?"],
	[16.10, 2.70, "¿Ñaño, eres tú?"],
	[20.05, 2.65, "¡Respóndeme!"],
	[24.35, 2.40, "¿Estás ahí?"],
	[27.30, 2.55, "Ñaño... soy yo."],
	[30.12, 2.08, "...¿Adrián?"],
]
const PISTAS_AUDIO := [
	[1.80, &"Rafaga"], [5.55, &"Respiracion"], [7.90, &"Rafaga"], [13.06, &"Respiracion"],
	[15.06, &"Grava"], [19.94, &"Grava"], [22.12, &"Respiracion"],
	[29.53, &"Goteo"], [31.96, &"Revelacion"], [33.60, &"Embestida"],
	[SUSTO - 0.20, &"Grito", 1.75], [SUSTO, &"ImpactoFinal"],
]

var encuadre := Vector3(810.0, 310.0, 0.65)
var barrido := Vector2.ZERO
var desgaste := 0.42
var ambiente := 0.0
var intensidad_niebla := 0.14
var impacto := 0.0
var salto := 0.0
var _ultimo_paso := -10.0
var _lado_paso := 1.0
var _tropiezo := 0.0
var _cerrando := false
var _fundido_texto: Tween

@onready var secuencia: AnimationPlayer = $Secuencia
@onready var vision: ShaderMaterial = $Cuadro/Pantalla/Composicion/Vision.material
@onready var particulas: CPUParticles2D = $Cuadro/Pantalla/Composicion/Particulas
@onready var texto: Label = $Cuadro/Pantalla/Composicion/Subtitulo
@onready var audio: Node = $Sonidos
@onready var viento: AudioStreamPlayer = $Sonidos/Viento
@onready var negro: ColorRect = $Negro
@onready var pasos: Array[AudioStreamPlayer] = [$Sonidos/PasoIzquierdo, $Sonidos/PasoDerecho]


func _ready() -> void:
	preparar_secuencia()
	secuencia.animation_finished.connect(_al_terminar_animacion)
	var golpe: AudioStreamPlayer = $Sonidos/ImpactoFinal
	if golpe.stream == null:
		golpe.stream = _crear_golpe()
	viento.volume_db = -80.0
	viento.play()
	secuencia.play(&"intro")
	secuencia.advance(0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cerrar()


func _process(_delta: float) -> void:
	var tiempo := secuencia.current_animation_position
	var respiracion := Vector2(sin(tiempo * 1.39), sin(tiempo * 2.13 + 0.9)) * desgaste
	var pulso := maxf(tiempo - _ultimo_paso, 0.0)
	var apoyo := sin(pulso * 14.0) * exp(-pulso * 7.1)
	var caida := sin(pulso * 10.4) * exp(-pulso * 4.0) * _tropiezo
	var desplazamiento := barrido + respiracion * Vector2(8.0, 4.0)
	desplazamiento += Vector2(_lado_paso * (apoyo * 6.0 + caida * 17.0), apoyo * 7.0 + caida * 12.0)
	var giro := barrido.x * 0.0009 + respiracion.x * 0.014 + _lado_paso * (apoyo * 0.020 + caida * 0.042)
	var sacudida := Vector2(sin(tiempo * 67.0) + 0.6 * sin(tiempo * 107.0), cos(tiempo * 81.0)) * impacto
	var zoom := lerpf(encuadre.z, 10.3, salto) * (1.0 + sacudida.y * 0.03)
	var centro := Vector2(encuadre.x, encuadre.y).lerp(Vector2(790.2, 227.5), salto)
	vision.set_shader_parameter(&"centro", centro + (desplazamiento * (1.0 - salto) + sacudida * 9.0) / zoom)
	vision.set_shader_parameter(&"zoom", zoom)
	vision.set_shader_parameter(&"inclinacion", giro * (1.0 - salto) + sacudida.x * 0.048)
	vision.set_shader_parameter(&"desplazamiento_figura", Vector2(sin(tiempo * 29.0), cos(tiempo * 37.0))
		* Vector2(7.0, 4.0) * impacto * (1.0 - salto * 0.70))
	vision.set_shader_parameter(&"giro_figura", sin(tiempo * 31.0) * impacto * 0.12)
	vision.set_shader_parameter(&"tiempo", tiempo)
	vision.set_shader_parameter(&"niebla", intensidad_niebla)
	vision.set_shader_parameter(&"distorsion", maxf(0.0, desgaste - 0.53) * 0.34 + impacto)
	particulas.modulate.a = clampf(intensidad_niebla * 3.1, 0.0, 0.62)
	viento.volume_db = linear_to_db(maxf(ambiente, 0.0001))


func preparar_secuencia() -> void:
	var animacion := Animation.new()
	animacion.length = CORTE
	# Coordenadas sobre el fondo original y escala de proyección en el cuadro de 480 × 270.
	_pista(animacion, ^".:encuadre", [
		[0.0, Vector3(810, 310, 0.65)], [2.28, Vector3(810, 310, 0.65)],
		[6.1, Vector3(799, 328, 0.70)], [8.2, Vector3(791, 363, 0.76)],
		[10.7, Vector3(777, 476, 0.91)], [12.15, Vector3(765, 511, 1.01)],
		[13.1, Vector3(779, 512, 1.02)], [15.06, Vector3(758, 483, 1.12)],
		[17.42, Vector3(774, 459, 1.23)], [19.94, Vector3(763, 412, 1.38)],
		[21.26, Vector3(778, 343, 1.54)], [23.13, Vector3(797, 260, 1.72)],
		[24.2, Vector3(793, 242, 1.76)], [28.8, Vector3(793, 242, 1.76)],
		[29.65, Vector3(792, 240, 2.04)], [30.55, Vector3(791, 237, 3.14)],
		[31.38, Vector3(790, 236, 4.44)], [APARICION, Vector3(790, 236, 4.82)],
		[32.46, Vector3(789, 237, 4.94)], [33.53, Vector3(789, 237, 5.08)],
		[33.84, Vector3(791, 235, 5.33)], [34.01, Vector3(786, 237, 5.12)],
		[34.24, Vector3(795, 232, 5.60)], [34.43, Vector3(787, 235, 5.26)],
		[34.68, Vector3(793, 230, 5.77)], [35.09, Vector3(790, 228, 5.90)],
	])
	_pista(animacion, ^".:barrido", [
		[0.0, Vector2.ZERO], [2.4, Vector2(-31, 0)], [3.25, Vector2(41, -8)],
		[3.91, Vector2(-52, 6)], [4.65, Vector2(19, 0)], [5.63, Vector2(47, -7)],
		[6.18, Vector2(-44, 6)], [6.92, Vector2(12, 5)], [7.89, Vector2(49, -3)],
		[8.58, Vector2(-35, 5)], [9.22, Vector2(37, -6)], [10.15, Vector2(-31, 7)],
		[11.24, Vector2(12, 0)], [12.3, Vector2(-22, 4)], [13.28, Vector2(26, -2)],
		[14.57, Vector2(-18, 0)], [15.14, Vector2(47, 11)], [15.68, Vector2(-36, -6)],
		[16.59, Vector2(18, 0)], [17.66, Vector2(-24, -6)], [18.8, Vector2(25, 4)],
		[19.53, Vector2(-29, 0)], [20.03, Vector2(54, 8)], [20.54, Vector2(-41, -12)],
		[21.26, Vector2(21, -5)], [22.15, Vector2(-23, 3)], [23.16, Vector2(17, -4)],
		[24.0, Vector2.ZERO], [29.40, Vector2.ZERO], [30.07, Vector2(-21, 4)],
		[31.13, Vector2(17, -2)], [32.46, Vector2.ZERO], [33.53, Vector2.ZERO],
		[33.78, Vector2(-23, -1)], [33.94, Vector2(37, 8)], [34.18, Vector2(-39, -7)],
		[34.38, Vector2(32, 2)], [34.57, Vector2(-43, 4)], [34.80, Vector2(24, -10)],
		[35.06, Vector2(-21, 1)],
	], Animation.INTERPOLATION_CUBIC)
	_pista(animacion, ^".:desgaste", [[0.0, 0.42], [12.0, 0.57], [19.94, 0.67],
		[23.13, 0.88], [24.5, 0.45], [29.3, 0.31], [33.53, 0.21], [34.64, 1.03]])
	_pista(animacion, ^".:intensidad_niebla", [[0.0, 0.14], [6.0, 0.22], [12.1, 0.10],
		[19.9, 0.17], [23.5, 0.29], [28.8, 0.25], [31.45, 0.045], [SUSTO, 0.015]])
	_pista(animacion, ^".:ambiente", [[0.0, 0.0], [1.0, 0.39], [6.0, 0.53], [14.0, 0.42],
		[19.3, 0.37], [22.9, 0.25], [24.15, 0.0], [29.48, 0.0], [31.24, 0.16],
		[33.42, 0.11], [35.00, 0.0]])
	_pista(animacion, ^".:impacto", [[0.0, 0.0], [31.56, 0.0], [APARICION, 0.11],
		[32.35, 0.22], [32.72, 0.12], [33.18, 0.25], [33.53, 0.21], [33.84, 0.36], [34.05, 0.22],
		[34.27, 0.66], [34.52, 0.44], [34.85, 0.91], [35.02, 0.29], [SUSTO, 1.0],
		[35.22, 0.79], [35.44, 0.57]])
	_pista(animacion, ^".:salto", [[0.0, 0.0], [SUSTO, 1.0]], Animation.INTERPOLATION_NEAREST)
	_pista(animacion, ^"Negro:color:a", [[0.0, 1.0], [1.15, 1.0], [4.25, 0.0]],
		Animation.INTERPOLATION_CUBIC)

	var shader := "Cuadro/Pantalla/Composicion/Vision:material:shader_parameter/"
	_pista(animacion, NodePath(shader + "exposicion"), [[0.0, 0.91], [10.7, 0.96],
		[16.5, 0.89], [21.1, 0.75], [24.2, 0.66], [29.4, 0.59], [31.45, 0.26], [SUSTO, 0.20]])
	_pista(animacion, NodePath(shader + "rastro"), [[0.0, 0.0], [8.8, 0.0], [12.1, 0.72],
		[15.0, 0.60], [20.4, 0.28], [23.5, 0.0]])
	_pista(animacion, NodePath(shader + "figura"), [[0.0, 0.0], [APARICION, 0.0],
		[32.07, 0.95], [32.3, 1.0]])
	_pista(animacion, NodePath(shader + "fotograma"), [[0.0, 0.0], [32.36, 1.0], [33.06, 2.0],
		[33.79, 3.0], [34.49, 4.0], [SUSTO, 5.0]], Animation.INTERPOLATION_NEAREST)
	_pista(animacion, NodePath(shader + "tamano_figura"), [[0.0, 164.0], [APARICION, 164.0],
		[32.36, 176.0], [33.06, 191.0], [33.79, 207.0], [34.49, 224.0], [SUSTO, 242.0]])

	var pista_pasos := _pista_eventos(animacion)
	for indice in PASOS.size():
		animacion.track_insert_key(pista_pasos, PASOS[indice], {
			"method": &"_pisada", "args": [indice, PASOS[indice]],
		})
	var pista_dialogos := _pista_eventos(animacion)
	for dialogo in DIALOGOS:
		animacion.track_insert_key(pista_dialogos, dialogo[0], {
			"method": &"_mostrar_dialogo", "args": [dialogo[2], dialogo[1]],
		})
	var pista_audio := _pista_eventos(animacion)
	for pista in PISTAS_AUDIO:
		animacion.track_insert_key(pista_audio, pista[0], {
			"method": &"_sonido", "args": pista.slice(1),
		})
	animacion.track_insert_key(pista_audio, 24.15, {"method": &"_silenciar_exterior", "args": []})
	animacion.track_insert_key(pista_audio, 29.48, {"method": &"_reanudar_viento", "args": []})

	var biblioteca := AnimationLibrary.new()
	biblioteca.add_animation(&"intro", animacion)
	secuencia.add_animation_library(&"", biblioteca)


func _pista(animacion: Animation, ruta: NodePath, claves: Array,
		interpolacion := Animation.INTERPOLATION_LINEAR) -> void:
	var pista := animacion.add_track(Animation.TYPE_VALUE)
	animacion.track_set_path(pista, ruta)
	animacion.track_set_interpolation_type(pista, interpolacion)
	for clave in claves:
		animacion.track_insert_key(pista, clave[0], clave[1])


func _pista_eventos(animacion: Animation) -> int:
	var pista := animacion.add_track(Animation.TYPE_METHOD)
	animacion.track_set_path(pista, ^".")
	return pista


func _pisada(indice: int, tiempo: float) -> void:
	_ultimo_paso = tiempo
	var pie := indice % 2
	_lado_paso = -1.0 if pie == 0 else 1.0
	_tropiezo = 0.9 if tiempo == 15.06 or tiempo == 19.94 else 0.0
	var reproductor := pasos[pie]
	reproductor.stream = SONIDOS_PASO[indice % SONIDOS_PASO.size()]
	reproductor.pitch_scale = [0.95, 1.05, 0.88, 1.01, 1.10][indice % 5]
	reproductor.volume_db = -13.0 + _tropiezo * 5.0
	if tiempo > 29.0:
		reproductor.volume_db -= 7.0
	reproductor.play()


func _sonido(nombre: StringName, desde: float = 0.0) -> void:
	var reproductor := audio.get_node_or_null(NodePath(nombre)) as AudioStreamPlayer
	if reproductor != null and reproductor.stream != null:
		reproductor.play(desde)


func _silenciar_exterior() -> void:
	viento.stream_paused = true
	$Sonidos/Rafaga.stop()
	$Sonidos/Respiracion.stop()
	$Sonidos/Grava.stop()
	for reproductor in pasos:
		reproductor.stop()


func _reanudar_viento() -> void:
	viento.stream_paused = false


func _crear_golpe() -> AudioStreamWAV:
	var golpe := AudioStreamWAV.new()
	golpe.format = AudioStreamWAV.FORMAT_16_BITS
	golpe.mix_rate = 22050
	var ruido := RandomNumberGenerator.new()
	ruido.seed = 315
	var muestras := PackedByteArray()
	var cantidad := roundi(0.38 * golpe.mix_rate)
	muestras.resize(cantidad * 2)
	var filtrado := 0.0
	var grave := 0.0
	for i in cantidad:
		var t := float(i) / golpe.mix_rate
		filtrado = lerpf(filtrado, ruido.randf_range(-1.0, 1.0), 0.43)
		grave = lerpf(grave, filtrado, 0.024)
		var crujido := (filtrado - grave) * exp(-t * 16.0)
		var resonancia := sin(TAU * (59.0 * t + 26.0 * (1.0 - exp(-t * 2.8)))) * exp(-t * 13.0)
		var agudo := sin(TAU * (760.0 * t - 350.0 * t * t)) * exp(-t * 21.0)
		var envolvente := minf(t / 0.005, 1.0) * smoothstep(0.0, 0.045, 0.38 - t)
		var muestra := (crujido * 0.67 + resonancia * 0.46 + agudo * 0.13) * envolvente
		muestras.encode_s16(i * 2, roundi(clampf(muestra, -0.95, 0.95) * 32767.0))
	golpe.data = muestras
	return golpe


func _mostrar_dialogo(linea: String, duracion: float) -> void:
	if _fundido_texto:
		_fundido_texto.kill()
	texto.text = linea
	texto.modulate.a = 0.0
	var entrada := 0.32
	var salida := 0.48
	_fundido_texto = create_tween().set_trans(Tween.TRANS_SINE)
	_fundido_texto.tween_property(texto, "modulate:a", 1.0, entrada)
	_fundido_texto.tween_interval(duracion - entrada - salida)
	_fundido_texto.tween_property(texto, "modulate:a", 0.0, salida)


func _al_terminar_animacion(_nombre: StringName) -> void:
	cerrar()


func cerrar() -> void:
	if _cerrando:
		return
	_cerrando = true
	set_process(false)
	set_process_input(false)
	secuencia.stop(true)
	if _fundido_texto:
		_fundido_texto.kill()
	texto.text = ""
	texto.modulate.a = 0.0
	for reproductor: AudioStreamPlayer in audio.get_children():
		reproductor.stop()
	particulas.emitting = false
	var cola := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	cola.tween_property(negro, "color:a", 1.0, TransicionEscenas.DURACION)
	cola.tween_callback($Cuadro.hide)
	cola.tween_interval(NEGRO_FINAL)
	cola.tween_callback(_finalizar)


func _finalizar() -> void:
	var arbol := get_tree()
	finalizada.emit()
	if arbol.current_scene == self:
		TransicionEscenas.cambiar("res://niveles/nivel_03_desenlace/ForcejeoChuzalongo.tscn")
