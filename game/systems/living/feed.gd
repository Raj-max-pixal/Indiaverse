class_name Feed extends Node
## Paaru ("look!"), the photo and video app of the towns in the game. Nothing leaves this computer and everybody in it is invented.
## What people post is what really happens on the map: fires, processions, fights, crashes, works, a power cut, or simply where somebody is now.
## Your own photos and live videos get likes for what is in them. Followers come slowly, greet you in the street, and one shop a day may pay for a photo.
const SAYS := {
	"fire": ["Fire near %s! Stay away, people, let the engine through.", "Smoke over %s. Has somebody called 101?"],
	"parade": ["The procession is at %s right now! Who else is here?", "Drums, flowers, sore feet. %s, come!"],
	"works": ["They dig at %s again. I have started to give the hole a name.", "One lane shut near %s. Take tea, then take the other road."],
	"cut": ["Power is gone around %s. Candle light dinner, whether we want it or not.", "Dark at %s. The fan is sorely missed."],
	"dig": ["Something new is being built near %s. I watch every day, I am the unpaid engineer.", "Workers near %s since the morning. This time it will be nice, I feel it."],
	"stage": ["Music at %s tonight. Free entry, bring your own mat.", "The singer at %s knows all the old songs!"],
	"wedding": ["Wedding near %s. I do not know the couple. The food is excellent.", "Look at these lights near %s!"],
	"flood": ["Water in the low streets near %s. My scooter is now a boat.", "Knee deep near %s. Walk on the high side, friends."],
	"fight": ["Two grown men fight near %s. Over a parking place. Go home, both of you!", "Shouting and fists near %s. Please, somebody bring them tea."],
	"crash": ["Crash near %s! Everybody can walk, thank God.", "Crash near %s, I have it on video. Drive slowly, all of you."]}
const WORD := {"fire": "Fire", "parade": "Procession", "works": "Road works", "cut": "Power cut", "dig": "Building site", "stage": "Concert", "wedding": "Wedding", "flood": "Water in the streets", "fight": "A fight", "crash": "A crash", "town": "Town news", "warn": "Warning", "life": "Now", "contest": "Competition"}
const NICE := ["Super da!", "Where is this?", "Next time call me also!", "Wallpaper quality.", "First comment!", "Did you eat?", "My mother likes this. That is a lot."]
const RUDE := ["Is this not the one who hit people?", "Pretty photo. Now say sorry to the town.", "Unfollowed.", "We know what you did."]
const TAGS := {
	"friends": [12, ["You look happy together!", "Who is that next to you? Introduce me!"]], "feast": [14, ["Happy festival to you and your family!", "I can smell the sweets from here."]], "golden": [10, ["That light!", "Golden hour, golden phone."]],
	"rain": [7, ["Rain photo with a dry phone? Teach me.", "I can hear this picture."]], "animal": [14, ["The animal is the star. Sorry.", "Please give it a biscuit from me!"]], "event": [24, ["You were THERE?", "Better than the news on TV."]],
	"sight": [12, ["I must visit this once in my life.", "My school trip went there!"]], "night": [6, ["The city never sleeps, and you also not."]]}
const DOES := {      # what a live video shows: how much people like it, and what they write
	"event": [3.0, ["Go closer! No, not that close!", "Is this happening NOW?", "I am coming there!"]], "dance": [1.7, ["Haha, those steps!", "Teach me this one!", "Knees of steel!"]], "drive": [1.1, ["Which road is this?", "Nice driving. My uncle should watch.", "Horn please! One time!"]],
	"fast": [-0.6, ["Slow down, da! We want to see you tomorrow also.", "This is not a race, brother!"]], "sea": [1.4, ["The water! I can smell the salt.", "Say hello to the fish."]], "animal": [1.1, ["Show the animal again!", "Cute! What is its name?"]], "friends": [0.8, ["Hello to your friend!", "You two are like my brothers."]],
	"rain": [0.7, ["Take an umbrella!", "Rain sound is so good. I sleep to this."]], "run": [0.5, ["Run, run! Is a dog behind you?", "I am tired only from watching."]], "walk": [0.25, ["Nice street.", "What is that shop on the left?"]], "still": [-0.25, ["Is the video frozen?", "Do something!", "I went for tea and nothing has changed."]]}
