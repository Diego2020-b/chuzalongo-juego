extends Camera2D

const ANGULOS_GIRO := [90.0, 180.0, 270.0, -90.0, -180.0, -270.0]

@export var intervalo_min: float = 5.0
@export var intervalo_max: float = 10.0

## Duraciones base para un giro de 90 grados.
@export var duracion_min: float = 0.8
@export var duracion_max: float = 1.8

var rng := RandomNumberGenerator.new()

var tiempo: float = 0.0
var intervalo_actual: float
var girando: bool = false

var rotacion_habilitada: bool = false


func _ready() -> void:
	rng.randomize()
	intervalo_actual = rng.randf_range(
		intervalo_min,
		intervalo_max
	)


func _process(delta: float) -> void:
	if not rotacion_habilitada or girando:
		return

	tiempo += delta

	if tiempo >= intervalo_actual:
		iniciar_giro()


func activar_rotacion() -> void:
	if rotacion_habilitada:
		return

	rotacion_habilitada = true
	tiempo = 0.0


func iniciar_giro() -> void:
	girando = true
	var grados: float = ANGULOS_GIRO[rng.randi_range(0, ANGULOS_GIRO.size() - 1)]
	var duracion_base := maxf(rng.randf_range(duracion_min, duracion_max), 0.4)
	var duracion := duracion_base * absf(grados) / 90.0
	var curva := Tween.TRANS_SINE if rng.randi_range(0, 1) == 0 else Tween.TRANS_CUBIC
	var tween := create_tween().set_trans(curva).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "rotation", rotation + deg_to_rad(grados), duracion)
	await tween.finished

	rotation = wrapf(rotation, -PI, PI)
	tiempo = 0.0

	intervalo_actual = rng.randf_range(
		intervalo_min,
		intervalo_max
	)

	girando = false
