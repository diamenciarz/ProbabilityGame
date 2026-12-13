class_name GloamClapperConfig
extends Resource
## UI numbers for Old Gloam's clapper. The fight reads this until boss data
## carries the same fields. It is not a simulation rule.

const PATH: String = "res://ui/fight/gloam_clapper_config.tres"

## Rim speed divided by the speed at the bottom of the swing.
## 1 is a straight swing at constant speed.
@export_range(0.0, 1.0, 0.01) var rim_speed_ratio: float = 0.75


static func load_default() -> GloamClapperConfig:
	if ResourceLoader.exists(PATH):
		var cfg: GloamClapperConfig = load(PATH) as GloamClapperConfig
		if cfg != null:
			return cfg
	return GloamClapperConfig.new()