const LONG := 90.0                      # seconds of a live video
const DAY_CAP := 14                     # new followers in one day, at most
var main: Node
var live := {}                          # the live video: {t, v, peak, sum, hist, cm, next, tag}
var stats := {"greeted": 0}
var _t := 0.0
var _seen := {}
var _hello := 40.0
var _tab := "town"
var _open := ""                         # the post whose comments are open
var _ui := CanvasLayer.new()
var _head := Style.label("", 20, Color.WHITE, false, 800)
var _chat := Style.label("", 16, Style.CREAM, false, 600)
var _vp: SubViewport = null
var _eye: Camera3D
var _show: TextureRect = null
var _tick := 0.0
var fighting: Array = []                # who fights now, looked at every two seconds

static func book() -> Dictionary:
	var B: Dictionary = GameState.more.get_or_add("feed", {})
	for q in [["posts", []], ["mine", []], ["fans", 0], ["day", -1], ["got", 0], ["lives", 0], ["deal", {}], ["unseen", 0]]: if not B.has(q[0]): B[q[0]] = q[1]
	return B
static func fans() -> int: return int(book().fans)
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2]) if a.size() > 2 else Vector3.INF
func _ready() -> void:
	_ui.layer = 3; add_child(_ui); var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Style.box(Color(0, 0, 0, 0.45), 12, 12)); _ui.add_child(p); p.position = Vector2(24, 250); p.custom_minimum_size.x = 330; var v := VBoxContainer.new(); p.add_child(v); v.add_child(_head); _chat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _chat.custom_minimum_size.x = 306; v.add_child(_chat); _ui.hide()

# --- what the town posts ---------------------------------------------------------------------------------------
## Puts something that happens on the map into the app. The same id comes only once.
func event(k: String, id: String, at: Vector3, who := "", text := "") -> Dictionary:
	var B := book(); for q in B.posts: if q.id == id: return q
	var by := _somebody(hash(id)); var t := text; if t == "": var S: Array = SAYS.get(k, ["%s"]); t = S[absi(hash(id)) % S.size()] % World.place_name(at)
	var q := {"id": id, "k": k, "who": who if who != "" else str(by[0]), "by": by[1] if who == "" else 0, "t": t, "p": [at.x, at.y, at.z] if at != Vector3.INF else [], "town": World.P.id, "h": House.clock(), "seed": absi(hash(id)) % 1000, "like": false, "said": []}
	B.posts.push_front(q); B.posts = B.posts.slice(0, 40); B.unseen = int(B.unseen) + 1; return q
func _somebody(x: int) -> Array:
	var C: Array = main.traffic.citizens.all; if C.is_empty(): return ["Somebody", 0]
	var b: Brain = C[absi(x) % C.size()]; return [b.full, b.id]
