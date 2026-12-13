extends ProgressBar

@export_range(0.1, 100.0, 0.1, "suffix:u/s") var velocidad_subida := 4.0:
	set(valor):
		velocidad_subida = maxf(0.1, valor)
		velocidad_bajada = minf(velocidad_bajada, velocidad_subida - 0.01)
@export_range(0.01, 99.99, 0.01, "suffix:u/s") var velocidad_bajada := 2.0:
	set(valor):
		velocidad_bajada = clampf(valor, 0.01, velocidad_subida - 0.01)
@export_range(0.0, 99.0, 1.0) var valor_recuperacion := 25.0


func restablecer(primer_forcejeo: bool) -> void:
	value = 0.0 if primer_forcejeo else clampf(valor_recuperacion, 0.0, 99.0)


func actualizar(corriendo: bool, delta: float) -> bool:
	var velocidad := -velocidad_bajada if corriendo else velocidad_subida
	value = clampf(value + velocidad * delta, min_value, max_value)
	if is_equal_approx(value, max_value):
		value = max_value
		return true
	return false
