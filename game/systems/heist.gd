class_name Heist extends Node
## The gang behind the shuttered godown: small jobs, trust, territory, and one big heist in four steps. Every step can go wrong.
const JOBS := {"collect": ["Collect a debt", 700], "carry": ["Carry a parcel, ask nothing", 550], "tag": ["Watch a rival's corner", 480], "scare": ["Send the rivals home", 1100]}
const DEAL := {"swipe": ["Bring me a certain vehicle", 900], "fetch": ["Fetch a sealed packet", 650], "parley": ["Settle something with a gang boss", 1200]}      # work for the dealer in old things
const STEPS := ["Look at the place", "Bring a fast car", "Open the safe", "Lose the police"]
var main: Node
var job := {}                       # {k, to, t, foes}
var plan := {}                      # the heist: {at, step, take, crew}
var _beam := MeshInstance3D.new()
func _ready() -> void: var m := CylinderMesh.new(); m.top_radius = 0.9; m.bottom_radius = 0.9; m.height = 26; _beam.mesh = m; _beam.material_override = Mats.shader("shader_type spatial; render_mode unshaded, blend_add, cull_disabled, depth_draw_never; void fragment(){ ALBEDO=vec3(1.0,0.25,0.12); ALPHA=UV.y*0.30; }"); _beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _beam.hide(); add_child(_beam)
func trust() -> int: return int(GameState.more.get("gang", 0))
func boss() -> void:
	var L: Life = main.life; var n := "Annachi" if not by_dealer else Shade.WHO; if job.size() > 0 or plan.size() > 0: L.ask(n, "You have work already. Finish it.", [["Going", L.close], ["I am out of it", func(): drop("You walked away. He will remember."); L.close()]]); return
	var o := []; for k in JOBS: o.append(["%s · ₹%d" % [JOBS[k][0], int(JOBS[k][1] * (1 + 0.15 * trust()))], start.bind(k)])
	if trust() >= 3: o.append(["The big one", begin_heist])
	o.append(["I want nothing from you", L.close]); L._list(n, ["Close the shutter behind you. New face. Can you run?", "You again. Good. I like people who come back.", "Sit. Tea? There is work."][clampi(trust(), 0, 2)] if trust() < 3 else "You are ready. There is a vault in this town that sleeps badly.", o)
func _spot(r0: float, r1: float) -> Vector3:
	var c: Vector3 = main.life.out_at if main.life.room else main.player.global_position; for i in 60: var a := randf() * TAU; var p := World.clamp_pos(c + Vector3(cos(a), 0, sin(a)) * randf_range(r0, r1)); var e := World.P.nearest(p, 8, 2); if e[0] >= 0 and not World.P.ebridge(e[0]): var q := World.P.roadside(World.P.along(e[0], e[1])[0], 1.0, 1.0); if q.distance_to(c) > r0 * 0.6: return q
	return World.P.roadside(c, 1.0, 1.0)
func _mark(p: Vector3, t: String, title: String) -> void: _beam.global_position = p + Vector3.UP * 13; _beam.show(); main.missions.marker = p; main.way = World.P.route(main.life.out_at if main.life.room else main.player.global_position, p); main.missions.objective.emit(t, title)
func start(k: String) -> void:
	var p := _spot(110, 330); job = {"k": k, "to": p, "t": 0.0, "foes": [], "met": false}; main.life.close()
	_mark(p, {"collect": "Find the man who owes money", "carry": "Take the parcel to the mark, and do not run", "tag": "Stand at the corner for 20 seconds, unseen by police", "scare": "Send the three rivals home"}[k], JOBS[k][0]); if k == "carry": main.player.carrying = true
func drop(why: String) -> void:
	for n in job.get("foes", []): if is_instance_valid(n) and n.state != "down": n._t = 0
	if job.get("k", "") == "carry": main.player.carrying = false
	for q in job.get("foes", []): if is_instance_valid(q): q.set_meta("keep", null)
	job = {}; plan = {}; _beam.hide(); main.way = PackedVector3Array(); main.missions.begin(); var name_ := Shade.WHO if by_dealer else "The gang"; by_dealer = false; if why != "": GameState.toast.emit(name_, why); Sfx.play("fail", -8)
func _win(n: int, t: String) -> void:
	if job.get("k", "") == "carry": main.player.carrying = false
	for q in job.get("foes", []): if is_instance_valid(q): q.set_meta("keep", null)
	job = {}; plan = {}; _beam.hide(); main.way = PackedVector3Array(); GameState.coins += n
	if by_dealer: Shade.book().trust = Shade.trust() + 1; by_dealer = false; GameState.count("deal")
	else: GameState.more["gang"] = trust() + 1; GameState.count("gang")
	main.missions.begin(); GameState.toast.emit("₹%d" % n, t); Sfx.play("complete", -6)