func town_news(t: String, d: String, at := Vector3.INF) -> void: if World.P and not "filmed" in t.to_lower(): event("town", "news%s%d" % [t, GameState.day], at, "%s Times" % World.P.head.name, "%s. %s" % [t, d])
func scan() -> void:
	var F: Fair = main.fair; var d := GameState.day; var id: String = World.P.id; var me: Vector3 = main.player.global_position
	for f in main.force.fires: if is_instance_valid(f): event("fire", "fire%d_%d" % [d, f.get_instance_id() % 100000], f.global_position)
	if F.parade.size() > 0: event("parade", "parade%s%d" % [id, d], F.parade.car.global_position)
	if F.works and is_instance_valid(F.works): event("works", "works%s%d" % [id, d], F.works.global_position)
	if F.cut: event("cut", "cut%s%d" % [id, d], me)
	if F.flood > 0.45: event("flood", "flood%s%d" % [id, d], me)
	var W: Dictionary = Growth.of(id).work; if W.size() > 0: event("dig", "dig%s%d" % [id, int(W.done)], v3(W.p))
	if GameState.hour > 17 and GameState.hour < 22: for k in ["stage", "wedding"]: var s: Node3D = F.site(k); if s: event(k, "%s%s%d" % [k, id, d], s.global_position)
	if GameState.hour > 8: event("contest", "contest%d" % d, Vector3.INF, "Town office", "%s today. Everybody may take part, also those who say they cannot." % Contest.INFO[Contest.today()][0])
	var C := Contest.book(); if int(C.won) > int(book().get("won", 0)): book()["won"] = int(C.won); event("contest", "won%d" % int(C.won), Vector3.INF, "", "Did you see who won the competition? That one lives in OUR street!")
	fighting = main.traffic.people.filter(func(n): return is_instance_valid(n) and n.state == "fight" and not n.dead and is_instance_valid(n.target) and n.global_position.distance_to(n.target.global_position) < 5.0 and grown(n) and (not n.target is Npc or grown(n.target)))
	if fighting.size() > 0: main.civic.fight(fighting[0].global_position)
static func grown(n: Npc) -> bool: return not "child" in n.brain.look and not "kid" in n.brain.look and not n.brain.job in ["child", "pupil", "schoolboy", "schoolgirl"]
## Is it still going on?
func on_now(q: Dictionary) -> bool:
	if q.town != World.P.id: return false
	var F: Fair = main.fair; var age: float = House.clock() - float(q.h)
	match str(q.k):
		"fire": var at := v3(q.p); return main.force.fires.any(func(f): return is_instance_valid(f) and f.global_position.distance_to(at) < 5.0)
		"parade": return F.parade.size() > 0 and age < 8.0
		"works": return F.works != null and is_instance_valid(F.works) and F.works.global_position.distance_to(v3(q.p)) < 5.0
		"cut": return F.cut and age < 12.0
		"flood": return F.flood > 0.2 and age < 12.0
		"dig": var W: Dictionary = Growth.of(World.P.id).work; return W.size() > 0 and v3(W.p).distance_to(v3(q.p)) < 5.0
		"stage", "wedding": return GameState.hour > 17 and GameState.hour < 22 and age < 6.0
		"fight": return fighting.any(func(n): return is_instance_valid(n) and n.global_position.distance_to(v3(q.p)) < 25.0)
		"crash": return age < 0.5
	return false
## Where it is now: a procession walks on.
func where(q: Dictionary) -> Vector3:
	if q.k == "parade" and on_now(q): return main.fair.parade.car.global_position
	return v3(q.p)
static func ago(h: float) -> String: var d := House.clock() - h; return "now" if d < 0.1 else ("%d min ago" % int(d * 60) if d < 1 else ("%d h ago" % int(d) if d < 24 else "%d days ago" % int(d / 24)))
static func likes_of(q: Dictionary) -> int:      # for the posts of others
	var h := House.clock() - float(q.h); return int((20.0 + int(q.seed) * 0.9) * (1.0 - exp(-h / 4.0 - 0.05))) + int(bool(q.like))

# --- your own posts ----------------------------------------------------------------------------------------------
## What the photo f shows, as tags, and how much people like that.
static func worth(a: Dictionary) -> float:
	if a.is_empty(): return 6.0
	var s := 8.0; for t in tags(a): s += TAGS[t][0]
	var same: int = book().mine.filter(func(q): return q.get("at", "") == a.at).size(); return s * maxf(0.3, pow(0.65, same))      # the tenth photo of one corner bores
