extends GutTest
## get_height must follow the ground between 4 m vertices (bilinear), not step.

const SCENE := preload("res://terrain/grand_port.tscn")

var slice: Node3D


func before_all() -> void:
	slice = SCENE.instantiate()
	add_child(slice)
	await wait_process_frames(2)


func after_all() -> void:
	slice.free()


func test_height_between_vertices_is_interpolated() -> void:
	# A ~50 degree slope east of Lion Mountain: heights at 18168 and 18172 differ by ~3 m.
	var a: float = slice.get_height(18168.0, 13186.0)
	var b: float = slice.get_height(18172.0, 13186.0)
	var mid: float = slice.get_height(18170.0, 13186.0)
	assert_gt(absf(b - a), 1.0)
	assert_almost_eq(mid, (a + b) / 2.0, 0.05)


func test_vertex_heights_are_unchanged() -> void:
	var raw: float = slice.terrain.data.get_height(Vector3(18168.0, 0.0, 13188.0))
	assert_almost_eq(slice.get_height(18168.0, 13188.0), raw, 0.01)


func test_outside_the_slice_is_open_sea() -> void:
	assert_eq(slice.get_height(-50000.0, 0.0), slice.OPEN_SEA_DEPTH)
