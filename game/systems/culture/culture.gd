class_name Culture extends Node
## Holds what belongs together: calls, meetings, the dating app, temples, restaurants, farewells, the beach.
var main: Node
var calls := PhoneCalls.new()
var meet := Meet.new()
var dating := Dating.new()
var dining := Dining.new()
var farewell := Farewell.new()
var beach := Seaside.new()
var way_home := AmmaTemple.new()
var parts: Array[Node] = []
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE; calls.name = "Calls"; meet.name = "Meet"; parts.append_array([meet, calls, dating, dining, farewell, beach, way_home])
	for n in parts: n.set("main", main); add_child(n)
## Another place is opened: people who waited are gone, a talk ends.
func arrive() -> void:
	main.fair._temple(); TalkScene.drop(); for n in parts: if n.has_method("arrive"): n.arrive()