static func tags(a: Dictionary) -> Array:
	var o := []; if a.is_empty(): return o
	if a.who.size() > 0: o.append("friends")
	if str(a.feast) != "": o.append("feast")
	if minf(absf(float(a.hour) - 6.6), absf(float(a.hour) - 17.9)) < 0.9: o.append("golden")
	elif float(a.hour) > 19.5 or float(a.hour) < 5: o.append("night")
	if a.rain: o.append("rain")
	for t in ["animal", "event", "sight"]: if str(a.get(t, "")) != "": o.append(t)
	return o
func post(f: String) -> bool:
	var B := book(); if B.mine.any(func(q): return q.f == f): GameState.toast.emit("Already posted", "People have seen this one. Take a new photo."); return false
	var a := Album.of(f); var w := worth(a) * clampf(1.0 + Deeds.respect() / 150.0, 0.25, 1.7); w *= 1.0 + mini(Reply.contacts().size(), 12) * 0.05
	B.mine.push_front({"k": "pic", "f": f, "at": a.get("at", ""), "h": House.clock(), "full": w * 1.4 + fans() * 0.3 * clampf(w / 35.0, 0.3, 1.5), "tags": tags(a), "bad": Deeds.respect() <= -20, "given": 0, "seed": randi() % 1000, "said": []}); B.mine = B.mine.slice(0, 40); GameState.count("post"); Sfx.play("objective", -10, 1.3); _deal_done(a); return true
static func my_likes(q: Dictionary) -> int: return int(float(q.full) * (1.0 - exp(-maxf(0.0, House.clock() - float(q.h)) / 5.0)))
func comments(q: Dictionary) -> Array:
	var L := []; if q.get("bad", false): L.append_array(RUDE)
	else:
		for t in q.tags: for c in TAGS[t][1]: L.append(c)
		for i in 3: L.append(NICE[(int(q.seed) + i * 3) % NICE.size()])
	var n := mini(L.size(), 1 + int((House.clock() - float(q.h)) * 1.5)); if my_likes(q) < 2: n = 0
	var K := Reply.contacts(); var o := []; for i in n: o.append([str(K[i].name) if i < K.size() and not q.get("bad", false) else str(_somebody(int(q.seed) * 31 + i * 7)[0]), L[i]])
	return o
## Followers follow from likes, a few a day; a bad name in town drives them away.
func count_fans() -> void:
	var B := book(); if int(B.day) != GameState.day:
		if int(B.day) >= 0 and Deeds.respect() <= -20 and fans() > 0: B.fans = int(fans() * 0.94)
		B.day = GameState.day; B.got = 0; B.lives = 0
	for q in B.mine: if not q.get("bad", false): var due := my_likes(q) / 8 - int(q.given); if due > 0: q.given = int(q.given) + due; _more(due)
func _more(n: int) -> int:
	var B := book(); n = clampi(n, 0, DAY_CAP - int(B.got)); if n <= 0: return 0
	var was := fans(); B.fans = was + n; B.got = int(B.got) + n; for m in [[25, "Friends of friends find you."], [50, "People in the street begin to know your face."], [100, "Shops may ask you for a photo now. Look into the app."], [300, "The whole town watches."]]: if was < m[0] and was + n >= m[0]: GameState.toast.emit("%d followers" % m[0], m[1]); Phone.msg("Paaru", "%d followers! %s" % [m[0], m[1]])
	return n

# --- what followers bring ---------------------------------------------------------------------------------------------
func _greet() -> void:
	if fans() < 50 or not main.tasks._calm(): return
	for n in main.traffic.people:
		if not is_instance_valid(n) or n.named != "" or not n.state in ["act", "go"]: continue
		var d: float = n.global_position.distance_to(main.player.global_position); if d > 6.5 or d < 1.2: continue
		n.rig.act = "greet"; n.bark(["You are the one from Paaru! Post more!", "My sister follows you!", "Hey, I liked your last video!", "One selfie? No? All right, I ran out of battery anyway."][randi() % 4]); n.brain.opinion = minf(1.0, n.brain.opinion + 0.03); stats.greeted += 1; return
