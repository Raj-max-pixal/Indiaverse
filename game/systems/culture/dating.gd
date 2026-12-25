class_name Dating extends Node
## Inai, the dating app: only grown-ups, only people who are free. You like or pass, write, call, meet at a real place. A no is a no.
## Whoever becomes your partner goes on in the family book (Kin): love, outings, wedding.
const WOMEN := ["Meenakshi", "Farida", "Anjali", "Kaveri", "Sharon", "Tamilselvi", "Revathi", "Nandini", "Ishani", "Zeenat", "Malar", "Deepa"]
const MEN := ["Arun", "Rahim", "Vetri", "Joseph", "Karthik", "Sanjay", "Naveen", "Iqbal", "Prakash", "Surya", "Dinesh", "Manoj"]
const JOBS := ["nurse", "bus driver", "software tester", "tailor", "school teacher", "chef", "lawyer", "vet", "bank clerk", "sound engineer", "pharmacist", "architect"]
const LIKES := ["long walks by the sea", "old film songs", "very hot biryani", "stray dogs", "cricket on Sunday", "books with sad endings", "night trains", "gardening on the roof", "silent mornings", "loud weddings", "chess", "riding in the rain"]
const LINES := ["My mother wrote this text. I changed only everything.", "Looking for somebody who shares the last piece of cake.", "I am punctual. Yes, I know. Here.", "I laugh at my own jokes, so you do not have to.", "Tell me the best tea stall and we talk further.", "No games, please. Except carrom.", "I talk to plants. They have not complained.", "Good morning messages without pictures of roses, please."]
## What you can write: [text, warm for most, answer when it goes well, answer when not]
const TALK := [["What did you do today?", 0.12, "Work, traffic, work. And then your message. That was the good part.", "Many things. Too long to type."], ["You like %s? Tell me!", 0.18, "Yes! Finally somebody reads the text. I could write three pages about it.", "I wrote that long ago. But all right, yes."], ["What makes you laugh?", 0.14, "People who fall over their own words. Like me, now.", "Hm. Not this question."], ["You are very beautiful", 0.06, "Thank you. And what else do you see?", "Everybody writes that. Read the text."], ["Do you want children?", 0.05, "One day, maybe. First a coffee, yes?", "Slow, slow! We do not even know the colour of our shoes."], ["Send me your address", -0.25, "No. We do not know each other yet.", "No. Please do not ask that again."]]
var main: Node
var _soon: Array = []              # [playtime, what]
var _vp: SubViewport
var _rig: CharacterRig
static func book() -> Dictionary:
	var b: Dictionary = GameState.more.get_or_add("inai", {}); for q in [["seek", ""], ["seen", []], ["pals", {}], ["n", 0], ["day", -1], ["left", 0]]: if not b.has(q[0]): b[q[0]] = q[1]
	return b
## One person of the app, the same each time for the same number. All of them are 23 to 41 years old.
static func who(id: int) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = id * 7919 + 13; var w: bool = {"women": true, "men": false}.get(book().seek, id % 2 == 0) if id < 100000 else id >= 200000; if id >= 100000: r.seed = id
	var k := (200000 if w else 100000) + (id % 100000); r.seed = k; var n: String = (WOMEN if w else MEN)[r.randi() % 12]; var a := r.randi() % LIKES.size(); var b := (a + 1 + r.randi() % (LIKES.size() - 1)) % LIKES.size()
	return {"id": k, "n": n, "age": 23 + r.randi() % 19, "job": JOBS[r.randi() % JOBS.size()], "look": ["woman_kurta", "woman_sari", "woman_salwar", "woman_tee"][r.randi() % 4] if w else ["man_shirt", "man_tee", "man_kurta", "man_formal"][r.randi() % 4], "likes": [LIKES[a], LIKES[b]], "line": LINES[r.randi() % LINES.size()], "yes": r.randf(), "col": Color.from_hsv(r.randf(), 0.55, 0.62)}
func _caller(q: Dictionary) -> Dictionary: return {"n": q.n, "r": "From Inai", "look": q.look, "c": q.col, "id": int(q.id) % 97}
static func pals() -> Dictionary: return book().pals
static func pal(id: int) -> Dictionary: return pals().get(str(id), {})
func arrive() -> void: _soon.clear()
func morning() -> void: var b := book(); if int(b.day) != GameState.day: b.day = GameState.day; b.left = 8

