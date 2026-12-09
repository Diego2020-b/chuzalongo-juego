
class_name PanelDialogo
extends PanelContainer

signal dialogo_iniciado
signal dialogo_terminado
signal linea_mostrada(hablante: String)

@onready var _etiqueta_texto: Label = $Contenido/Texto
@onready var _etiqueta_hablante: Label = $Contenido/Hablante

var _lineas: Array[String] = []
var _hablantes: Array[String] = []
var _indice_linea: int = 0
var _hablante_predeterminado: String = "NPC"


func esta_activo() -> bool:
	return not _lineas.is_empty()


func mostrar_dialogo(
	lineas: Array[String],
	hablantes: Array[String] = [],
	hablante_predeterminado: String = "NPC"
) -> bool:

	if esta_activo() or lineas.is_empty():
		return false

	_lineas = lineas.duplicate()
	_hablantes = hablantes.duplicate()
	_indice_linea = 0
	_hablante_predeterminado = hablante_predeterminado

	dialogo_iniciado.emit()

	_actualizar_linea()
	show()

	return true


func _actualizar_linea() -> void:
	_etiqueta_texto.text = _lineas[_indice_linea]

	_etiqueta_hablante.text = _hablante_predeterminado
	if _indice_linea < _hablantes.size() and not _hablantes[_indice_linea].strip_edges().is_empty():
		_etiqueta_hablante.text = _hablantes[_indice_linea]
	linea_mostrada.emit(_etiqueta_hablante.text)


func _al_pulsar_continuar() -> void:
	if not esta_activo():
		return

	_indice_linea += 1

	if _indice_linea < _lineas.size():
		_actualizar_linea()
		return

	hide()

	_lineas.clear()
	_hablantes.clear()

	dialogo_terminado.emit()
