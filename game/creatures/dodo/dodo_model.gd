class_name DodoModel
extends RefCounted
## Placeholder dodo from primitives: round grey body, pale tail tuft, large hooked beak,
## yellow legs. About 70 cm tall. Faces -Z.

const BODY := Color(0.48, 0.47, 0.45)
const TAIL := Color(0.85, 0.83, 0.76)
const BEAK := Color(0.72, 0.68, 0.45)
const BEAK_TIP := Color(0.45, 0.4, 0.25)
const LEGS := Color(0.85, 0.72, 0.25)
const EYE := Color(0.9, 0.8, 0.3)


static func build(root: Node3D) -> void:
	var M := PlaceholderMeshes
	M.add(root, M.sphere(0.3), BODY, Vector3(0, 0.45, 0.02), Vector3.ZERO, Vector3(1, 0.95, 1.2))
	M.add(root, M.sphere(0.12), TAIL, Vector3(0, 0.55, 0.36))
	M.add(root, M.capsule(0.09, 0.32), BODY, Vector3(0, 0.72, -0.2), Vector3(-25, 0, 0))
	M.add(root, M.sphere(0.13), BODY, Vector3(0, 0.88, -0.28))
	M.add(root, M.cylinder(0.02, 0.075, 0.26), BEAK, Vector3(0, 0.86, -0.46), Vector3(-90, 0, 0))
	M.add(root, M.sphere(0.045), BEAK_TIP, Vector3(0, 0.83, -0.58))
	for side in [-1.0, 1.0]:
		M.add(root, M.sphere(0.022), EYE, Vector3(0.1 * side, 0.92, -0.33))
		M.add(root, M.sphere(0.1), BODY.darkened(0.15), Vector3(0.27 * side, 0.5, 0.05), Vector3.ZERO, Vector3(0.4, 0.8, 1.2))
		M.add(root, M.cylinder(0.025, 0.03, 0.22), LEGS, Vector3(0.1 * side, 0.12, 0.02))
		M.add(root, M.box(Vector3(0.08, 0.02, 0.12)), LEGS, Vector3(0.1 * side, 0.01, -0.03))