# --- the app ---------------------------------------------------------------------------------------------
func app(ph: Phone) -> void:
	morning(); var b := book(); var v := ph._title("Inai", "Two leaves, one heart. For grown-ups who are free. Everybody here is made up.")
	if Kin.mate().size() > 0: ph._text(v, "You are with %s. The app is closed for you, and that is a good thing." % Kin.mate().n, 18); ph._btn(v, "Family", ph.show_app.bind("kin")); return
	if b.seek == "": ph._text(v, "Whom would you like to meet?", 18); for q in [["Women", "women"], ["Men", "men"], ["Both", "all"]]: ph._btn(v, q[0], func(): b.seek = q[1]; ph.show_app("inai"))
	if b.seek == "": return
	for id in pals(): var p := who(int(id)); var m: Dictionary = pals()[id]; if m.st == "match": ph._btn(v, "%s, %d" % [p.n, p.age], chat.bind(ph, int(id)), ("♥ ".repeat(1 + int(float(m.w) * 4)) + ("  %s" % m.last if m.has("last") else "Write the first word")).left(70))
	var q := next(); if q.is_empty(): ph._text(v, "No new people today. Come back tomorrow, or go out into the street: there are people too.", 16); _off(); ph._btn(v, "Show me: " + {"women": "women", "men": "men", "all": "everybody"}[b.seek], _seek.bind(ph)); return
	_face(v, q); ph._text(v, "%s, %d" % [q.n, q.age], 25, Color.WHITE); ph._text(v, "%s in %s" % [String(q.job).capitalize(), World.P.head.name], 15, Style.MARI); ph._text(v, "\"%s\"" % q.line, 16); ph._text(v, "Likes %s and %s." % q.likes, 15, Style.DIM)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); for k in [["Pass", false, Color("5a5f6a")], ["Like", true, Color("d0406a")]]: var c := Style.button(k[0], 20, choose.bind(ph, int(q.id), k[1])); c.alignment = HORIZONTAL_ALIGNMENT_CENTER; c.custom_minimum_size = Vector2(130, 46); c.add_theme_stylebox_override("normal", Style.box(k[2], 12, 10)); h.add_child(c)
	ph._btn(v, "Show me: " + {"women": "women", "men": "men", "all": "everybody"}[b.seek], _seek.bind(ph))
func _seek(ph: Phone) -> void: var b := book(); b.seek = {"women": "men", "men": "all", "all": "women"}[b.seek]; ph.show_app("inai")
func next() -> Dictionary:
	var b := book(); if int(b.left) <= 0: return {}
	for i in 60: var q := who(int(b.n) + i + 1); if not float(q.id) in b.seen and not int(q.id) in b.seen: return q
	return {}
## A picture of the person: one small figure in a room of its own, drawn once.
func _face(v: Control, q: Dictionary) -> void:
	_off(); var c := SubViewportContainer.new(); c.custom_minimum_size = Vector2(270, 190); c.stretch = true; v.add_child(c); _vp = SubViewport.new(); _vp.own_world_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; c.add_child(_vp)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = q.col.lightened(0.25); e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(1, 0.95, 0.9); e.environment.ambient_light_energy = 0.7; _vp.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 0.6, 0); l.light_energy = 0.9; _vp.add_child(l); _rig = _figure(q); _vp.add_child(_rig); _rig.act = "greet" if int(q.id) % 3 == 0 else ""; var cam := Camera3D.new(); _vp.add_child(cam); cam.fov = 26; cam.position = Vector3(0.12, 1.50, 1.75); cam.rotation = Vector3(-0.035, 0.07, 0)
static func _figure(q: Dictionary) -> CharacterRig:
	var r := RandomNumberGenerator.new(); r.seed = hash(q.n); var t := {"skin": Npc.SKINS[r.randi() % 4]}; for k in Npc.LOOKS[q.look]: t[k] = Npc.LOOKS[q.look][k][r.randi() % Npc.LOOKS[q.look][k].size()]
	return CharacterRig.make(q.look, t)
func _off() -> void: _rig = null; _vp = null
func choose(ph: Phone, id: int, yes: bool) -> void:
	var b := book(); b.seen.append(id); b.n = int(b.n) + 1; b.left = int(b.left) - 1; if b.seen.size() > 200: b.seen = b.seen.slice(-200)
	if yes: Sfx.play("coin", -12, 1.4); GameState.count("like"); if float(who(id).yes) < 0.62: _soon.append([GameState.playtime + randf_range(5.0, 16.0), func(): _match(id)])
	ph.show_app("inai")