func _foe(p: Vector3, armed := false) -> Npc:
	var b := Brain.make(randi(), World.P.head.state, "worker"); b.temper = 0.95; b.brave = 0.9; var n: Npc = main.force.step_out(b, p); n.set_meta("gang", true); if armed: n.set_meta("armed", true)
	return n
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or job.is_empty() and plan.is_empty(): return
	if main.life.room: return
	var p: Vector3 = main.player.global_position
	if plan.size() > 0: _heist(dt, p); return
	var d := Vector2(p.x - job.to.x, p.z - job.to.z).length(); var pay := int(JOBS[job.k][1] * (1 + 0.15 * trust())) if JOBS.has(job.k) else fee(job.k)
	match job.k:
		"carry":
			if d < 4 and main.player.vehicle == null: _win(pay, "Nobody asked. Nobody saw.")
			elif main.traffic.law.stars() >= 2: drop("You brought the police along. The parcel is gone.")
		"tag":
			if d < 7: job.t += dt; main.hud.say_prompt("Watching the corner   %d s" % ceili(20 - job.t)); if job.t > 20: _win(pay, "Six men, one tempo, every evening at eight. He nods.")
			if main.traffic.law.stars() > 0: drop("You were seen.")
		"swipe":
			var v: Vehicle = main.player.vehicle; if v and v.stolen and v.kind == job.kind:
				if not job.met: job.met = true; job.to = job.door; _mark(job.door, "Bring it to the dealer, without police", DEAL.swipe[0])
				elif d < 12 and absf(v.speed) < 1.0:
					if main.traffic.law.stars() > 0: main.hud.say_prompt("Not with the police behind you")
					else: main.player.leave_vehicle(); main.vehicles.erase(v); v.queue_free(); _win(pay, "\"Exactly the one from the photo.\" There was no photo.")
			elif job.met: job.met = false; main.missions.objective.emit("Get back into the %s, or find another" % Vehicle.SPECS[job.kind].name, DEAL.swipe[0])
		"fetch":
			if not job.met:
				if d < 3.5 and main.player.vehicle == null: job.met = true; job.to = job.door; Goods.give("packet"); Sfx.play("click", -4, 0.6); main.missions.objective.emit("Bring the packet to the dealer. Do not open it", DEAL.fetch[0]); _mark(job.door, "Bring the packet to the dealer. Do not open it", DEAL.fetch[0])
			elif Goods.count("packet") == 0: drop("The packet is gone. So is his good mood.")
			elif d < 4 and main.player.vehicle == null: Goods.take("packet"); _win(pay, "He weighs it in his hand and puts it under the rice.")
		"parley":
			if not job.met and d < 32: job.met = true; for i in 3: var n := _foe(job.to + Vector3(i * 1.5 - 1.5, 0, 0.6 * absi(i - 1))); n.state = "stand"; n._t = 600; n.set_meta("keep", true); job.foes.append(n)
			if job.met and not job.has("asked"):
				for n in job.foes: if is_instance_valid(n) and n.state in ["act", "go"]: n.state = "stand"; n._t = 600
				if d < 4 and main.player.vehicle == null: job["asked"] = true; _parley(pay)
				elif d > 140: drop("You left him waiting. Bosses do not like that.")
			elif job.has("war") and job.foes.all(func(n): return not is_instance_valid(n) or n.state in ["down", "flee"] or n.dead): _win(int(pay * 0.7), "He will listen next time. It would have been cheaper with words.")
			elif job.has("war") and d > 120: drop("You ran. They are still laughing.")
		"collect", "scare":
			if not job.met and d < 32: job.met = true; for i in (1 if job.k == "collect" else 3): var n := _foe(job.to + Vector3(i * 1.4 - 1, 0, 0.4 * i)); job.foes.append(n); if job.k == "scare": n._start("fight", main.player, p)
			if job.met:
				if job.k == "collect" and is_instance_valid(job.foes[0]) and not job.has("asked") and d < 3.5: job["asked"] = true; main.life.ask("The man", "Money? Tell him next month. I have two daughters.", [["Pay now, or I take the scooter", func(): main.life.close(); if randf() < 0.5: _win(pay, "He counts it twice, and hates you.") elif is_instance_valid(job.foes[0]): job.foes[0]._start("fight", main.player, p)], ["Keep it. I will tell him you were not home", func(): main.life.close(); GameState.count("kind"); drop("You came back with nothing. Annachi says nothing, which is worse.")]])
				if job.foes.all(func(n): return not is_instance_valid(n) or n.state == "down" or n.dead or n.state == "flee"): _win(pay, "They will not stand at that corner again.")
				elif d > 120: drop("You left it half done.")
# --- the big one ---------------------------------------------------------------------------
func begin_heist() -> void:
	var L: Life = main.life; if GameState.more.get("heist", -9) > GameState.day - 5: L.ask("Annachi", "Not so soon. The town is still talking about the last one.", [["All right", L.close]]); return
	var t: Array = L.facilities("bank") + L.facilities("jewel"); if t.is_empty(): L.ask("Annachi", "In this place? There is nothing here worth a torch battery.", [["Next town, then", L.close]]); return
	var f: Dictionary = t[randi() % t.size()]; plan = {"f": f, "step": 0, "take": 0, "t": 0.0, "clean": true}; L.close(); _show_step()