## One shop a day asks for a photo taken close to it.
func deal() -> Dictionary:
	var B := book(); if fans() < 100: return {}
	if int(B.deal.get("day", -1)) != GameState.day or B.deal.get("town", "") != World.P.id:
		var L: Array = World.P.head.get("facilities", []).filter(func(f): return f.t in ["food", "clothes", "market", "mall", "mobile", "cinema"] and Vector2(f.p[0] - main.player.global_position.x, f.p[2] - main.player.global_position.z).length() < 1500); if L.is_empty() or int(B.deal.get("day", -1)) == GameState.day and B.deal.get("done", false): return {}
		var f: Dictionary = L[absi(hash("%s%d" % [World.P.id, GameState.day])) % L.size()]; B.deal = {"day": GameState.day, "town": World.P.id, "name": Life.title(f), "p": f.p, "pay": 100 + mini(fans(), 500) / 2, "done": false}
	return B.deal
func _deal_done(a: Dictionary) -> void:
	var D := deal(); if D.is_empty() or D.done or a.is_empty() or int(a.day) != GameState.day or a.town != World.P.head.name or not a.has("p"): return
	if Vector2(a.p[0] - D.p[0], a.p[1] - D.p[2]).length() > 45.0: return
	D.done = true; main.dwell._paid(int(D.pay), "Photo for " + D.name); Phone.msg(D.name, "Lovely photo! Everybody asks for the window seat now. The money is in your bank.")

# --- live ------------------------------------------------------------------------------------------------------------
func go_live() -> bool:
	if live.size() > 0: return false
	if main.life.room and main.life.room.kind == "station" or main.traffic.law.stars() > 0: GameState.toast.emit("Not now", "Going live while the police look for you? Even the app says no."); return false
	count_fans(); main.phone.close(); live = {"t": LONG, "v": 1.0, "peak": 1, "hist": {}, "cm": [], "next": 2.0, "tag": "still"}; _ui.show(); GameState.toast.emit("You are live", "Dance, drive, find an event. %d seconds. Open Paaru to stop." % int(LONG)); GameState.count("live"); return true
## What the camera shows this moment, best first.
func doing() -> Array:
	var P: Player = main.player; var o := []; var me := P.global_position
	for q in book().posts: if q.p.size() > 2 and q.k in ["fire", "parade", "stage", "wedding", "crash"] and on_now(q) and where(q).distance_to(me) < 45.0: o.append("event"); break
	if P.vehicle and is_instance_valid(P.vehicle):
		var s := absf(P.vehicle.speed); if s > 23.0: o.append("fast")
		elif s > 4.0: o.append("sea" if P.vehicle is Boat else "drive")
	elif P._emote == "dance" or main.play.on and main.play.id == "dance": o.append("dance")
	elif P.pace() > 3.2: o.append("run")
	elif P.pace() > 0.6: o.append("walk")
	if Weather.rain > 0.4 and main.life.room == null: o.append("rain")
	if Album.animal_near(main, 9.0) != "": o.append("animal")
	if main.traffic.people.any(func(n): return is_instance_valid(n) and n.global_position.distance_to(me) < 5 and n.brain.opinion > 0.45): o.append("friends")
	return o if o.size() > 0 else ["still"]