func _match(id: int) -> void:
	if Kin.mate().size() > 0 or pal(id).size() > 0: return
	var q := who(id); pals()[str(id)] = {"st": "match", "w": 0.2, "said": [], "no": 0, "ask": -1}; Phone.msg("Inai", "%s likes you too! Write something nice." % q.n); Sfx.play("complete", -14); GameState.toast.emit("It is a match", "%s, %d. Phone, Inai." % [q.n, q.age]); if main.phone.on and main.phone.app == "inai": main.phone.show_app("inai")
func chat(ph: Phone, id: int, line := "") -> void:
	var q := who(id); var m := pal(id); if m.is_empty(): ph.show_app("inai"); return
	ph.app = "inai"; for c in ph._page.get_children(): ph._page.remove_child(c); c.queue_free()
	var v := ph._title(q.n, "%d, %s. %s" % [q.age, q.job, "♥".repeat(1 + int(float(m.w) * 4))]); _face(v, q); for s in m.said.slice(-4): ph._text(v, ("You: " if s[0] == 0 else "%s: " % q.n) + s[1], 15, Style.TEAL.lightened(0.5) if s[0] == 0 else Style.CREAM)
	if line != "": ph._text(v, line, 14, Style.MARI)
	if int(m.get("tired", -1)) == GameState.day: ph._text(v, "%s went to sleep. Write again tomorrow." % q.n, 14, Style.DIM)
	else: for i in TALK.size(): if not i in m.get("done", []) and not float(i) in m.get("done", []): ph._btn(v, TALK[i][0] % q.likes[0] if TALK[i][0].contains("%s") else TALK[i][0], write.bind(ph, id, i))
	ph._btn(v, "Call", func(): main.culture.calls.dial(_caller(q), _call.bind(id))); ph._btn(v, "Ask to meet", ask.bind(ph, id)); ph._btn(v, "End it politely", func(): pals().erase(str(id)); Phone.msg("Inai", "You and %s went separate ways. No hard feelings." % q.n); ph.show_app("inai"))
func _talked(m: Dictionary, a: String, b: String) -> void: m.said.append([0, a]); m.said.append([1, b]); m["last"] = b; while m.said.size() > 12: m.said.pop_front()
func write(ph: Phone, id: int, i: int) -> void:
	var q := who(id); var m := pal(id); var t: Array = TALK[i]; var good := randf() < 0.55 + float(m.w) * 0.6; if i == 5: good = false
	m.w = clampf(float(m.w) + float(t[1]) * (1.0 if good else (0.2 if t[1] > 0 else 1.0)), 0, 1); _talked(m, t[0] % q.likes[0] if t[0].contains("%s") else t[0], t[2] if good else t[3]); var d: Array = m.get_or_add("done", []); d.append(i); Sfx.play("coin", -16, 1.6)
	if float(m.w) <= 0.0: pals().erase(str(id)); Phone.msg("Inai", "%s does not want to write any more. That is to be respected." % q.n); ph.show_app("inai"); return
	if d.size() >= 3 and d.size() % 3 == 0: m["tired"] = GameState.day; if d.size() >= 6: m.done = [5]
	chat(ph, id)
## Would you like to meet? They decide. Twice no means no.
func ask(ph: Phone, id: int) -> void:
	var q := who(id); var m := pal(id); if int(m.ask) == GameState.day: chat(ph, id, "You asked today already. Give it time."); return
	m.ask = GameState.day
	if float(m.w) < 0.42: m.no = int(m.no) + 1; _talked(m, "Shall we meet?", "Not yet. Let us write a little more first." if int(m.no) < 2 else "No. I am sorry. I wish you all the best."); if int(m.no) >= 2: pals().erase(str(id)); GameState.toast.emit(q.n + " said no", "A no is a no. The app will not show them again."); ph.show_app("inai"); return
	if float(m.w) < 0.42: chat(ph, id); return
	_talked(m, "Shall we meet?", _go(id)); chat(ph, id)
