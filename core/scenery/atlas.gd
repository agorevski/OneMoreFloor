extends RefCounted

# The opening tower uses the original full-size layers and procedural masonry.
# Later locations share a row-major 3x3 layout and one ledge strip per slot.
const TOWERS := {
	"Abandoned Tower": [-1, "151349", "f58986"],
	"Industrial Tower": [0, "181f39", "ec8c56"],
	"Neon Tower": [1, "1c1049", "e445b1"],
	"Frozen Tower": [2, "11295a", "79c8e6"],
	"Haunted Tower": [3, "10132d", "5ea996"],
	"Sky Tower": [4, "294584", "f5b1aa"],
	"Volcano Tower": [5, "301240", "f96238"],
	"Clockwork Tower": [6, "30203e", "ec9850"],
	"Space Tower": [7, "080c30", "483872"],
	"The Summit": [8, "341759", "f4b664"],
}


static func slot(theme_name: String) -> int:
	return TOWERS[theme_name][0] if TOWERS.has(theme_name) else -1


static func region(texture: Texture2D, index: int) -> Rect2:
	var size := texture.get_size() / 3
	return Rect2(Vector2(index % 3, floori(index / 3.0)) * size, size)
