class_name TableUiConfig
extends Resource
## Presentation numbers for the table HUD (docs/design/ui-table.md).
## The simulation never reads this resource.

const PATH: String = "res://data/ui/table_hud.tres"

## How long a dice group tumbles before the rolled faces are shown.
@export_range(0.0, 3.0, 0.05, "suffix:s") var tumble_seconds: float = 0.5


static func load_default() -> TableUiConfig:
	var res: Resource = load(PATH)
	var cfg: TableUiConfig = res as TableUiConfig
	return cfg if cfg != null else TableUiConfig.new()
