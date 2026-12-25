class_name Auction extends Node
## The auction yard: four lots a day, and whatever you bring in your bag. Others bid too, each up to a limit that only they know.
const POOL := ["watch_gold", "chain", "kada_gold", "tv", "laptop_a", "bat", "silver", "speaker", "bag_red", "aviator", "headset", "g_coin", "stone", "frame", "phone_b", "watch"]
const FOLK := ["Annamalai", "Saroja", "Yusuf", "Mercy", "Muthu", "Gurpreet", "Kala", "Rafiq"]
const CALL := ["Going once!", "Going twice!", "Last call!"]
var main: Node
var s: Fair.Site
var man: Interior.Person
var lot := {}                 # {id, bid, who, step, count, limits, selling}
var _t := 0.0

static func make(F: Fair, st: Fair.Site) -> void:
	var A := Auction.new(); A.main = F.main; A.s = st; st.add_child(A); var b := MeshBuilder.new(); var y := F._y(st, 0, -3.2)
	F._shed(b, 0, F._y(st, 0, 0), 0, 9.6, 7.6, 3.4, Color(0.78, 0.34, 0.10)); b.box("wood", Vector3(0, y + 0.18, -2.9), Vector3(5.0, 0.36, 1.8), Color(0.40, 0.27, 0.16), "fblrt"); b.box("wood", Vector3(0, y + 0.80, -2.5), Vector3(1.7, 0.88, 0.5), Color(0.52, 0.32, 0.17), "fblrt")
	b.lathe("wood", Vector3(0.45, y + 1.24, -2.5), [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.09, 0.03), Vector2(0, 0.03)], 10, Color(0.30, 0.17, 0.09)); b.box("wood", Vector3(0.45, y + 1.30, -2.5), Vector3(0.07, 0.07, 0.15), Color(0.28, 0.15, 0.08), "fblrt"); b.box("wood", Vector3(0.62, y + 1.30, -2.5), Vector3(0.28, 0.025, 0.025), Color(0.36, 0.21, 0.11), "fblrt")
	var goods := [[-1.9, "tv"], [-1.3, "pot"], [1.4, "clock"], [2.0, "chest"]]
	for g in goods:
		var p := Vector3(g[0], y + 0.36, -3.1); match g[1]:
			"tv": b.box("wood", p + Vector3(0, 0.25, 0), Vector3(0.6, 0.5, 0.45), Color(0.33, 0.20, 0.11), "fblrt"); b.box("gloss", p + Vector3(-0.06, 0.27, 0.23), Vector3(0.38, 0.32, 0.02), Color(0.07, 0.09, 0.10), "f")
			"pot": b.lathe("metal", p, [Vector2(0.10, 0), Vector2(0.21, 0.13), Vector2(0.20, 0.25), Vector2(0.10, 0.34), Vector2(0.14, 0.38), Vector2(0.12, 0.38)], 14, Color(0.80, 0.56, 0.20))
			"clock": b.box("wood", p + Vector3(0, 0.8, 0), Vector3(0.42, 1.6, 0.28), Color(0.30, 0.16, 0.08), "fblrt"); b.lathe("gloss", p + Vector3(0, 1.3, 0.14), [Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.015), Vector2(0, 0.015)], 16, Color(0.95, 0.93, 0.86))
			"chest": b.box("wood", p + Vector3(0, 0.22, 0), Vector3(0.7, 0.44, 0.45), Color(0.42, 0.22, 0.10), "fblrt"); for k in [-0.22, 0.0, 0.22]: b.box("metal", p + Vector3(k, 0.22, 0.23), Vector3(0.04, 0.44, 0.01), Color(0.78, 0.58, 0.22), "f")
	for i in 10: var x := (i % 5 - 2) * 1.35; var z := 0.1 + (i / 5) * 1.4; var yy := F._y(st, x, z); b.box("gloss", Vector3(x, yy + 0.42, z), Vector3(0.44, 0.04, 0.42), Color(0.12, 0.34, 0.58) if i % 2 else Color(0.62, 0.12, 0.10), "fblrtd"); b.box("gloss", Vector3(x, yy + 0.70, z + 0.21), Vector3(0.44, 0.48, 0.03), Color(0.12, 0.34, 0.58) if i % 2 else Color(0.62, 0.12, 0.10), "fblrtd"); for q in [[-0.19, -0.18], [0.19, -0.18], [-0.19, 0.18], [0.19, 0.18]]: b.box("gloss", Vector3(x + q[0], yy + 0.2, z + q[1]), Vector3(0.03, 0.4, 0.03), Color(0.2, 0.2, 0.22), "fblr")
	F._mesh(st, b); F._sign(st, "ELAM · AUCTION", 0, 4.6, 0, 3.0); A.man = F._man(st, 0, -3.15, 0, "man_veshti", "talk"); A.man.position.y = y + 0.36
	for i in 8: F._man(st, (i % 5 - 2) * 1.35, 0.1 + (i / 5) * 1.4, PI, "", "", 0.42)
	F._voice(st, A.man, "A clock that never lies! Who says two thousand?|Look with your eyes, bid with your heart!|Once! Twice! Do not cry tomorrow!"); F._spot(st, 0, -1.2, "Join the auction", A.menu, [7, 21])

func menu() -> void:
	main.life.ask("Auctioneer Velu", "Four lots every day, and you may bring your own. The hammer decides, nobody else.", [["See today's lots", _lots], ["Sell something from your bag", _bring], ["Not today", main.life.close]])
