extends CharacterBody2D
class_name Entity

const RANGE_TOLERANCE = 5.0  # Allow 5 pixel margin
const FOLLOW_DISTANCE = 150.0  # How far allies hang back from player

# Stats
var max_health = 100
var current_health = 100
var attack_power = 10
var attack_bonus = 0  # Added to d20 roll
var armor_class = 10  # Target number to hit

# Movement
var move_speed = 100
var attack_range = 80

# Combat timing
var attack_cooldown = 0.0
var attack_speed = 2.0  # Attack every 2 seconds

# State
var target: Node2D = null
var is_ally = false

@onready var health_label = $Label
@onready var nav_agent = $NavigationAgent2D

func _ready():
	update_health_display()
	nav_agent.velocity_computed.connect(_on_velocity_computed)
	nav_agent.target_desired_distance = attack_range

func _physics_process(delta):
	# Retarget periodically
	if randf() < 0.01:  # 1% chance per frame
		if is_ally:
			find_nearest_enemy()
		else:
			find_nearest_ally_target()
			
	if target and is_instance_valid(target):
		update_target_location()
		
		var distance = global_position.distance_to(target.global_position)
		
		# Reset to attack range if targeting enemy, use nav_agent distance for player
		var effective_range = attack_range if target.is_in_group("enemy") else nav_agent.target_desired_distance
			
		if distance > attack_range + RANGE_TOLERANCE:
			move_to_target()
		else:
			velocity = Vector2.ZERO
			attempt_attack_if_ready()
	
	move_and_slide()
	# Keep entities on screen
	global_position.x = clamp(global_position.x, 50, 1030)
	global_position.y = clamp(global_position.y, 50, 1870)

	update_health_display()
	queue_redraw()  # Add debug line

# Add this new function
func _draw():
	if target and is_instance_valid(target):
		var target_pos = target.global_position - global_position
		var color = Color.RED if not is_ally else Color.GREEN
		draw_line(Vector2.ZERO, target_pos, color, 2.0)

func update_target_location():
	nav_agent.target_position = target.global_position

func move_to_target():
	var next_path_position = nav_agent.get_next_path_position()
	var direction = (next_path_position - global_position).normalized()
	var desired_velocity = direction * move_speed
	nav_agent.set_velocity(desired_velocity)

func _on_velocity_computed(safe_velocity: Vector2):
	velocity = safe_velocity

func take_damage(amount):
	current_health -= amount
	if current_health <= 0:
		die()

func die():
	# Check if this entity leaves a corpse
	if has_meta("can_leave_corpse") and get_meta("can_leave_corpse"):
		var corpse = ColorRect.new()
		corpse.size = Vector2(60, 60)
		corpse.position = global_position - Vector2(30, 30)
		corpse.color = Color(0.3, 0.2, 0.2)  # Dark gray/brown
		corpse.z_index = -10  # Draw underneath everything
		corpse.add_to_group("corpse")
		get_parent().add_child(corpse)
	
	queue_free()

func update_health_display():
	health_label.text = str(current_health)

func attempt_attack_if_ready():
	attack_cooldown -= get_physics_process_delta_time()
	if attack_cooldown <= 0:
		print(name, " trying to attack...")
		check_for_targets_in_range()

func check_for_targets_in_range():
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsShapeQueryParameters2D.new()
	var circle = CircleShape2D.new()
	circle.radius = attack_range
	query.shape = circle
	query.transform = global_transform
	query.collide_with_areas = false
	query.collide_with_bodies = true
	
	var results = space_state.intersect_shape(query)
	
	for result in results:
		var body = result.collider
		if body is Entity and body != self and body.is_ally != is_ally:
			attempt_attack(body)
			break

func attempt_attack(target_entity: Entity):
	var roll = randi() % 20 + 1
	var attack_roll = roll + attack_bonus
	
	if attack_roll >= target_entity.armor_class:
		var damage = randi() % attack_power + 1
		target_entity.take_damage(damage)
		print(name, " hits for ", damage, " damage!")
		attack_cooldown = attack_speed
	else:
		print(name, " misses!")
		attack_cooldown = attack_speed

func find_nearest_enemy():
	var enemies = get_tree().get_nodes_in_group("enemy")
	var nearest = null
	var nearest_distance = INF
	
	for enemy in enemies:
		if enemy != self:
			var distance = global_position.distance_to(enemy.global_position)
			if distance < nearest_distance:
				nearest = enemy
				nearest_distance = distance
	
	if nearest:
		target = nearest
	else:
		# No enemies - follow player at distance
		var player = get_tree().get_first_node_in_group("player")
		if player:
			target = player
			# Override target_desired_distance for following
			nav_agent.target_desired_distance = FOLLOW_DISTANCE
		else:
			target = null

func find_nearest_ally_target():
	var allies = []
	allies.append_array(get_tree().get_nodes_in_group("player"))
	allies.append_array(get_tree().get_nodes_in_group("ally"))
	
	var nearest = null
	var nearest_distance = INF
	
	for ally in allies:
		if ally != self:
			var distance = global_position.distance_to(ally.global_position)
			if distance < nearest_distance:
				nearest = ally
				nearest_distance = distance
	
	target = nearest
