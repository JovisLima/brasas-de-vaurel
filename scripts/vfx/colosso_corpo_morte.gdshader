// A mesma pele se desfazendo em placas na morte (magia_profana.desintegrar troca o material por este).
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define MORTE
#include "res://scripts/vfx/colosso_corpo.gdshaderinc"
