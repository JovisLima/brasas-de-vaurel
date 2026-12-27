// Nível de detalhe sem pulo (LOD), usado por fosco_corpo.gdshaderinc e pelos paredões (lajes.gd). Cada cópia mede a
// distância até a câmera do jogo (a mesma também no passe de sombra) e daí saem as duas coisas:
// - troca: na faixa entre as duas distâncias, a malha de perto e a de longe se completam ponto a ponto (uma desenha o
//   que a outra deixa), sem transparência. Fora da faixa, a malha que não vale recolhe os vértices e a placa não
//   desenha nada dela;
// - ralo: folhagem miúda vai encolhendo para o chão com a distância, cada pé na sua vez, até sobrar RALO_PISO deles.
// Inclua fosco.gdshaderinc antes (fosco_bayer).

// x e y = onde a troca começa e termina (m); z = 1 na malha de perto, 2 na de longe, 0 desliga
uniform vec3 troca = vec3(0.0);
// x e y = onde somem os primeiros pés e onde somem os últimos (m); y = 0 desliga
uniform vec2 ralo = vec2(0.0);
const float RALO_PISO = 0.5;
varying flat float v_troca;

float troca_parte(vec3 centro, vec3 camera) {
	return troca.z < 0.5 ? 0.0 : clamp((distance(centro, camera) - troca.x) / max(troca.y - troca.x, 0.01), 0.0, 1.0);
}

// 0 = nesta distância a peça é toda da outra malha
float troca_vale(float parte) {
	return (troca.z > 0.5 && troca.z < 1.5 && parte >= 1.0) || (troca.z > 1.5 && parte <= 0.0) ? 0.0 : 1.0;
}

bool troca_apaga(float parte, vec2 ponto) {
	if (troca.z < 0.5) {
		return false;
	}
	bool de_longe = parte > fosco_bayer(ponto);
	return troca.z < 1.5 ? de_longe : !de_longe;
}

// 1 = tamanho normal, 0 = sumiu
float ralo_escala(vec3 pe, vec3 camera) {
	if (ralo.y <= 0.0) {
		return 1.0;
	}
	float sorte = fract(sin(dot(floor(pe.xz * 8.0), vec2(12.9898, 78.233))) * 43758.5453);
	if (sorte < RALO_PISO) {
		return 1.0;
	}
	float some = mix(ralo.y, ralo.x, (sorte - RALO_PISO) / (1.0 - RALO_PISO));
	return 1.0 - smoothstep(some - 5.0, some, distance(pe, camera));
}