func _show_step() -> void:
	var at := Life.front(plan.f); match int(plan.step):
		0: _mark(at, "Walk past the vault of %s and look at the doors, by day" % Life.title(plan.f), STEPS[0])
		1: plan["car"] = _spot(60, 200); _mark(plan.car, "Drive any car to the mark and leave it there", STEPS[1])
		2: _mark(at, "After 2 at night, go to the side door and open the safe", STEPS[2])
		3: plan["hide"] = _spot(260, 520); _mark(plan.hide, "Get to the hiding place with no police behind you", STEPS[3])
func _heist(dt: float, p: Vector3) -> void:
	var at := Life.front(plan.f); var law: Law = main.traffic.law
	match int(plan.step):
		0: if Vector2(p.x - at.x, p.z - at.z).length() < 9: plan.t += dt; main.hud.say_prompt("Counting guards and cameras   %d s" % ceili(6 - plan.t)); if plan.t > 6: plan.step = 1; plan.t = 0.0; GameState.toast.emit("One guard, two cameras", "The side door has an old lock."); _show_step()
		1: if main.player.vehicle and main.player.vehicle.size.x > 1.2 and p.distance_to(plan.car) < 9 and absf(main.player.vehicle.speed) < 1.5: plan.step = 2; GameState.toast.emit("The car is ready", "Come back to it after the job."); _show_step()
		2: if Vector2(p.x - at.x, p.z - at.z).length() < 4 and not main.play.on:
				if not DayNight.dark(): main.hud.say_prompt("Too many people. Come between 2 and 6, when it is dark.")
				elif main.player.vehicle == null: main.hud.say_prompt("[E]  Open the side door"); if GameInput.just("interact"): main.play.begin("safe", [], _opened)
		3: if law.stars() == 0 and p.distance_to(plan.hide) < 7: GameState.more["heist"] = GameState.day; var n: int = plan.take; _win(n, "Counted on an old newspaper, under a yellow bulb. Your share."); GameState.count("heist"); main.hud.big_done("The big one", "Your share: ₹%s" % Store.money(n))
func _opened(s: float) -> void:
	if plan.is_empty(): return
	plan.take = int((4000 + 14000 * s) * main.buddy.hands()); var loud := s < 0.75 or randf() < 0.35; main.traffic.crime("burglary", main.player, main.player.global_position)
	if loud: main.traffic.law.report(); main.force.open_case("robbery", main.player.global_position); Sfx.play("ring", 0); GameState.toast.emit("The alarm!", "₹%s in the bag. Run!" % Store.money(plan.take))
	else: GameState.toast.emit("Quiet as a cat", "₹%s in the bag. Go slowly." % Store.money(plan.take))
	plan.step = 3; _show_step()
# --- work for the dealer in old things ------------------------------------------------------------------
var by_dealer := false
func fee(k: String) -> int: return int(DEAL[k][1] * (1 + 0.08 * mini(Shade.trust(), 6)))
func deal(k: String) -> void:
	main.life.close(); by_dealer = true; var door: Vector3 = main.life.out_at if main.life.room else main.player.global_position; var p := _spot(120, 340); job = {"k": k, "to": p, "door": door, "t": 0.0, "foes": [], "met": false}
	match k:
		"swipe": job["kind"] = Shade.SWIPE[randi() % Shade.SWIPE.size()]; job.to = door; _beam.hide(); main.missions.objective.emit("Find any %s in the traffic and take it. Nobody has to be hurt" % Vehicle.SPECS[job.kind].name, DEAL.swipe[0])
		"fetch": _mark(p, "Somebody left a packet under a stone at the mark", DEAL.fetch[0])
		"parley": _mark(p, "Meet the boss of the other side. Bring manners", DEAL.parley[0])
func _parley(pay: int) -> void:
	main.life.ask("Sundari Akka, boss of the other side", "Your dealer owes me a street. Why should I not keep his shop as well?", [["Because he sends you this · ₹300", _gift.bind(pay)], ["Half the street each, and no noise", _share.bind(pay)], ["Because I say so", _war]])
func _gift(pay: int) -> void:
	if main.life.have() < 300: _war(); return
	main.life.pay(300, "A gift"); _peace(pay, "She counts, laughs and shakes your hand.")
func _share(pay: int) -> void:
	if randf() < 0.55 + 0.05 * mini(Shade.trust(), 6): _peace(int(pay * 1.2), "You talk like her grandmother. She says that is good.")
	else: _war()
func _war() -> void:
	main.life.close(); if job.is_empty(): return
	job["war"] = true; for n in job.foes: if is_instance_valid(n): n._start("fight", main.player, main.player.global_position)
func _peace(n: int, t: String) -> void:
	main.life.close(); for q in job.get("foes", []): if is_instance_valid(q): q.set_meta("keep", null); q._resume()
	_win(n, t)
