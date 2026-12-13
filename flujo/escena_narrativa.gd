extends Control

@export var paginas: Array[PaginaNarrativa] = []
@export_file("*.tscn") var escena_siguiente: String
@export var texto_boton_final := "Continuar"
@export var musica_fondo: AudioStream

@onready var imagen: TextureRect = $Margen/Contenido/Imagen
@onready var hablante: Label = $Margen/Contenido/Dialogo/Texto/Hablante
@onready var texto: Label = $Margen/Contenido/Dialogo/Texto/Linea
@onready var continuar: Button = $Margen/Contenido/Dialogo/Texto/Continuar
@onready var reproductor_musica: AudioStreamPlayer = $MusicaFondo
@onready var efectos_imagen: Node = $EfectosImagen

var indice := 0
var efecto_activo: AudioStreamPlayer


func _ready() -> void:
	if musica_fondo:
		reproductor_musica.stream = musica_fondo
	if reproductor_musica.stream:
		reproductor_musica.play()
	_mostrar_pagina()
	continuar.grab_focus()


func _mostrar_pagina() -> void:
	var pagina: PaginaNarrativa = paginas[indice] if indice < paginas.size() else null
	imagen.texture = pagina.imagen if pagina else null
	hablante.text = pagina.hablante if pagina else ""
	hablante.visible = not hablante.text.is_empty()
	texto.text = pagina.texto if pagina else ""
	continuar.text = texto_boton_final if indice + 1 >= paginas.size() else "Continuar"
	if efecto_activo:
		efecto_activo.stop()
	efecto_activo = efectos_imagen.get_node_or_null("Imagen%d" % (indice + 1)) as AudioStreamPlayer
	if efecto_activo and imagen.texture and efecto_activo.stream:
		efecto_activo.play()


func _avanzar() -> void:
	if indice + 1 >= paginas.size():
		TransicionEscenas.cambiar(escena_siguiente)
		return
	indice += 1
	_mostrar_pagina()
