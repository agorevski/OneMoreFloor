extends RefCounted

const PALETTE := {
	"d": Color("100f29"), "w": Color("fffbe2"), "r": Color("ff4259"),
	"b": Color("3879c8"), "y": Color("ffb774"), "g": Color("34dfb2"),
	"p": Color("a568ed"), "s": Color("92b8dc"), "n": Color("453669"),
	"a": Color("ffbf3a"), "t": Color("1e907e"), "m": Color("aaffda"),
	"c": Color("ac2850"), "h": Color("ff8641"), "f": Color("ffe0a8"),
}

# Nine rows of head and torso; the shared animator adds hands and feet.
const DEFINITIONS := {
	"Rookie": {
		"description": "+20 ms jump buffer", "buffer": 0.020,
		"hand": "y", "foot": "w",
		"pixels": [
			"..mggg...",
			".mgttggg.",
			".gtnaawaa",
			".tnyffff.",
			".tnfdfdf.",
			".ttydfdf.",
			".crrrrah.",
			"..tbmgb..",
			"..nnafn..",
		],
	},
	"Ninja": {
		"description": "+4% air control", "air": 0.04,
		"hand": "n", "foot": "r",
		"pixels": [
			"...pppn..",
			"..pnnnnn.",
			".pnnndnn.",
			".chrrraa.",
			".nndwwwm.",
			".nnddmdm.",
			".crrrrha.",
			"..pnnan..",
			"..ndann..",
		],
	},
	"Robot": {
		"description": "+5 px coin magnet", "magnet": 5.0,
		"hand": "y", "foot": "s",
		"pixels": [
			"....r....",
			"....s....",
			".swwwwws.",
			"asnddddda",
			"hsndmmdma",
			".nswwsss.",
			".crrrrha.",
			"..swggs..",
			"..nsssn..",
		],
	},
	"Ghost": {
		"description": "+25 ms ledge grace", "grace": 0.025,
		"hand": "g", "foot": "g",
		"pixels": [
			"...www...",
			"..wwwww..",
			".mwwwwww.",
			".gwwdwwd.",
			".gmwdwwd.",
			".gmwwffw.",
			".crrrrha.",
			".gmwwwwm.",
			".tgmmwgg.",
		],
	},
	"Astronaut": {
		"description": "+6 px/s jump power", "jump": 6.0,
		"hand": "w", "foot": "b",
		"pixels": [
			"..wwwww..",
			".wwbbbbw.",
			".wbgmgnw.",
			"swgmtdnw.",
			"swbtnddw.",
			".swwwwws.",
			"bcrrrrha.",
			"bswbgaw..",
			"..sssss..",
		],
	},
	"Wizard": {
		"description": "+1 starting coin", "start": 1,
		"hand": "y", "foot": "p",
		"pixels": [
			".app.....",
			"...ppn...",
			"..ppnnn..",
			"..nnawn..",
			"pppaaaapp",
			"..ndmmdm.",
			".crrrrha.",
			"..pwwwp..",
			"..nnswn..",
		],
	},
}


static func definition(character: String) -> Dictionary:
	return DEFINITIONS.get(character, DEFINITIONS.Rookie)
