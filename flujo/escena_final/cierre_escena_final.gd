extends "res://flujo/escena_narrativa.gd"

const DURACION_ULTIMA_IMAGEN := 4.0

@onready var corte_negro: ColorRect = $CorteNegro
@onready var impacto_final: AudioStreamPlayer = $ImpactoFinal


func _mostrar_pagina() -> void:
	super._mostrar_pagina()
	if indice + 1 == paginas.size():
		continuar.hide()
		_reproducir_cierre()


func _avanzar() -> void:
	if indice + 1 < paginas.size():
		super._avanzar()


func _reproducir_cierre() -> void:
	await get_tree().create_timer(DURACION_ULTIMA_IMAGEN, false).timeout
	corte_negro.show()
	reproductor_musica.stop()
	if efecto_activo:
		efecto_activo.stop()
	if impacto_final.stream:
		impacto_final.play()
		await impacto_final.finished
	get_tree().change_scene_to_file(escena_siguiente)