func _live(dt: float) -> void:
	if main.traffic.law.stars() > 0: stop_live("The app has cut the video. No crimes on Paaru."); return
	live.t -= dt; var D := doing(); var pull := 1.0
	for k in D: var h: float = live.hist.get(k, 0.0); live.hist[k] = h + dt; pull += float(DOES[k][0]) / (1.0 + (h / 30.0 if DOES[k][0] > 0 else 0.0))      # the same thing for long gets boring
	live.tag = D[0]; var want := (7.0 + fans() * 0.4 + Reply.contacts().size() * 2.0) * maxf(0.25, pull) * clampf(1.0 + Deeds.respect() / 200.0, 0.5, 1.4); live.v = lerpf(live.v, want, 1.0 - exp(-dt * 0.12)); live.peak = maxi(int(live.peak), int(live.v))
	live.next -= dt; if live.next <= 0: live.next = randf_range(2.5, 5.0); var k: String = D[randi() % D.size()]; var who: String = str(_somebody(randi())[0]); live.cm.append("%s: %s" % [who.get_slice(" ", 0), DOES[k][1][randi() % DOES[k][1].size()]]); live.cm = live.cm.slice(-4)
	_head.text = "LIVE   %d watching   %d s" % [int(live.v), maxi(0, int(live.t))]; _chat.text = "\n".join(PackedStringArray(live.cm)); if live.t <= 0: stop_live()
func stop_live(why := "") -> void:
	if live.is_empty(): return
	var B := book(); var L := live; live = {}; _ui.hide(); var bad := why != ""; var n := 0; if not bad and int(B.lives) < 3 and L.t < LONG - 20: n = _more(int(L.peak) / 9)
	if L.t < LONG - 20: B.lives = int(B.lives) + 1; B.mine.push_front({"k": "live", "f": "live%d" % int(House.clock() * 100), "at": World.place_name(main.player.global_position), "h": House.clock(), "full": L.peak * 0.6, "tags": [], "bad": bad, "given": 9999, "seed": randi() % 1000, "peak": L.peak, "said": []}); B.mine = B.mine.slice(0, 40)
	GameState.toast.emit("The live video is over", why if bad else "%d people watched at the best moment.%s" % [L.peak, "  %d new followers." % n if n > 0 else ("  Three a day are enough, say your followers." if int(B.lives) > 3 else "")])

# --- watching: the real street through somebody else's phone ------------------------------------------------------------
func watch(q: Dictionary) -> bool:
	var at := where(q); if at == Vector3.INF or at.distance_to(main.player.global_position) > 260.0 or main.life.room != null: return false
	if _vp == null: _vp = SubViewport.new(); _vp.size = Vector2i(280, 170); _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_vp); _eye = Camera3D.new(); _vp.add_child(_eye); _eye.fov = 62; _eye.far = 160
	var up := at + Vector3.UP * 1.6; var best := up + Vector3(6, 1.6, 0); var bd := 0.0; var S: PhysicsDirectSpaceState3D = main.player.get_world_3d().direct_space_state
	for i in 8: var d := Vector3(sin(i * TAU / 8), 0.22, cos(i * TAU / 8)).normalized(); var h := S.intersect_ray(PhysicsRayQueryParameters3D.create(up, up + d * 10.0, 1)); var l: float = up.distance_to(h.position) - 0.4 if h else 10.0; if l > bd: bd = l; best = up + d * maxf(1.0, l)
	_eye.global_position = best; _eye.look_at(up + Vector3(0.01, -0.3, 0)); return true

# --- the pages ----------------------------------------------------------------------------------------------------------
func app(F: Phone) -> void:
	count_fans(); scan(); var B := book(); B.unseen = 0; _show = null
	if _open != "": var L: Array = (B.posts + B.mine).filter(func(q): return q.get("id", q.get("f", "")) == _open); if L.size() > 0: _one(F, L[0]); return
	_open = ""; var v := F._title("Paaru", "%d followers.  Everything here is made up, and stays on this computer." % fans()); var row := HBoxContainer.new(); v.add_child(row)
	for q in [["Town", "town"], ["Mine", "mine"], ["Post", "post"]]:
		var b := Style.button(q[0], 15, func(): _tab = q[1]; F.show_app("feed")); b.custom_minimum_size.x = 84; if _tab == q[1]: b.modulate = Style.MARI
		row.add_child(b)
	if live.size() > 0: F._btn(v, "Stop the live video", func(): stop_live(); F.show_app("feed"), "%d are watching" % int(live.v))
	else: F._btn(v, "Go live", go_live, "Show the town what you do")
	call("_tab_" + _tab, F, v)
