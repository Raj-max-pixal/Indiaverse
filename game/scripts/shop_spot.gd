class_name ShopSpot extends Node3D
var label := ""
var price := 0
var heal := 0
var reply := ""
static func make(p: Vector3, l: String, pr: int, h: int, rp: String) -> ShopSpot: var s := ShopSpot.new(); s.position = p; s.label = l; s.price = pr; s.heal = h; s.reply = rp; s.add_to_group("interactable"); return s
func prompt() -> String: return "%s · ₹%d" % [label, price]
func interact(_p: Player) -> void:
	if GameState.coins < price: GameState.toast.emit("Not enough money", "You need ₹%d. Finish a mission to earn more." % price); Sfx.play("fail", -10); return
	GameState.coins -= price; GameState.health = minf(100, GameState.health + heal); Sfx.play("coin", -6); GameState.toast.emit(label, reply)
