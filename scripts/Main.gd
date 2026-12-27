extends Node3D

var world: CourtyardWorld3D
var hud: HUD3D

func _ready() -> void:
	world = CourtyardWorld3D.new()
	add_child(world)

	hud = HUD3D.new()
	add_child(hud)
	hud.setup(world)
