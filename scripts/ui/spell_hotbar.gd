extends PanelContainer
class_name SpellHotbar

const SLOT_SCENE := preload("res://scenes/ui/SpellHotbarSlot.tscn")
const SpellIconsLib := preload("res://scripts/ui/spell_icons.gd")

@onready var _slot_row: HBoxContainer = $VBox/SlotRow
@onready var _spell_name_label: Label = %SpellNameLabel

var _caster: PlayerSpellCaster
var _slots: Array[PanelContainer] = []
var _name_hide_timer: Timer
var _name_tween: Tween


func _ready() -> void:
	_name_hide_timer = Timer.new()
	_name_hide_timer.one_shot = true
	_name_hide_timer.wait_time = 2.0
	_name_hide_timer.timeout.connect(_fade_spell_name)
	add_child(_name_hide_timer)
	if _spell_name_label != null:
		_spell_name_label.modulate.a = 0.0


func bind_caster(caster: PlayerSpellCaster) -> void:
	_caster = caster
	_build_slots()
	caster.spell_selected.connect(_on_spell_selected)
	caster.spell_cast.connect(_on_spell_cast)
	_on_spell_selected(caster.get_active_spell())


func _build_slots() -> void:
	for child: Node in _slot_row.get_children():
		child.queue_free()
	_slots.clear()
	if _caster == null:
		return

	for i: int in range(_caster.spells.size()):
		var spell: SpellBase = _caster.spells[i]
		var slot: PanelContainer = SLOT_SCENE.instantiate() as PanelContainer
		_slot_row.add_child(slot)
		if slot.has_method("setup"):
			slot.setup(i, SpellIconsLib.get_icon(spell.get_id()))
		_slots.append(slot)


func _process(_delta: float) -> void:
	if _caster == null:
		return
	for i: int in range(mini(_slots.size(), _caster.spells.size())):
		var spell: SpellBase = _caster.spells[i]
		var total: float = spell.get_cooldown()
		var remaining: float = _caster.get_cooldown_remaining(spell)
		var fraction: float = remaining / total if total > 0.0 else 0.0
		if _slots[i].has_method("set_cooldown_fraction"):
			_slots[i].set_cooldown_fraction(fraction)
		if _slots[i].has_method("set_affordable"):
			_slots[i].set_affordable(_caster.is_fp_affordable(spell))


func _on_spell_cast(spell: SpellBase, _context: SpellContext) -> void:
	if spell == _caster.get_active_spell():
		_show_spell_name(spell)


func _on_spell_selected(spell: SpellBase) -> void:
	if _caster == null:
		return
	var active_index: int = _caster.spells.find(spell)
	for i: int in range(_slots.size()):
		if _slots[i].has_method("set_selected"):
			_slots[i].set_selected(i == active_index)
	_show_spell_name(spell)


func _show_spell_name(spell: SpellBase) -> void:
	if _spell_name_label == null:
		return
	if spell == null:
		_spell_name_label.text = ""
		return
	_spell_name_label.text = _resolve_spell_label(spell)
	_spell_name_label.modulate.a = 1.0
	if _name_tween != null:
		_name_tween.kill()
		_name_tween = null
	if _name_hide_timer != null:
		_name_hide_timer.start()


func _fade_spell_name() -> void:
	if _spell_name_label == null:
		return
	if _name_tween != null:
		_name_tween.kill()
	_name_tween = create_tween()
	_name_tween.tween_property(_spell_name_label, "modulate:a", 0.0, 0.45)


func _resolve_spell_label(spell: SpellBase) -> String:
	if spell.has_method("get_toggle_name"):
		var player: Node = get_tree().get_first_node_in_group("player")
		if player != null:
			var camera: Camera3D = player.get_node_or_null("Head/Camera3D") as Camera3D
			if camera != null:
				var context: SpellContext = RaycastUtils.build_self_context(player as Node3D, camera)
				return spell.get_toggle_name(context)
	return spell.get_display_name()
