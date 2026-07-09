extends Node
class_name PlayerSpellCaster

signal spell_selected(spell: SpellBase)
signal spell_cast(spell: SpellBase, context: SpellContext)
signal spell_cast_failed(reason: String)

@export var spells: Array[SpellBase] = []

var active_index: int = 0
var _cooldowns: Dictionary = {}
var _wand: WandViewmodel
var _vitals: PlayerVitals


func _ready() -> void:
	set_process_unhandled_input(true)
	_wand = _find_wand()
	_vitals = _find_vitals()
	if not spells.is_empty():
		spell_selected.emit(get_active_spell())


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.pressed:
			if mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
				cycle_spell(-1)
				get_viewport().set_input_as_handled()
				return
			if mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				cycle_spell(1)
				get_viewport().set_input_as_handled()
				return

	for i: int in range(mini(spells.size(), 9)):
		if event.is_action_pressed("spell_select_%d" % (i + 1)):
			select_spell(i)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("cast"):
		try_cast()
		get_viewport().set_input_as_handled()


func select_spell(index: int) -> void:
	if index < 0 or index >= spells.size():
		return
	active_index = index
	spell_selected.emit(get_active_spell())


func cycle_spell(direction: int) -> void:
	if spells.is_empty():
		return
	active_index = posmod(active_index + direction, spells.size())
	spell_selected.emit(get_active_spell())


func get_active_spell() -> SpellBase:
	if spells.is_empty():
		return null
	return spells[active_index]


func try_cast() -> bool:
	var spell: SpellBase = get_active_spell()
	if spell == null:
		spell_cast_failed.emit("No spell selected")
		return false

	var caster: Node3D = _get_caster()
	var camera: Camera3D = _get_camera()
	if caster == null or camera == null:
		spell_cast_failed.emit("Caster not ready")
		return false

	var spell_id: StringName = spell.get_id()
	var context: SpellContext = _build_context(spell, caster, camera)
	var cooldown_time: float = spell.get_cooldown_for_cast(context)
	var fp_cost: float = spell.get_fp_cost_for_cast(context)

	if _cooldowns.has(spell_id) and _cooldowns[spell_id] > 0.0:
		spell_cast_failed.emit("On cooldown")
		return false

	if fp_cost > 0.0 and not _can_afford_fp(fp_cost):
		spell_cast_failed.emit("Not enough FP")
		return false

	if not spell.can_cast(context):
		spell_cast_failed.emit(spell.get_failure_reason(context))
		return false
	if not spell.cast(context):
		spell_cast_failed.emit("Cast failed")
		return false

	if _wand != null:
		_wand.play_cast_pulse()

	_spend_fp_amount(fp_cost)
	_cooldowns[spell_id] = cooldown_time
	spell_cast.emit(spell, context)
	return true


func _build_context(spell: SpellBase, caster: Node3D, camera: Camera3D) -> SpellContext:
	if spell.is_self_target():
		return RaycastUtils.build_self_context(caster, camera)
	return RaycastUtils.build_spell_context(caster, camera, spell.get_cast_range())


func get_cooldown_remaining(spell: SpellBase) -> float:
	if spell == null:
		return 0.0
	var spell_id: StringName = spell.get_id()
	if _cooldowns.has(spell_id):
		return float(_cooldowns[spell_id])
	return 0.0


func get_cooldown_fraction(spell: SpellBase) -> float:
	var total: float = spell.get_cooldown() if spell != null else 0.0
	if total <= 0.0:
		return 1.0
	var remaining: float = get_cooldown_remaining(spell)
	if remaining <= 0.0:
		return 1.0
	return 1.0 - (remaining / total)


func is_fp_affordable(spell: SpellBase) -> bool:
	if spell == null:
		return false
	var fp_cost: float = _get_fp_cost_for_spell(spell)
	if fp_cost <= 0.0:
		return true
	return _can_afford_fp(fp_cost)


func get_current_fp() -> float:
	if _vitals == null:
		return 0.0
	return _vitals.get_current_fp()


func _get_fp_cost_for_spell(spell: SpellBase) -> float:
	var caster: Node3D = _get_caster()
	var camera: Camera3D = _get_camera()
	if caster != null and camera != null:
		var context: SpellContext = _build_context(spell, caster, camera)
		return spell.get_fp_cost_for_cast(context)
	return spell.get_fp_cost()


func _can_afford_fp(amount: float) -> bool:
	if _vitals == null:
		return true
	return _vitals.can_afford_fp(amount)


func _spend_fp_amount(amount: float) -> void:
	if _vitals == null or amount <= 0.0:
		return
	_vitals.spend_fp(amount)


func _spend_fp(spell: SpellBase) -> void:
	if _vitals == null or spell == null:
		return
	_vitals.spend_fp(spell.get_fp_cost())


func _physics_process(delta: float) -> void:
	for key: StringName in _cooldowns.keys():
		_cooldowns[key] = maxf(float(_cooldowns[key]) - delta, 0.0)


func _get_caster() -> Node3D:
	var current: Node = self
	while current != null:
		if current is CharacterBody3D:
			return current as Node3D
		current = current.get_parent()
	return null


func _get_camera() -> Camera3D:
	var caster: Node3D = _get_caster()
	if caster == null:
		return null
	return caster.get_node_or_null("Head/Camera3D") as Camera3D


func _find_wand() -> WandViewmodel:
	var camera: Camera3D = _get_camera()
	if camera == null:
		return null
	return camera.get_node_or_null("WandViewmodel") as WandViewmodel


func _find_vitals() -> PlayerVitals:
	var caster: Node3D = _get_caster()
	if caster == null:
		return null
	return caster.get_node_or_null("PlayerVitals") as PlayerVitals
