class_name ViewSettings
extends RefCounted
## Display choices kept between sessions. They never change the match.

enum Quality { LOW, MEDIUM, HIGH }

const SECTION: String = "view"
## Per quality. Costs measured in docs/17, M2-02: shadows first, then resolution.
const SHADOW_SIZE: Array[int] = [1024, 2048, 4096]
const SHADOW_FILTER: Array[RenderingServer.ShadowQuality] = [
	RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
const SMOOTHING: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
const RESOLUTION: Array[float] = [0.75, 1.0, 1.0]

## Tests use another file.
static var path: String = "user://settings.cfg"
static var quality: Quality = Quality.MEDIUM
## 3D board without decoration.
static var tactical: bool = false


static func read() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) == OK:
		quality = clampi(int(file.get_value(SECTION, "quality", quality)), 0, Quality.size() - 1) as Quality
		tactical = bool(file.get_value(SECTION, "tactical", tactical))


static func write() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value(SECTION, "quality", quality)
	file.set_value(SECTION, "tactical", tactical)
	var error: Error = file.save(path)
	if error != OK:
		push_error("Can't write %s: %s" % [path, error_string(error)])


static func apply(viewport: Viewport) -> void:
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_SIZE[quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SHADOW_FILTER[quality])
	viewport.msaa_3d = SMOOTHING[quality]
	viewport.scaling_3d_scale = RESOLUTION[quality]
