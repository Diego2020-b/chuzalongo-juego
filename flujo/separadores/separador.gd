@tool
extends Control

const DECENAS_ROMANAS := ["", "X", "XX", "XXX", "XL", "L", "LX", "LXX", "LXXX", "XC"]
const UNIDADES_ROMANAS := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]

@export_range(1, 99) var numero := 1:
	set(valor):
		numero = valor
		_actualizar_textos()
@export var subtitulo := "":
	set(valor):
		subtitulo = valor
		_actualizar_textos()
@export_file("*.tscn") var escena_siguiente: String


func _ready() -> void:
	_actualizar_textos()
	if not Engine.is_editor_hint():
		$Centro/Contenido/Continuar.grab_focus()


func _actualizar_textos() -> void:
	if not is_node_ready():
		return
	var romano: String = DECENAS_ROMANAS[floori(numero / 10.0)] + UNIDADES_ROMANAS[numero % 10]
	$Centro/Contenido/Titulo.text = "Capítulo %s" % romano
	$Centro/Contenido/Subtitulo.text = subtitulo


func _continuar() -> void:
	TransicionEscenas.cambiar(escena_siguiente)
