## O vigia que não achou por onde dar a volta passa por cima da rocha: sobe rente à face, anda pelo alto e desce do outro
## lado. Só rocha (caminho_fora.rocha); numa árvore ou num muro ele nunca sobe. Roda no anfitrião; o convidado recebe a
## posição e o clipe (vigia.foto).
extends RefCounted

const CaminhoFora = preload("res://scripts/caminho_fora.gd")

const SUBIDA := 1.5  # m/s, parede acima
const PASSO := 1.1  # m/s, andando em cima dela
const DEGRAU := 0.35  # m: até aqui é um passo mais alto, acima disso escala
const FRENTE := 0.5  # m: onde olha se a rocha continua
const QUEDA := 14.0  # m/s²
## Depois disto (s) desiste, onde estiver.
const LIMITE := 14.0

var corpo: CharacterBody3D
var main
var ativa := false
## Subindo rente à face (senão, andando em cima ou descendo).
var na_parede := false
var _rumo := Vector3.ZERO
var _de := Vector3.ZERO
var _t := 0.0
var _cai := 0.0


func _init(c: CharacterBody3D, m) -> void:
	corpo = c
	main = m


## Começa a passar por cima da rocha em que encostou, na direção de `para`.
func comecar(para: Vector3) -> void:
	var d := para - corpo.global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	ativa = true
	na_parede = false
	_rumo = d.normalized()
	_de = corpo.global_position
	_t = 0.0
	_cai = 0.0


func parar() -> void:
	ativa = false
	na_parede = false


## Um passo. Devolve para onde o corpo olha.
func andar(delta: float) -> Vector3:
	_t += delta
	corpo.velocity = Vector3.ZERO
	var p := corpo.global_position
	var alto := _topo(p + _rumo * FRENTE)
	if alto == INF or _t > LIMITE:
		parar()  # o que vem adiante não é rocha: volta a procurar caminho
		return _rumo
	na_parede = alto > p.y + DEGRAU
	if na_parede:
		p.y += SUBIDA * delta
		_cai = 0.0
	else:
		p += _rumo * PASSO * delta
		var chao := _topo(p)
		if chao == INF:
			parar()
			return _rumo
		if chao >= p.y - 0.02:
			p.y = move_toward(p.y, chao, 2.5 * delta)
			_cai = 0.0
		else:
			_cai = maxf(_cai + QUEDA * delta, 1.0)
			p.y = maxf(chao, p.y - _cai * delta)
		var terra: float = main.relevo.altura_malha(p)
		if p.y < terra + 0.06 and Vector2(p.x - _de.x, p.z - _de.z).length() > 0.8:
			parar()
	corpo.global_position = p
	return _rumo


## Altura de onde se pisa em `p`: a rocha mais alta ou a terra (INF = há ali algo que não é rocha).
func _topo(p: Vector3) -> float:
	var terra: float = main.relevo.altura_malha(p)
	var r := terra
	var fora: Array[RID] = []
	for i in 4:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, terra + 9.0, p.z), Vector3(p.x, terra + 0.02, p.z), 16 | 64 | 256, fora)
		var a := corpo.get_world_3d().direct_space_state.intersect_ray(q)
		if a.is_empty():
			break
		if a["collider"] is CharacterBody3D:
			fora.append(a["rid"])
			continue
		if not CaminhoFora.rocha(a["collider"]):
			return INF
		r = maxf(r, a["position"].y)
		break
	return r
