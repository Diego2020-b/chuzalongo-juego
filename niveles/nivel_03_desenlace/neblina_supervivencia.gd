extends ColorRect

@export_range(0.1, 100.0, 0.1, "suffix:u/s") var velocidad_niebla := 4.0
@export_range(1.0, 90.0, 1.0) var intensidad_minima := 22.0:
	set(valor):
		intensidad_minima = clampf(valor, 1.0, 90.0)
		intensidad_maxima = maxf(intensidad_maxima, intensidad_minima)
@export_range(1.0, 95.0, 1.0) var intensidad_maxima := 88.0:
	set(valor):
		intensidad_maxima = clampf(valor, intensidad_minima, 95.0)

@onready var efecto := material as ShaderMaterial

var intensidad: float
var entrada := 1.0


func _ready() -> void:
	intensidad = intensidad_minima
	_aplicar()


func iniciar() -> void:
	entrada = 0.0
	_aplicar()
	show()


func actualizar(corriendo: bool, delta: float) -> void:
	var velocidad := velocidad_niebla if corriendo else -velocidad_niebla
	intensidad = clampf(intensidad + velocidad * delta, intensidad_minima, intensidad_maxima)
	entrada = move_toward(entrada, 1.0, delta / 1.95)
	_aplicar()


func _aplicar() -> void:
	efecto.set_shader_parameter(&"avance", intensidad / 100.0)
	efecto.set_shader_parameter(&"entrada", smoothstep(0.0, 1.0, entrada))