func _done() -> Dictionary:
	var D: Dictionary = GameState.more.get("elam", {}); if D.get("day", -1) != GameState.day: D = {"day": GameState.day, "gone": []}; GameState.more["elam"] = D
	return D
func today() -> Array:
	var r := RandomNumberGenerator.new(); r.seed = GameState.day * 977 + hash(World.P.id); var P := POOL.filter(func(q): return Goods.ITEMS.has(q)); var o := []
	while o.size() < 4: var id: String = P[r.randi() % P.size()]; if not id in o: o.append(id)
	return o
func _lots() -> void:
	var o := []; for id in today(): if not id in _done().gone: o.append(["%s · from ₹%s" % [Goods.info(id).n, Store.money(start(id))], open_lot.bind(id, false)])
	if o.is_empty(): GameState.toast.emit("All sold", "New lots come tomorrow."); return
	main.life._list("Auctioneer Velu", "What shall I put on the table?", o)
static func worth(id: String) -> int: return maxi(20, int(Goods.info(id).get("p", 0)))
static func start(id: String) -> int: return maxi(10, int(worth(id) * 0.3 / 10) * 10)
func _bring() -> void:
	SeaLife.stow(); var o := []; for id in GameState.bag: if Goods.info(id).get("p", 0) >= 20 and not Goods.info(id).get("slot", "") in ["paper", "phone", "ammo"] and not Goods.worn(id): o.append(["%s · from ₹%s" % [Goods.info(id).n, Store.money(start(id))], open_lot.bind(id, true)])
	if o.is_empty(): GameState.toast.emit("Nothing to sell", "Your bag has nothing that people would bid for."); return
	main.life._list("Auctioneer Velu", "Good, good. What do you bring?", o)

func open_lot(id: String, selling: bool) -> void:
	var L := []; for i in 3 + randi() % 3: L.append([FOLK[(i * 3 + GameState.day) % FOLK.size()], int(worth(id) * randf_range(0.35, 1.12))])
	lot = {"id": id, "bid": start(id), "who": "", "count": 0, "limits": L, "selling": selling, "step": maxi(5, int(worth(id) * 0.06 / 5) * 5)}; _t = 1.6; _say("We begin at ₹%s!" % Store.money(lot.bid))
func next_bid() -> int: return int(lot.bid) + (int(lot.step) if lot.who != "" else 0)
func _say(t: String) -> void:
	var top := "%s · ₹%s%s. %s" % [Goods.info(lot.id).n, Store.money(lot.bid), "" if lot.who == "" else (" from you" if lot.who == "you" else " from " + String(lot.who)), t]
	var o := [["Take it back", stop]] if lot.selling else ([["The bid is yours. Wait", _wait]] if lot.who == "you" else [["Bid ₹%s" % Store.money(next_bid()), bid], ["Let it go", stop]])
	main.life.ask("Auctioneer Velu", top, o)
func _wait() -> void: _say("Any more?")
func bid() -> void:
	var c := next_bid(); if GameState.coins < c: _say("You do not have that much in your hand, my friend."); return
	lot.bid = c; lot.who = "you"; lot.count = 0; _t = randf_range(1.6, 2.6); Sfx.play("click", -8, 0.8); _say("I have ₹%s here in front!" % Store.money(c))
func stop() -> void: lot = {}; main.life.close()
func _process(dt: float) -> void:
	if lot.is_empty(): return
	if main.player.global_position.distance_to(s.global_position) > 11.0: lot = {}; main.life.close(); return
	_t -= dt; if _t > 0: return
	_t = randf_range(1.3, 2.3); tick()
func tick() -> void:
	var c := next_bid(); var who := (lot.limits as Array).filter(func(q): return q[1] >= c and q[0] != lot.who)
	if who.size() > 0 and (lot.count < 2 or randf() < 0.35):
		var q: Array = who[randi() % who.size()]; lot.bid = c; lot.who = q[0]; lot.count = 0; Sfx.play("click", -12, 1.1); var f: Interior.Person = s.folk[1 + randi() % maxi(1, s.folk.size() - 1)]; f.act = "shout"; get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(f): f.act = "")
		_say("%s gives ₹%s!" % [q[0], Store.money(c)]); return
	if lot.count < 3: _say(CALL[lot.count]); lot.count += 1; return
	_hammer()
func _hammer() -> void:
	var L := lot; lot = {}; main.life.close(); Sfx.play("knock", -2, 0.8); var n: String = Goods.info(L.id).n
	if L.selling:
		if L.who == "": GameState.toast.emit("No bid", "You take your %s home again." % n.to_lower()); return
		var get := int(L.bid * 0.95); Goods.take(L.id); GameState.coins += get; main.life.note("Auction: " + n, get); GameState.count("auction"); Sfx.play("coin", -6); GameState.toast.emit("Sold to %s!" % L.who, "₹%s for you, the house keeps five of a hundred." % Store.money(get))
	elif L.who == "you":
		if not main.life.pay(L.bid, "Auction: " + n): return
		Goods.give(L.id); _done().gone.append(L.id); GameState.count("auction"); GameState.toast.emit("Sold to you!", "%s for ₹%s. In the shop it costs ₹%s." % [n, Store.money(L.bid), Store.money(worth(L.id))])
	else: _done().gone.append(L.id); GameState.toast.emit("Sold", "%s takes the %s for ₹%s." % [L.who if L.who != "" else "The house", n.to_lower(), Store.money(L.bid)])
