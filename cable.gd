@tool
extends Line2D

# Arrastra aquí los Marker2D de dos postes distintos desde el Inspector
@export var punto_inicio: Node2D:
	set(valor):
		punto_inicio = valor
		actualizar_cable()

@export var punto_fin: Node2D:
	set(valor):
		punto_fin = valor
		actualizar_cable()

# Qué tanto cuelga el cable hacia abajo (en píxeles)
@export_range(0.0, 100.0) var caida: float = 25.0:
	set(valor):
		caida = valor
		actualizar_cable()

# Cantidad de segmentos (más segmentos = curva más suave)
@export_range(4, 30) var resolucion: int = 12:
	set(valor):
		resolucion = valor
		actualizar_cable()

func _ready() -> void:
	actualizar_cable()

func _process(_delta: float) -> void:
	# Actualiza en tiempo real si mueves los postes en el editor
	if Engine.is_editor_hint():
		actualizar_cable()

func actualizar_cable() -> void:
	if not is_instance_valid(punto_inicio) or not is_instance_valid(punto_fin):
		clear_points()
		return
	
	clear_points()
	var pos_a = to_local(punto_inicio.global_position)
	var pos_b = to_local(punto_fin.global_position)
	
	for i in range(resolucion + 1):
		var t = float(i) / float(resolucion)
		# Interpolación lineal entre A y B
		var punto = pos_a.lerp(pos_b, t)
		# Fórmula parabólica para simular la gravedad en el centro (t = 0.5)
		var gravedad = 4.0 * caida * t * (1.0 - t)
		punto.y += gravedad
		add_point(punto)
