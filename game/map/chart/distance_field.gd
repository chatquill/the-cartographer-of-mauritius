class_name DistanceField
extends RefCounted
## Approximate distance (in grid cells) from every cell to the nearest set cell
## (two-pass chamfer). Used for the sea-side water-lining and open-sea placement.

const FAR := 1.0e6
const DIAG := 1.4142


static func from_mask(mask: PackedByteArray, w: int, h: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	for i in d.size():
		d[i] = 0.0 if mask[i] != 0 else FAR
	for y in h:
		for x in w:
			var i := y * w + x
			var v := d[i]
			if x > 0: v = minf(v, d[i - 1] + 1.0)
			if y > 0:
				v = minf(v, d[i - w] + 1.0)
				if x > 0: v = minf(v, d[i - w - 1] + DIAG)
				if x < w - 1: v = minf(v, d[i - w + 1] + DIAG)
			d[i] = v
	for y in range(h - 1, -1, -1):
		for x in range(w - 1, -1, -1):
			var i := y * w + x
			var v := d[i]
			if x < w - 1: v = minf(v, d[i + 1] + 1.0)
			if y < h - 1:
				v = minf(v, d[i + w] + 1.0)
				if x < w - 1: v = minf(v, d[i + w + 1] + DIAG)
				if x > 0: v = minf(v, d[i + w - 1] + DIAG)
			d[i] = v
	return d
