float azar_bruma(vec2 celda) {
	vec3 semilla = fract(vec3(celda.xyx) * vec3(0.1031, 0.11369, 0.13787));
	semilla += dot(semilla, semilla.yzx + 19.19);
	return fract((semilla.x + semilla.y) * semilla.z);
}

float ruido_bruma(vec2 punto) {
	vec2 celda = floor(punto);
	vec2 peso = fract(punto);
	peso = peso * peso * peso * (peso * (peso * 6.0 - 15.0) + 10.0);
	float arriba = mix(azar_bruma(celda), azar_bruma(celda + vec2(1.0, 0.0)), peso.x);
	float abajo = mix(azar_bruma(celda + vec2(0.0, 1.0)), azar_bruma(celda + vec2(1.0)), peso.x);
	return mix(arriba, abajo, peso.y);
}

vec4 bruma_radial(vec2 uv, vec2 tamano, float tiempo, float avance, float espesor) {
	// Las coordenadas conservan la forma circular al cambiar el aspecto de la vista.
	vec2 punto = (uv * 2.0 - 1.0) * tamano / length(tamano);
	vec2 viento = vec2(0.17, -0.047) * tiempo;
	vec2 flujo = punto * vec2(3.5, 5.5) - viento;
	vec2 ondulacion = vec2(ruido_bruma(flujo + vec2(9.4, 2.1)),
		ruido_bruma(flujo * 0.78 + vec2(-4.3, 6.7))) - 0.5;
	vec2 nube = flujo + ondulacion * 1.35;
	mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float bancos = ruido_bruma(nube) * 0.56
		+ ruido_bruma(giro * nube * 2.1 + vec2(6.7, 2.8)) * 0.29
		+ ruido_bruma(giro * nube * 4.3 + vec2(-3.1, 7.4)) * 0.15;
	float velos = ruido_bruma(punto * vec2(4.2, 10.0) - viento * 1.65 + ondulacion);

	float radio_despejado = mix(0.86, -0.20, avance);
	float distancia_frente = length(punto) - radio_despejado + (bancos - 0.5) * 0.27;
	float frente = smoothstep(-0.13, 0.30, distancia_frente);
	float densidad = (0.62 + 0.62 * bancos + 0.23 * velos) * frente;
	float opacidad = 1.0 - exp(-densidad * espesor);
	vec3 color = mix(vec3(0.24, 0.28, 0.34), vec3(0.56, 0.61, 0.65), bancos * 0.77 + velos * 0.23);
	return vec4(color, opacidad);
}