func _go(id: int) -> String:
	var q := who(id); var M: Meet = main.culture.meet; var s := M.find("food" if id % 2 else "park"); if s.is_empty() or not M.ask(_caller(q), s, _date.bind(id), func(): _after(id)): return "I would love to, but where? Everything is far from here."
	return "Yes! I am at %s. I wear what is in the picture, so that you find me." % s[1]
func _date(_m: Meet, id: int) -> Array:
	var q := who(id); var n: String = q.n; var m := pal(id); if m.is_empty(): return [[n, "Hello and goodbye."]]
	var plus := func(d: float) -> void: m.w = clampf(float(m.w) + d, 0, 1)
	return [[n, "Hello! You look like your picture. That is already more than usual."], ["You", "And you look better than yours."], {"w": n, "t": "Now say something clever.", "opts": [["I was clever all morning, now it is empty", func(): plus.call(0.12); return [[n, "Ha! Good. Then we can talk normally."]]], ["I own three cars", func(): plus.call(-0.06); return [[n, "And I own two feet. They brought me here on time."]]], ["Tell me about %s" % q.likes[1], func(): plus.call(0.16); return [[n, "You remembered that! How much time do you have?"]]]]},
		[n, "I told my sister where I am, by the way. Rule number one."], ["You", "A very good rule."], {"w": n, "t": "Shall we walk a little?", "opts": [["With pleasure", func(): plus.call(0.10); return [[n, "Slowly, please. I want it to take long."]]], ["I have to go soon", func(): plus.call(-0.05); return [[n, "Then we walk fast."]]]]}, [n, "This was nice. Really. Write to me when you are home, so that I know that you are."]]
func _after(id: int) -> void:
	var q := who(id); var m := pal(id); if m.is_empty(): return
	m["met"] = int(m.get("met", 0)) + 1; main.life.skip(1.0); GameState.count("date"); if float(m.w) < 0.55 or int(m.met) < 2 and float(m.w) < 0.8: GameState.toast.emit(q.n, "A good first hour. Meet again to know more." if float(m.w) >= 0.4 else "It was polite. More was not in it."); return
	main.life.ask(q.n, "I deleted the app this morning. What do you say?", [["Me too. Let us be together", together.bind(id)], ["I need more time", func(): main.life.close(); GameState.toast.emit(q.n, "Time is all right. I like slow things.")]])
func together(id: int) -> void:
	main.life.close(); var q := who(id); if Kin.mate().size() > 0: return
	Kin.book()["mate"] = {"n": q.n, "look": q.look, "job": q.job, "trait": "met through two leaves", "wed": false, "since": GameState.day, "last": -1}; Kin.book().love[q.n] = clampf(float(pal(id).w) * 0.6, 0.25, 0.6); book().pals = {}; Sfx.play("complete", -8); GameState.toast.emit("You and %s" % q.n, "Phone, Family: go out together, one day perhaps a wedding."); Phone.msg("Amma", "Who is this %s? Nila told me. Bring them home. I cook." % q.n)
# --- they call ---------------------------------------------------------------------------------------------
func callers() -> Array:
	var o := []; if Kin.mate().size() > 0: return o
	for id in pals(): var m: Dictionary = pals()[id]; if m.st == "match" and float(m.w) > 0.3: o.append([_caller(who(int(id))), _call.bind(int(id))])
	return o
func _call(id: int) -> Dictionary:
	var q := who(id); var m := pal(id); if m.is_empty(): return {"say": "I think we said goodbye already. Take care."}
	var warm := func(d: float) -> void: m.w = clampf(float(m.w) + d, 0, 1)
	var o: Array = [["Nice to hear your voice", func(): warm.call(0.06); return {"say": "It sounds different from the messages. Warmer. Good night, or good day, whatever it is."}]]
	if not main.culture.meet.on() and float(m.w) >= 0.42: o.append(["Shall we meet now?", func(): return {"say": _go(id)}])
	o.append(["I am busy, I am sorry", func(): warm.call(-0.02); return {"say": "No problem. Work first, then me. But then me!"}]); return {"say": ["Hello, it is %s. From the two leaves." % q.n, ["I wanted to know if you are real.", "I saw a dog with a hat and had to tell somebody."][randi() % 2]], "opts": o}
func _process(dt: float) -> void:
	if is_instance_valid(_rig) and _rig.is_inside_tree(): _rig.animate(dt)
	if main.state != main.PLAY: return
	for q in _soon: if GameState.playtime > float(q[0]): _soon.erase(q); q[1].call(); return
