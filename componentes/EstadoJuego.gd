extends Node

var objetos: Dictionary = {}


func obtener_objeto(id: String) -> void:
	if objetos.has(id):
		return

	objetos[id] = true
	print("Objeto obtenido: ", id)


func tiene_objeto(id: String) -> bool:
	return objetos.get(id, false)
