extends Object
class_name SpellIcons

const ICON_PATHS: Dictionary = {
	&"paralyse": "res://assets/ui/spells/paralyse.svg",
	&"disarm": "res://assets/ui/spells/disarm.svg",
	&"decoy": "res://assets/ui/spells/decoy.svg",
	&"concealment": "res://assets/ui/spells/concealment.svg",
	&"blink": "res://assets/ui/spells/blink.svg",
	&"killing": "res://assets/ui/spells/killing.svg",
	&"light": "res://assets/ui/spells/light.svg",
	&"phase_swap": "res://assets/ui/spells/phase_swap.svg",
	&"extinguish": "res://assets/ui/spells/extinguish.svg",
}

const FALLBACK_ICON := "res://assets/ui/spells/light.svg"


static func get_icon(spell_id: StringName) -> Texture2D:
	var path: String = ICON_PATHS.get(spell_id, FALLBACK_ICON) as String
	if not ResourceLoader.exists(path):
		path = FALLBACK_ICON
	return load(path) as Texture2D
