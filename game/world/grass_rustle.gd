class_name GrassRustle
extends AudioStreamPlayer
## Soft rustle when the player moves through grass or undergrowth. The sound is generated
## here (filtered noise with leafy crackle), so there is nothing to download.

const SAMPLE_RATE := 22050
const LENGTH := 0.9
## Ground types that rustle (VegetationCatalog.Ground).
const RUSTLY := [VegetationCatalog.Ground.OPEN, VegetationCatalog.Ground.FOREST, VegetationCatalog.Ground.WET]
const MIN_SPEED := 0.6

var _cooldown := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	stream = make_rustle(1598)
	bus = &"Master"
	volume_db = -12.0


## Pink-ish noise shaped into a few short brushing bursts, with sparse crackles.
static func make_rustle(seed: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(SAMPLE_RATE * LENGTH)
	var data := PackedByteArray()
	data.resize(n * 2)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / n
		var env := pow(sin(PI * t), 1.5) * (0.6 + 0.4 * sin(t * 37.0) * sin(t * 13.0))
		var white := rng.randf_range(-1.0, 1.0)
		lp += 0.35 * (white - lp)        # take the hiss off
		lp2 += 0.6 * (lp - lp2)
		var crackle := (rng.randf_range(-1.0, 1.0) if rng.randf() < 0.004 else 0.0) * 0.8
		var v := clampf((lp - lp2 * 0.5) * 1.8 * env + crackle * env, -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 22000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	var p: CharacterBody3D = Game.player
	if p == null or Game.level == null or not Game.level.has_method("ground_texture"):
		return
	var speed := Vector2(p.velocity.x, p.velocity.z).length()
	if speed < MIN_SPEED or not p.is_on_floor() or _cooldown > 0.0:
		return
	var pos := p.global_position
	var tex: int = Game.level.ground_texture(pos.x, pos.z)
	if not VegetationCatalog.ground_of(tex, pos.y) in RUSTLY:
		return
	volume_db = linear_to_db(clampf(speed / 7.0, 0.15, 0.7)) - 6.0
	pitch_scale = _rng.randf_range(0.85, 1.2)
	play()
	_cooldown = clampf(2.2 / speed, 0.28, 0.8)
