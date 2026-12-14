// Igual a fosco.gdshader, para malhas de dois lados (folhas, capim).
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://scripts/fosco_corpo.gdshaderinc"
