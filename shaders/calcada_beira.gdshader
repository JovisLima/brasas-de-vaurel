// A beira do calçamento da vila: pedras que faltam ou ficaram sozinhas, terra e pedrisco que se desfazem na grama.
// Transparente de verdade, como a beira das estradas (estrada.gdshader); vila_arte.gd a desenha antes dos outros
// transparentes, para sombras de contato, pegadas e avisos caírem por cima. Tudo está em calcada.gdshaderinc.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#define BEIRA_VIVA
#include "res://shaders/calcada.gdshaderinc"
