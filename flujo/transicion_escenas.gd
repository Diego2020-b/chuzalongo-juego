extends CanvasLayer

const DURACION := 0.35

var _negro: ColorRect
var _en_curso := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_negro = ColorRect.new()
	_negro.color = Color(0.0, 0.0, 0.0, 0.0)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_negro)
	_negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func cambiar(ruta: String) -> void:
	await _transicionar(get_tree().change_scene_to_file.bind(ruta), ruta)


func recargar() -> void:
	await _transicionar(get_tree().reload_current_scene, "escena actual")


func _transicionar(cambio: Callable, destino: String) -> void:
	if _en_curso:
		return
	_en_curso = true
	var arbol := get_tree()
	var entrada_desactivada := arbol.root.gui_disable_input
	arbol.root.gui_disable_input = true
	await _fundir(1.0)
	# Dibuja un fotograma negro antes de iniciar la carga de la escena.
	await arbol.process_frame
	var resultado: Error = cambio.call()
	if resultado == OK:
		await arbol.scene_changed
	else:
		push_error("No se pudo abrir %s: %s" % [destino, error_string(resultado)])
	await _fundir(0.0)
	arbol.root.gui_disable_input = entrada_desactivada
	_en_curso = false


func _fundir(opacidad: float) -> Signal:
	var fundido := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fundido.set_ignore_time_scale(true)
	fundido.tween_property(_negro, "color:a", opacidad, DURACION)
	return fundido.finished
