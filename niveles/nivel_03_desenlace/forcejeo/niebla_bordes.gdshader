shader_type canvas_item;
render_mode unshaded;

#include "res://niveles/nivel_03_desenlace/bruma.gdshaderinc"

uniform float avance : hint_range(0.0, 1.0) = 0.0;
uniform float entrada : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float espesor = mix(0.8, 3.4, avance) * entrada;
	COLOR = bruma_radial(UV, 1.0 / SCREEN_PIXEL_SIZE, TIME, avance, espesor);
}
