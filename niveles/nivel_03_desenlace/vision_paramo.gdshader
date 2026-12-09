shader_type canvas_item;
render_mode unshaded;

uniform sampler2D paramo : source_color, filter_nearest, repeat_disable;
uniform sampler2D atlas_chuzalongo : source_color, filter_nearest, repeat_disable;
uniform vec4 modulate_chuzalongo : source_color = vec4(0.81, 0.84, 0.90, 1.0);
uniform vec2 centro = vec2(810.0, 310.0);
uniform float zoom = 0.65;
uniform float inclinacion = 0.0;
uniform float tiempo = 0.0;
uniform float exposicion = 0.9;
uniform float niebla = 0.12;
uniform float rastro = 0.0;
uniform float figura = 0.0;
uniform float fotograma = 0.0;
uniform float tamano_figura = 164.0;
uniform vec2 desplazamiento_figura = vec2(0.0);
uniform float giro_figura = 0.0;
uniform float distorsion = 0.0;

const vec2 CUADRO = vec2(480.0, 270.0);
const vec2 TAM_PARAMO = vec2(1584.0, 672.0);
const float LADO_CELDA = 512.0;

float azar(vec2 celda) {
	uvec2 indice = uvec2(ivec2(floor(celda)));
	uint valor = indice.x * 1597334677u ^ indice.y * 3812015801u;
	valor ^= valor >> 16u;
	valor *= 2246822519u;
	valor ^= valor >> 13u;
	return float(valor & 65535u) / 65535.0;
}

float ruido(vec2 p) {
	vec2 celda = floor(p);
	vec2 mezcla = fract(p);
	mezcla = mezcla * mezcla * (3.0 - 2.0 * mezcla);
	return mix(mix(azar(celda), azar(celda + vec2(1.0, 0.0)), mezcla.x),
		mix(azar(celda + vec2(0.0, 1.0)), azar(celda + vec2(1.0)), mezcla.x), mezcla.y);
}

vec4 retrato(vec2 punto) {
	float fila = floor(fotograma / 3.0);
	vec2 origen_celda = vec2(mod(fotograma, 3.0), fila) * LADO_CELDA;
	// La primera fila termina antes de la cuadrícula. El pelo de abajo invade esas últimas filas.
	vec2 tam_celda = vec2(LADO_CELDA, mix(506.0, LADO_CELDA, fila));
	float susto = step(4.5, fotograma);
	vec2 anclaje = clamp((vec2(793.0, 249.0) - centro) * zoom, vec2(-43.0, -16.0), vec2(43.0, 16.0));
	// Deja más aire arriba al inicio y reduce el descenso cuando el retrato crece.
	float descenso = mix(16.0, 9.0, smoothstep(190.0, 240.0, tamano_figura));
	anclaje.y = mix(clamp(anclaje.y, -8.0, 8.0) + descenso, (anclaje.y + 12.0) * 0.18, susto);
	anclaje.x *= 1.0 - susto * 0.82;
	float c = cos(giro_figura);
	float s = sin(giro_figura);
	vec2 giro = mat2(vec2(c, s), vec2(-s, c)) * (punto - anclaje - desplazamiento_figura * 1.6);
	float tam = mix(tamano_figura, 382.0, susto);
	vec2 arte = giro * (LADO_CELDA / tam) + mix(vec2(256.0, 240.0), vec2(327.0, 290.0), susto);

	vec2 texel = floor(clamp(arte, vec2(0.0), tam_celda - 1.0)) + 0.5;
	vec2 tam_atlas = vec2(textureSize(atlas_chuzalongo, 0));
	vec4 personaje = texture(atlas_chuzalongo, (origen_celda + texel) / tam_atlas);

	// El alfa disuelve los cortes de hombros y pelo sin suavizar los píxeles del rostro.
	float laterales = smoothstep(0.0, 16.0, arte.x)
		* smoothstep(0.0, mix(17.0, 41.0, susto), tam_celda.x - arte.x);
	float superior = smoothstep(0.0, mix(14.0, 29.0, susto), arte.y);
	float hombros = 1.0 - smoothstep(mix(391.0, 430.0, susto), tam_celda.y - 2.0, arte.y);
	float alfa = personaje.a * laterales * superior * hombros * figura * modulate_chuzalongo.a;

	vec2 luz = (arte - mix(vec2(266.0, 235.0), vec2(325.0, 267.0), susto)) / vec2(224.0, 203.0);
	float exposicion_figura = mix(0.53, 0.83, susto) + 0.35 * exp(-dot(luz, luz));
	return vec4(personaje.rgb * modulate_chuzalongo.rgb * exposicion_figura, alfa);
}

void fragment() {
	vec2 pixel = floor(UV * CUADRO) + 0.5;
	vec2 vista = (pixel / CUADRO - 0.5) * 2.0;
	vec2 punto = pixel - CUADRO * 0.5;
	float banda = azar(vec2(floor(pixel.y / 7.0), floor(tiempo * 33.0)));
	float desplazamiento_banda = distorsion * (step(0.56, banda) * (banda - 0.76) * 53.0 + vista.x * vista.y * 3.2);
	float c = cos(inclinacion);
	float s = sin(inclinacion);
	mat2 rotacion = mat2(vec2(c, s), vec2(-s, c));
	vec2 paisaje = centro + rotacion * (punto + vec2(desplazamiento_banda, 0.0)) / zoom;
	vec3 fondo = texture(paramo, paisaje / TAM_PARAMO).rgb;

	// La luz recorre las huellas que ya están pintadas en el páramo.
	float huellas = exp(-dot(pow(abs((paisaje - vec2(766.0, 519.0)) / vec2(89.0, 160.0)), vec2(2.0)), vec2(1.0)));
	float luminancia = dot(fondo, vec3(0.299, 0.587, 0.114));
	fondo *= vec3(0.94, 0.99, 1.06) * exposicion;
	fondo += vec3(0.14, 0.119, 0.085) * huellas * rastro * smoothstep(0.11, 0.33, luminancia);

	if (figura > 0.0) {
		float ondas = sin(pixel.y * 0.077 + tiempo * 31.0) * distorsion * 3.6;
		float corte_banda = desplazamiento_banda * mix(0.14, 0.60, step(4.5, fotograma));
		vec4 personaje = retrato(rotacion * (punto + vec2(ondas + corte_banda, 0.0)));
		fondo = mix(fondo, personaje.rgb, personaje.a);
	}

	vec2 bruma_uv = floor(pixel / 2.0) * 2.0 / CUADRO;
	float bruma = ruido(bruma_uv * vec2(5.0, 12.0) + vec2(-tiempo * 0.19, tiempo * 0.05));
	bruma = bruma * 0.74 + ruido(bruma_uv * vec2(12.0, 25.0) + vec2(-tiempo * 0.31, 8.9)) * 0.26;
	float velo = smoothstep(0.35, 0.82, bruma) * niebla * (0.5 + 0.5 * sin(bruma_uv.y * 2.8 + 0.3));
	fondo = mix(fondo, vec3(0.36, 0.40, 0.46) * (0.6 + 0.4 * exposicion), velo);
	float periferia = smoothstep(0.21, 1.55, dot(vista * vec2(0.86, 1.0), vista * vec2(0.86, 1.0)));
	fondo *= 1.0 - periferia * (0.36 + 0.34 * (1.0 - exposicion));
	fondo += (azar(pixel + floor(tiempo * 9.0)) - 0.5) * (0.006 + distorsion * 0.017) * (0.35 + luminancia);
	COLOR = vec4(max(fondo, vec3(0.0)), 1.0);
}
