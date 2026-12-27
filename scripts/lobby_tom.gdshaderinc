// O lobby usa a curva de tom "filmic" para a pele clara e o cabelo loiro não estourarem na luz. O que já vem
// pintado (o fundo e a névoa) passa antes por aqui, a mesma curva ao contrário, e sai na tela com a cor da pintura.
// As cores entram como estão no arquivo, sem `source_color`: a conta fica igual nos dois renderizadores.

const float BRANCO = 1.7;  // igual a BRANCO em palco_lobby.gd
const float FA = 0.88;
const float FB = 0.6;
const float FC = 0.1;
const float FD = 0.2;
const float FE = 0.01;
const float FF = 0.3;

// `tinta` = a cor que se quer ver na tela; `srgb` = OUTPUT_IS_SRGB. Devolve o ALBEDO.
// O nome não pode ser o de um uniform de quem inclui (`cor`, por exemplo): no Forward+ a Godot troca um pelo outro
// e o shader não compila; no modo de compatibilidade não aparece erro nenhum.
vec3 cor_pintada(vec3 tinta, bool srgb) {
	vec3 vista = clamp(tinta, 0.0, 1.0);
	vec3 luz = mix(pow((vista + 0.055) / 1.055, vec3(2.4)), vista / 12.92, lessThan(vista, vec3(0.04045)));
	float topo = (BRANCO * (FA * BRANCO + FC * FB) + FD * FE) / (BRANCO * (FA * BRANCO + FB) + FD * FF) - FE / FF;
	vec3 y = luz * topo + FE / FF;
	vec3 a = FA * (1.0 - y);
	vec3 b = FB * (FC - y);
	vec3 c = FD * (FE - y * FF);
	vec3 x = max((-b + sqrt(max(b * b - 4.0 * a * c, 0.0))) / (2.0 * a), 0.0);
	if (srgb) {
		x = mix(1.055 * pow(x, vec3(1.0 / 2.4)) - 0.055, x * 12.92, lessThan(x, vec3(0.0031308)));
	}
	return x;
}
