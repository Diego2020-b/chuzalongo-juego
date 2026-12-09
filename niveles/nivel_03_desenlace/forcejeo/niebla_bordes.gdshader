shader_type canvas_item;
render_mode unshaded;

uniform float avance : hint_range(0.0, 1.0) = 0.0;

float ruido(vec2 celda) {
	return fract(sin(dot(celda, vec2(127.1, 311.7))) * 43758.5453);
}

float banco(vec2 punto) {
	vec2 celda = floor(punto);
	vec2 peso = smoothstep(vec2(0.0), vec2(1.0), fract(punto));
	float a = mix(ruido(celda), ruido(celda + vec2(1.0, 0.0)), peso.x);
	float b = mix(ruido(celda + vec2(0.0, 1.0)), ruido(celda + vec2(1.0, 1.0)), peso.x);
	return mix(a, b, peso.y);
}

void fragment() {
	vec2 resolucion = 1.0 / SCREEN_PIXEL_SIZE;
	float pixel = max(2.0, floor(resolucion.y / 180.0));
	vec2 punto = floor(UV * resolucion / pixel) * pixel / resolucion;
	vec2 borde = min(punto, 1.0 - punto);
	float distancia = min(borde.x, borde.y);
	float deriva = TIME * 0.45;
	float nubes = banco(punto * vec2(10.0, 8.0) + vec2(deriva, -deriva * 0.30));
	float remolinos = banco(punto * vec2(23.0, 25.0) - vec2(deriva, 0.0));
	float frente = avance * 0.27 - distancia + (nubes - 0.5) * 0.13 + (remolinos - 0.5) * 0.04;
	float densidad = smoothstep(-0.025, 0.16, frente) * (0.65 + nubes * 0.35);
	float opacidad = floor(densidad * 9.0) / 9.0;
	vec3 color_niebla = mix(vec3(0.075, 0.09, 0.145), vec3(0.23, 0.27, 0.35), nubes);
	COLOR = vec4(color_niebla, opacidad * smoothstep(0.0, 0.24, avance) * 0.82);
}
