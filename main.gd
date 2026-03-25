extends Node2D

const MAX_RUNES_PER_SPELL = 2

var enabled_runes = ["FLESH", "SPACE", "MIND", "SOUL"]
var spell_sequence = []
var rune_buttons = {}
var currently_touching = false
var last_rune = ""

var spell_book = {
	["FLESH", "SPACE"]: "bone_wall",
	["FLESH", "SOUL"]: "raise_skeleton",
	["SOUL", "SPACE"]: "summon_ghost",
	["FLESH", "MIND"]: "vampiric_touch",
	["MIND", "SPACE"]: "slow_zone",
	["MIND", "SOUL"]: "dominate"
}

@onready var spell_label = $CanvasLayer/SpellLabel
@onready var swipe_line = $CanvasLayer/SwipeLine

@onready var entity_scene = preload("res://Entity.tscn")

func _ready():
	setup_navigation()
	
	# Store references to all rune areas
	for child in $CanvasLayer/RuneCircles.get_children():
		if child.name in enabled_runes:
			rune_buttons[child.name] = child
		else:
			child.visible = false

	var player = preload("res://Player.tscn").instantiate()
	player.position = Vector2(540, 960)
	$CanvasLayer/GameWorld.add_child(player)
			
	spawn_entity("soldier", Vector2(800, 800))

func _input(event):
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			currently_touching = true
			spell_sequence = []
			last_rune = ""
			swipe_line.clear_points()
			check_rune_at_position(event.position)
		else:
			currently_touching = false
			cast_spell()
	
	elif event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask > 0):
		if currently_touching:
			update_line_endpoint(event.position)
			check_rune_at_position(event.position)
			
func setup_navigation():
	var nav_region = $NavigationRegion2D
	var nav_poly = NavigationPolygon.new()
	
	# Define precise rectangle
	var outline = PackedVector2Array([
		Vector2(0, 0),
		Vector2(1080, 0),
		Vector2(1080, 1920),
		Vector2(0, 1920)
	])
	
	nav_poly.add_outline(outline)
	nav_poly.make_polygons_from_outlines()
	nav_region.navigation_polygon = nav_poly
			
func spawn_entity(type: String, pos: Vector2):
	var data = EntityLoader.get_entity(type)
	if data.is_empty():
		return null
	
	var entity = entity_scene.instantiate()
	entity.position = pos
	entity.name = type + "_" + str(randi() % 1000)
	
	# Apply stats from data
	entity.max_health = int(data.max_health)
	entity.current_health = int(data.max_health)
	entity.attack_power = int(data.attack_power)
	entity.attack_bonus = int(data.attack_bonus)
	entity.armor_class = int(data.armor_class)
	entity.move_speed = int(data.move_speed)
	entity.attack_range = int(data.attack_range)
	entity.attack_speed = float(data.attack_speed)
	entity.is_ally = bool(data.is_ally)
	
	entity.get_node("ColorRect").color = Color(data.color[0], data.color[1], data.color[2], data.color[3])
	
	# Store corpse data
	entity.set_meta("can_leave_corpse", data.can_leave_corpse)
	
	# Handle special properties
	if data.has("lifetime"):
		entity.set_meta("lifetime", data.lifetime)
	
	$CanvasLayer/GameWorld.add_child(entity)
	
	# Set targeting
	if data.is_ally:
		entity.add_to_group("ally")
		entity.call_deferred("find_nearest_enemy")
	else:
		entity.add_to_group("enemy")
		entity.call_deferred("find_nearest_ally_target")
	
	return entity

func check_rune_at_position(pos):
	for rune_name in rune_buttons:
		var button = rune_buttons[rune_name]
		var button_pos = button.global_position
		var distance = pos.distance_to(button_pos)
		
		if distance < 80:
			if last_rune != rune_name and not spell_sequence.has(rune_name):
				spell_sequence.append(rune_name)
				last_rune = rune_name
				swipe_line.remove_point(swipe_line.get_point_count() - 1)
				swipe_line.add_point(button_pos)
				if spell_sequence.size() > 1:
					update_spell_display()
				
				# Auto-cast when max reached
				if spell_sequence.size() >= MAX_RUNES_PER_SPELL:
					currently_touching = false
					cast_spell()
			return  # Exit early so we don't update endpoint while inside a rune

func update_spell_display():
	spell_label.text = "→".join(spell_sequence)

func cast_spell():
	if spell_sequence.size() > 1:
		print("Cast: ", spell_sequence)
		execute_spell()
		
		spell_sequence = []
		update_spell_display()
		swipe_line.clear_points()
		
func execute_spell():
	var normalized_combo = []
	for rune in spell_sequence:
		normalized_combo.append(str(rune))  # Convert StringName to String
	normalized_combo.sort()
	
	if spell_book.has(normalized_combo):
		var spell_name = spell_book[normalized_combo]
		print("Casting: ", spell_name)
		perform_spell(spell_name)
	else:
		print("Unknown combo: ", normalized_combo)
		
func perform_spell(spell_name):
	match spell_name:
		"bone_wall":
			cast_bone_wall()
		"raise_skeleton":
			cast_raise_skeleton()
		"summon_ghost":
			cast_summon_ghost()
		"vampiric_touch":
			cast_vampiric_touch()
		"slow_zone":
			cast_slow_zone()
		"dominate":
			cast_dominate()

func update_line_endpoint(pos):
	if swipe_line.get_point_count() > 0:
		if swipe_line.get_point_count() > spell_sequence.size():
			swipe_line.remove_point(swipe_line.get_point_count() - 1)
		swipe_line.add_point(pos)


func cast_bone_wall():
	print("🛡️ Bone Wall - Barrier spawned")
	# TODO: Create physical barrier object

func cast_raise_skeleton():
	print("💀 Raise Skeleton - Permanent summon")
	# TODO: Spawn skeleton minion, needs corpse/resource?

func cast_summon_ghost():
	print("👻 Summon Ghost")
	var player = get_tree().get_first_node_in_group("player")
	if player:
		spawn_entity("ghost", player.position + Vector2(randf_range(-100, 100), randf_range(-100, 100)))

func cast_vampiric_touch():
	print("🩸 Vampiric Touch - Life drain active (30s)")
	# TODO: Add buff to player, attacks heal

func cast_slow_zone():
	print("⏱️ Slow Zone - Area effect placed")
	# TODO: Create zone object, enemies inside are slowed

func cast_dominate():
	print("🧠 Dominate - Target control")
	# TODO: Take control of nearest enemy