func _tab_town(F: Phone, v: VBoxContainer) -> void:
	var L: Array = book().posts.filter(func(q): return q.town == World.P.id); L.sort_custom(func(a, b): return int(on_now(a)) * 1000 + a.h > int(on_now(b)) * 1000 + b.h); for q in L.slice(0, 7): _card(F, v, q)
	var r := RandomNumberGenerator.new(); r.seed = hash(World.P.id) + GameState.day * 24 + int(GameState.hour); var C: Array = main.traffic.citizens.all; if C.is_empty(): return
	for i in 3:      # people of the town, and where they really are at this minute
		var b: Brain = C[r.randi() % C.size()]; var p := F._card_(v); p.add_child(Style.label(b.full, 14, Style.MARI, false, 700)); F._text(p, ["Me now: %s", "Update for my three followers: %s", "Selfie! %s"][i] % Citizens.tell(b).trim_prefix("is "), 16); F._btn(p, "Go there", F._way.bind(b.pos, b.name), "%d m from here" % Vector2(b.pos.x - main.player.global_position.x, b.pos.z - main.player.global_position.z).length())
func _card(F: Phone, v: Control, q: Dictionary) -> void:
	var p := F._card_(v); var now := on_now(q); p.add_child(Style.label("%s   %s" % [q.who, ago(q.h)], 14, Style.MARI, false, 700)); F._text(p, q.t, 16); F._text(p, "%s%s   %d likes   %d comments" % [WORD.get(q.k, ""), ", happening now" if now else "", likes_of(q), 2 + q.said.size()], 13, Style.VERM.lightened(0.35) if now else Style.DIM); F._btn(p, "Open", func(): _open = q.id; F.show_app("feed"))
func _one(F: Phone, q: Dictionary) -> void:
	var own := not q.has("id"); var v := F._title(q.who if not own else ("Your photo" if q.k == "pic" else "Your live video"), ago(q.h)); F._btn(v, "Back to all", func(): _open = ""; F.show_app("feed")); var p := F._card_(v)
	if own:
		if q.k == "pic": _photo(p, q.f)
		else: F._text(p, "Near %s. %d people watched at the best moment." % [q.at, int(q.peak)])
		F._text(p, "%d likes" % my_likes(q), 16, Style.MARI); for c in comments(q) + q.said: F._text(p, "%s: %s" % c, 15)
		_say_btn(F, v, q); return
	F._text(p, q.t, 17); var at := where(q); var far: float = at.distance_to(main.player.global_position) if at != Vector3.INF else INF
	if on_now(q) and at != Vector3.INF:
		if watch(q): _show = TextureRect.new(); _show.texture = _vp.get_texture(); _show.custom_minimum_size = Vector2(270, 164); _show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; p.add_child(_show); F._text(p, "Live picture from there", 13, Style.VERM.lightened(0.35))
		else: F._text(p, "Happening now, %d m from here. The picture comes when you are nearer." % int(far), 14, Style.DIM)
	elif at != Vector3.INF and q.k != "town": F._text(p, "It is over.", 14, Style.DIM)
	F._text(p, "%d likes" % likes_of(q), 15, Style.MARI); for c in _others(q) + q.said: F._text(p, "%s: %s" % c, 15)
	F._btn(v, "Liked" if q.like else "Like", func(): _like(q); F.show_app("feed")); if at != Vector3.INF: F._btn(v, "Take me there", func(): _open = ""; F._way(at, WORD.get(q.k, "There")), "%d m, %s" % [int(far), World.place_name(at)])
	_say_btn(F, v, q)
