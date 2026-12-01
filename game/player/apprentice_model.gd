class_name ApprenticeModel
extends RefCounted
## Placeholder apprentice (about 17, ship's cartographer): coat, satchel, wide-brimmed hat.
## Faces -Z. Replace with a Blender model later.

const COAT := Color(0.32, 0.22, 0.14)
const SHIRT := Color(0.85, 0.8, 0.68)
const SKIN := Color(0.86, 0.68, 0.55)
const HAT := Color(0.16, 0.12, 0.09)
const SATCHEL := Color(0.5, 0.33, 0.17)
const BREECHES := Color(0.25, 0.25, 0.28)


static func build(root: Node3D) -> void:
	var M := PlaceholderMeshes
	M.add(root, M.capsule(0.16, 0.85), BREECHES, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.6, 1, 1))
	M.add(root, M.capsule(0.27, 0.8), COAT, Vector3(0, 1.1, 0))
	M.add(root, M.box(Vector3(0.22, 0.3, 0.05)), SHIRT, Vector3(0, 1.28, -0.25))
	M.add(root, M.sphere(0.14), SKIN, Vector3(0, 1.6, 0))
	M.add(root, M.cylinder(0.3, 0.3, 0.03), HAT, Vector3(0, 1.72, 0))
	M.add(root, M.cylinder(0.12, 0.14, 0.14), HAT, Vector3(0, 1.8, 0))
	M.add(root, M.box(Vector3(0.08, 0.1, 0.06)), SKIN, Vector3(0, 1.6, -0.15))  # nose: shows facing
	M.add(root, M.box(Vector3(0.28, 0.24, 0.1)), SATCHEL, Vector3(0.22, 0.95, 0.12), Vector3(0, 0, 15))
	M.add(root, M.box(Vector3(0.04, 0.7, 0.03)), SATCHEL, Vector3(0.02, 1.25, 0.0), Vector3(0, 0, -35))
	for side in [-1.0, 1.0]:
		M.add(root, M.capsule(0.07, 0.6), COAT, Vector3(0.3 * side, 1.1, 0), Vector3(0, 0, 8 * side))
