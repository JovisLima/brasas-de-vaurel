## Draco com alguém na sela: as asas abrem para os lados, por cima de qualquer animação, para não atravessarem as
## pernas e os braços do cavaleiro. `aberta` diz se há cavaleiro; abre e fecha aos poucos.
extends SkeletonModifier3D

## Quanto cada asa abre (rad): tomba para fora e gira a ponta para longe das costas.
const TOMBA := 0.42
const GIRA := 0.5
const TEMPO := 0.35

var aberta := false
var _k := 0.0


func _process_modification_with_delta(delta: float) -> void:
	_k = move_toward(_k, 1.0 if aberta else 0.0, delta / TEMPO)
	if _k <= 0.0:
		return
	var sk := get_skeleton()
	var u := smoothstep(0.0, 1.0, _k)
	for nome in ["asa_d_a", "asa_e_a"]:
		var osso := sk.find_bone(nome)
		if osso < 0:
			continue
		var pose := sk.get_bone_global_pose(osso)
		var lado := signf(sk.get_bone_global_rest(osso).origin.x)
		var giro := Basis(Vector3.UP, -lado * GIRA * u) * Basis(Vector3.BACK, -lado * TOMBA * u)
		sk.set_bone_global_pose(osso, Transform3D(giro * pose.basis, pose.origin))
