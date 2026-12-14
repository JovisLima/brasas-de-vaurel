// Enfeites do cenário (MultiMesh: árvores, rochas, capim, sal...) com acabamento fosco.
// Ver scripts/fosco.gdshaderinc e assets/arte/arte_fosca.tres.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://scripts/fosco_corpo.gdshaderinc"
