extends Node2D

var world: HD2DWorld
var hud: HD2DHUD

func _ready() -> void:
	world = HD2DWorld.new()
	add_child(world)

	hud = HD2DHUD.new()
	add_child(hud)
	hud.setup(world)
