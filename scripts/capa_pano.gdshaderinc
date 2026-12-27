// Onde cada ponto do pano da capa está agora: capa_viva.glsl escreve as posições e as normais numa textura a cada quadro.
// Usado pelo pano (capa_viva.gdshader) e pela silhueta dele atrás das coisas (capa_silhueta.gdshader).
uniform bool viva = false;
uniform sampler2D posicoes : filter_nearest, repeat_disable;  // xyz = lugar (m); w = curvatura (1/m), + no fundo da dobra
uniform sampler2D normais : filter_nearest, repeat_disable;  // xyz = normal de fora; w = quanto o pano está esticado (1 = todo)
uniform float grossura = 0.002;
