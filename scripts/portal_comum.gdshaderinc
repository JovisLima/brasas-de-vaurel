// Miolo dos portais de energia (scripts/portal_vfx.gd), no conceito do vídeo de referência: um desenho de
// energia lido em volta de um centro (ângulo, log do raio) que gira e escorre para dentro, em duas
// profundidades com paralaxe. Tudo sai de uma textura só (assets/efeitos/fx_energia.png: R névoa, G fios,
// B raios). Quem inclui define FORMA:
//   0 = arco: enche o vão de um arco de pedra      1 = solto: oval com fitas girando por fora
//   2 = vazio: disco escuro com anéis finos e fumaça preta em volta (a Fenda)
// A cor sai em alfa pré-multiplicado: ALPHA tampa o que está atrás (lê de dia) e ALBEDO soma a luz.
#include "res://scripts/portal_vortice.gdshaderinc"

uniform vec3 cor : source_color = vec3(1.0, 0.4, 0.08);        // corpo da energia, saturada
uniform vec3 cor_clara : source_color = vec3(1.0, 0.85, 0.6);  // cristas e miolo
uniform vec3 cor_media : source_color = vec3(0.55, 0.1, 0.03);  // meio-tom, puxado para o lado frio da cor
uniform vec3 cor_funda : source_color = vec3(0.08, 0.015, 0.02);  // fundo do vórtice
uniform vec2 meio = vec2(0.92, 1.42);   // metade da largura e da altura do vão, em metros
uniform float raio = 1.0;               // metros de uma "volta" do vórtice
uniform float estica = 1.3;             // o vórtice é mais alto que largo: visto de cima ele fecha em círculo
uniform float gira = 1.0;               // sentido (1 ou -1)
uniform float ritmo = 1.0;
uniform float semente = 0.0;
uniform float abertura = 1.0;           // 0 fechado, 1 aberto (nasce como um risco de luz)
uniform float pulso = 0.0;              // 1 → 0 quando alguém atravessa: onda do meio para a beira

varying vec2 lugar;      // metros no plano do portal
varying vec3 olho;       // câmera no espaço do portal

void vertex() {
	lugar = VERTEX.xy;
	olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float ruido1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
