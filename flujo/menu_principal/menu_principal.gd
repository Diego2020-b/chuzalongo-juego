extends Control

const INTRODUCCION := "res://flujo/introduccion/Introduccion.tscn"
const CREDITOS := "res://flujo/creditos/Creditos.tscn"
const BUS_PRINCIPAL := 0

@onready var menu: VBoxContainer = $Centro/Menu
@onready var opciones: VBoxContainer = $Centro/Opciones
@onready var volumen: HSlider = $Centro/Opciones/Volumen

func _ready() -> void:
	$Centro/Menu/Jugar.grab_focus()
	var nivel := db_to_linear(AudioServer.get_bus_volume_db(BUS_PRINCIPAL))
	volumen.set_value_no_signal(0.0 if AudioServer.is_bus_mute(BUS_PRINCIPAL) else nivel * 100.0)


func _jugar() -> void:
	EstadoJuego.objetos.clear()
	TransicionEscenas.cambiar(INTRODUCCION)


func _abrir_creditos() -> void:
	TransicionEscenas.cambiar(CREDITOS)


func _abrir_opciones() -> void:
	menu.hide()
	opciones.show()
	volumen.grab_focus()


func _cerrar_opciones() -> void:
	opciones.hide()
	menu.show()
	$Centro/Menu/Opciones.grab_focus()


func _ajustar_volumen(valor: float) -> void:
	AudioServer.set_bus_mute(BUS_PRINCIPAL, is_zero_approx(valor))
	if valor > 0.0:
		AudioServer.set_bus_volume_db(BUS_PRINCIPAL, linear_to_db(valor / 100.0))
