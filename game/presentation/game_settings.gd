class_name GameSettings
extends RefCounted
## The player's choices, kept between sessions. They never change the rules.

enum Quality { LOW, MEDIUM, HIGH }

const SECTION: String = "view"
const PLAYER: String = "player"
## Duration of the animations: normal, fast, very fast.
const SPEEDS: Array[float] = [1.0, 0.6, 0.35]
## Per quality. Costs measured in docs/17, M2-02 and M2-20: shadows first, then resolution.
const SHADOW_SIZE: Array[int] = [1024, 1536, 4096]
## Medium: hard edges too. Soft ones cost 1.2 to 2 ms of the graphics chip, for a difference hard to see at 1536.
const SHADOW_FILTER: Array[RenderingServer.ShadowQuality] = [
	RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
## Medium smooths the edges with FXAA, after the picture: at 1080p MSAA 2x cost 3 ms of the graphics chip, FXAA about 2.
const SMOOTHING: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_4X]
const SCREEN_SMOOTHING: Array[Viewport.ScreenSpaceAA] = [
	Viewport.SCREEN_SPACE_AA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_DISABLED]
const RESOLUTION: Array[float] = [0.75, 1.0, 1.0]

## Tests use another file.
static var path: String = "user://settings.cfg"
static var quality: Quality = Quality.MEDIUM
## 3D board without decoration.
static var tactical: bool = false
static var fullscreen: bool = false
## No camera shake, no close-up, shorter stops.
static var reduce_motion: bool = false
## Column of the match: on the right instead of the left, wide instead of thin.
static var column_right: bool = false
static var column_wide: bool = false
## Index in SPEEDS.
static var speed: int = 0
static var use_timer: bool = true
## Empty until the player chooses one: the language of the system is used.
static var locale: String = ""
static var player_name: String = ""
## A new player starts with the hero rated easiest.
static var hero: StringName = &"kael"
## Style chosen for each hero: class id -> key of GameData.heroes. Nothing for the first style.
static var styles: Dictionary = {}
## A map, or MatchOptions.RANDOM_MAP.
static var map: StringName = &"random"
## BotLevel of the computer.
## A new player starts against the easiest level.
static var bot_level: int = BotLevel.APPRENTICE
## Last address typed to join a friend.



static func read() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	quality = clampi(_value(file, SECTION, "quality", quality), 0, Quality.size() - 1) as Quality
	speed = clampi(_value(file, SECTION, "speed", speed), 0, SPEEDS.size() - 1)
	tactical = _value(file, SECTION, "tactical", tactical)
	fullscreen = _value(file, SECTION, "fullscreen", fullscreen)
	reduce_motion = _value(file, SECTION, "reduce_motion", reduce_motion)
	column_right = _value(file, SECTION, "column_right", column_right)
	column_wide = _value(file, SECTION, "column_wide", column_wide)
	use_timer = _value(file, PLAYER, "use_timer", use_timer)
	locale = _value(file, PLAYER, "locale", locale)
	player_name = _value(file, PLAYER, "player_name", player_name)
	hero = StringName(_value(file, PLAYER, "hero", String(hero)))
	styles = _value(file, PLAYER, "styles", styles)
	map = StringName(_value(file, PLAYER, "map", String(map)))
	bot_level = clampi(_value(file, PLAYER, "bot_level", bot_level), BotLevel.APPRENTICE, BotLevel.MASTER)


## The saved value, or `current` if there is none of the right type.
static func _value(file: ConfigFile, section: String, key: String, current: Variant) -> Variant:
	var value: Variant = file.get_value(section, key, current)
	return value if typeof(value) == typeof(current) else current


static func write() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "quality", int(quality))
	file.set_value(SECTION, "speed", speed)
	file.set_value(SECTION, "tactical", tactical)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "reduce_motion", reduce_motion)
	file.set_value(SECTION, "column_right", column_right)
	file.set_value(SECTION, "column_wide", column_wide)
	file.set_value(PLAYER, "use_timer", use_timer)
	file.set_value(PLAYER, "locale", locale)
	file.set_value(PLAYER, "player_name", player_name)
	file.set_value(PLAYER, "hero", String(hero))
	file.set_value(PLAYER, "styles", styles)
	file.set_value(PLAYER, "map", String(map))
	file.set_value(PLAYER, "bot_level", bot_level)
	var error: Error = file.save(path)
	if error != OK:
		push_error("Can't write %s: %s" % [path, error_string(error)])


## The hero with the style chosen: a key of GameData.heroes.
static func hero_key(data: GameData) -> StringName:
	var key: StringName = StringName(str(styles.get(String(hero), hero)))
	return key if data.heroes.has(key) and data.heroes[key].id == hero else hero


static func time_scale() -> float:
	return SPEEDS[speed]


static func apply_window(window: Window) -> void:
	if DisplayServer.get_name() != "headless":
		window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED


static func apply(viewport: Viewport) -> void:
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOW_FILTER[quality])
	viewport.msaa_3d = SMOOTHING[quality]
	viewport.screen_space_aa = SCREEN_SMOOTHING[quality]
	viewport.scaling_3d_scale = RESOLUTION[quality]
