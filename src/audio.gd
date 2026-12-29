class_name Audio
extends RefCounted

static var _cache: Dictionary = {}

static func stream(nm: String) -> AudioStream:
	if _cache.has(nm):
		return _cache[nm]
	var path := "res://audio/" + nm + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path)
		if s is AudioStreamWAV and nm.ends_with("_loop"):
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = w.data.size() / 2
	_cache[nm] = s
	return s

static func play_3d(parent: Node, pos: Vector3, nm: String, volume_db: float = 0.0) -> void:
	var s := stream(nm)
	if s == null or parent == null:
		return
	if not parent.is_inside_tree():
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.unit_size = 4.0
	p.max_distance = 40.0
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.position = pos
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

static func play_ui(parent: Node, nm: String, volume_db: float = 0.0) -> void:
	var s := stream(nm)
	if s == null or parent == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = volume_db
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

static func loop_player(parent: Node, nm: String, volume_db: float = -10.0, at := Vector3.ZERO) -> AudioStreamPlayer3D:
	var s := stream(nm)
	if s == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = volume_db
	p.unit_size = 6.0
	p.max_distance = 45.0
	p.position = at
	parent.add_child(p)
	p.play()
	return p
