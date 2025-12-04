extends Node

var buff_system: BuffSystem = null

func _ready() -> void:
	buff_system = BuffSystem.new()
	buff_system.name = "BuffSystem"
	add_child(buff_system)

func get_buff_system() -> BuffSystem:
	return buff_system
