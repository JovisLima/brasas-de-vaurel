// As mesmas peças se desfazendo com o corpo na morte.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define MORTE
#include "res://scripts/vfx/colosso_peca.gdshaderinc"
