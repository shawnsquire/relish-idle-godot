extends Entity

func _ready():
	super._ready()
	
	var move_speed = 0
	
	is_ally = true
	add_to_group("player")
	
	$ColorRect.color = Color.GREEN

func _physics_process(delta):
	# Player doesn't move automatically
	# Just update health display
	update_health_display()
	
func die():
	get_tree().change_scene_to_file("res://GameOver.tscn")
