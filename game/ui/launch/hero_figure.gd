class_name HeroFigure
extends Node3D
## A hero outside a match: breathes, and shows off when asked. Faces the camera (+Z).

## Clips shown one after the other, per hero.
const POSES: Dictionary[StringName, Array] = {
	&"pyra": [&"cast_ranged", &"cast_self", &"ult_pyra"], &"kael": [&"ult_kael", &"shield_bash", &"melee_light"],
	&"warden": [&"cast_self", &"cast_ranged", &"ult_warden"], &"shade": [&"melee_light", &"ult_shade", &"cast_self"],
	&"nyra": [&"cast_ranged", &"ult_nyra", &"cast_self"],
	&"morgrave": [&"cleave", &"ult_morgrave", &"waltz"],
	&"aela": [&"cast_ranged", &"cast_self", &"ult_aela"], &"ren": [&"melee_light", &"waltz", &"ult_ren"]}
const BLEND: float = 0.2

var hero: StringName
var _clips: AnimationPlayer
var _parts: Array[MeshInstance3D] = []
var _next: int = 0


## A silhouette for the heroes that can't be played yet.
static func create(id: StringName, silhouette: bool = false) -> HeroFigure:
	var figure: HeroFigure = HeroFigure.new()
	figure.hero = id
	var body: Node3D = CharacterAssembler.build(id)
	figure.add_child(body)
	# CharacterAssembler turns the body away from the camera, for the board.
	body.rotation.y = 0.0
	figure._clips = CharacterAssembler.animations_of(body)
	figure._parts = CharacterAssembler.meshes_of(body)
	figure._clips.animation_finished.connect(func(clip: StringName) -> void:
		if clip != &"death":
			figure._clips.play(&"idle_ready", BLEND))
	figure._clips.play(&"idle_ready")
	if silhouette:
		var shadow: StandardMaterial3D = Toon.flat(Color("070c11"))
		for part: MeshInstance3D in figure._parts:
			part.material_override = shadow
	return figure


func show_off() -> void:
	var poses: Array = POSES.get(hero, [])
	if poses.is_empty() or _clips.current_animation in poses:
		return
	_clips.play(poses[_next % poses.size()], BLEND)
	_next += 1


func play(clip: StringName) -> void:
	_clips.play(clip, BLEND)


## Stands up again after a fall.
func revive() -> void:
	if _clips.assigned_animation == &"death":
		_clips.play(&"idle_ready")


func fade_in(duration: float) -> void:
	_fade_to(0.0, 1.0, duration)


func fade_out_and_free(duration: float) -> void:
	_fade_to(1.0, 0.0, duration).tween_callback(queue_free)


func _fade_to(from: float, to: float, duration: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_method(_set_fade, from, to, duration)
	return tween


func _set_fade(value: float) -> void:
	for part: MeshInstance3D in _parts:
		Toon.fade(part, value)
