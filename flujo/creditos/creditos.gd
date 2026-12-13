extends Control

@export_range(10.0, 150.0, 1.0) var velocidad_desplazamiento := 44.0

@onready var ventana_creditos: Control = $VentanaCreditos
@onready var lamina: RichTextLabel = $VentanaCreditos/Lamina

var recorrido := 0.0


func _ready() -> void:
	$Volver.grab_focus()
	_actualizar_posicion()


func _process(delta: float) -> void:
	var altura_ventana := ventana_creditos.size.y
	var recorrido_final := maxf(0.0, altura_ventana * 0.5 + lamina.size.y - 30.0)
	recorrido = minf(recorrido + velocidad_desplazamiento * delta, recorrido_final)
	_actualizar_posicion()


func _actualizar_posicion() -> void:
	lamina.position.y = ventana_creditos.size.y - recorrido


func _volver() -> void:
	TransicionEscenas.cambiar("res://flujo/menu_principal/MenuPrincipal.tscn")