func _others(q: Dictionary) -> Array:
	var o := []; for i in 2: o.append([_somebody(int(q.seed) * 17 + i)[0], {"fire": ["Is everybody out?", "The engine just passed my house!"], "fight": ["Parking again, I bet.", "Both will drink tea together tomorrow."], "crash": ["Helmet! Belt! How often?", "The other one was at fault. I was not there."], "parade": ["On my way!", "Keep a place for me in front."]}.get(q.k, ["True.", "Our town, what to say."])[i]])
	return o
func _like(q: Dictionary) -> void:
	q.like = not q.like; var b: Brain = main.traffic.citizens.by_id.get(int(q.by)); if q.like and b and not q.get("thanked", false): q["thanked"] = true; b.opinion = minf(1.0, b.opinion + 0.03)
func _say_btn(F: Phone, v: Control, q: Dictionary) -> void: F._btn(v, "Write a comment", func(): F.close(); main.typing.open(func(t): say(q, t); F.open("feed"), "Your comment"))
## You write, and the person who posted answers as they are.
func say(q: Dictionary, t: String) -> void:
	t = t.strip_edges().left(140); if t == "": return
	q.said.append(["You", t]); var b: Brain = main.traffic.citizens.by_id.get(int(q.get("by", 0))); if b: q.said.append([b.name, Reply.answer(b, t)[0]])
	q.said = q.said.slice(-8); GameState.count("comment")
func _photo(p: Control, f: String) -> void:
	if not FileAccess.file_exists(Phone.PHOTOS + f): return
	var t := TextureRect.new(); t.texture = ImageTexture.create_from_image(Image.load_from_file(Phone.PHOTOS + f)); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2(240, 140); p.add_child(t)
func _tab_mine(F: Phone, v: VBoxContainer) -> void:
	var D := deal(); if D.size() > 0: F._btn(v, "%s pays ₹%d" % [D.name, D.pay], F._way.bind(Vector3(D.p[0], D.p[1], D.p[2]), D.name), "Done for today. Thank you!" if D.done else "Take a photo in front of it today and post it")
	elif fans() < 100: F._text(v, "With 50 followers people greet you. With 100 a shop may pay for a photo.", 14, Style.DIM)
	if book().mine.is_empty(): F._text(v, "You have not posted anything yet.")
	for q in book().mine.slice(0, 8):
		var p := F._card_(v); if q.k == "pic": _photo(p, q.f)
		F._text(p, "%s%s\n%d likes" % ["Live, best moment %d watching. " % int(q.peak) if q.k == "live" else "", ago(q.h), my_likes(q)], 14); F._btn(p, "Comments", func(): _open = q.f; F.show_app("feed"))
func _tab_post(F: Phone, v: VBoxContainer) -> void:
	var fs := Array(DirAccess.get_files_at(Phone.PHOTOS)).filter(func(f): return f.ends_with(".jpg") and not book().mine.any(func(q): return q.f == f)) if DirAccess.dir_exists_absolute(Phone.PHOTOS) else []; fs.sort_custom(func(a, b): return FileAccess.get_modified_time(Phone.PHOTOS + a) > FileAccess.get_modified_time(Phone.PHOTOS + b))
	F._btn(v, "Take a new photo", F.show_app.bind("cam")); if fs.is_empty(): F._text(v, "No new photo to post."); return
	for f in fs.slice(0, 5): var p := F._card_(v); _photo(p, f); F._text(p, Album.text(f), 13, Style.DIM); F._btn(p, "Post this", func(): post(f); _tab = "mine"; F.show_app("feed"))

func _process(dt: float) -> void:
	if main.state != main.PLAY or not World.P: return
	if _vp: var on: bool = _show != null and is_instance_valid(_show) and _show.is_inside_tree() and main.phone.on; _tick -= dt; if on and _tick <= 0: _tick = 0.12; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if live.size() > 0: _live(dt)
	_hello -= dt; if _hello <= 0: _hello = randf_range(45.0, 90.0); _greet()
	_t -= dt; if _t > 0: return
	_t = 2.0; scan(); count_fans()
