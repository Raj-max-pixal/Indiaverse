class_name Shows extends Node
## The cinema: four original films, four shows a day, three kinds of seat, tickets that are checked, and a film that takes its time or is skipped.
const FILMS := [["The Boat Called Amma", "Drama", "Tamil, U", "Two brothers, one boat, eleven years.", 2.4], ["Platform Number Seven", "Thriller", "Hindi, U/A", "A suitcase that nobody wants to open.", 2.0], ["Minnal Paatti", "Comedy", "Malayalam, U", "A grandmother learns to ride a scooter. Very fast.", 1.8], ["Monsoon Wicket", "Sport", "Kannada, U", "Eleven friends, one ball, no dry ground.", 2.2]]
const TIMES := [10.5, 14.0, 18.0, 21.0]
const SEATS := [["Front rows", 80, 0], ["Balcony", 120, 2], ["Recliner", 260, 4]]
var main: Node
static func tickets() -> Array: var T: Array = GameState.more.get("cinema", []); GameState.more["cinema"] = T; return T
static func film_at(day: int, t: int) -> int: return (day / 2 + t) % FILMS.size()
static func clock(h: float) -> String: return "%02d:%02d" % [int(h), roundi(fmod(h, 1) * 60)]
func board() -> void:
	var rows := []; for i in TIMES.size():
		var k := film_at(GameState.day, i); var q: Array = FILMS[k]; var r := {"n": "%s   %s" % [clock(TIMES[i]), q[0]], "d": "%s, %s, %d min\n%s" % [q[1], q[2], roundi(q[4] * 60), q[3]], "p": "from ₹%d" % SEATS[0][1], "c": [Color(0.9, 0.5, 0.2), Color(0.2, 0.3, 0.5), Color(0.9, 0.75, 0.2), Color(0.2, 0.6, 0.35)][k], "f": _seat.bind(i)}
		if GameState.hour > TIMES[i] + 0.6: r["off"] = "This show has begun"
		rows.append(r)
	main.board.open("Today at the cinema", "Doors open half an hour before the show.", rows)
func _seat(t: int) -> void: main.board.open(FILMS[film_at(GameState.day, t)][0], "Show at %s. Which seat?" % clock(TIMES[t]), SEATS.map(func(s): return {"n": s[0], "p": "₹%d" % s[1], "f": buy.bind(t, SEATS.find(s))}), [["Back", board]])
func buy(t: int, s: int) -> bool:
	if not main.life.pay(SEATS[s][1], "Cinema ticket"): return false
	tickets().append({"day": GameState.day, "t": t, "s": s, "film": film_at(GameState.day, t)}); main.board.close(); GameState.toast.emit("Ticket", "%s, %s, %s. Show it at the seat." % [FILMS[film_at(GameState.day, t)][0], clock(TIMES[t]), SEATS[s][0].to_lower()]); return true
func now() -> Dictionary:
	for q in tickets(): if int(q.day) == GameState.day and GameState.hour >= TIMES[int(q.t)] - 0.5 and GameState.hour < TIMES[int(q.t)] + 0.6: return q
	return {}
func enter() -> void:
	var L: Life = main.life; var q := now()
	if q.is_empty():
		var later: Array = tickets().filter(func(x): return int(x.day) == GameState.day and GameState.hour < TIMES[int(x.t)]); if later.is_empty(): board(); return
		L.ask("Ticket check", "Your show begins at %s. The doors open half an hour before." % clock(TIMES[int(later[0].t)]), [["Wait in the hall", func(): L.close(); L.skip(maxf(0.02, TIMES[int(later[0].t)] - 0.2 - GameState.hour))], ["Another film", board], ["All right", L.close]]); return
	if L.room.tvs.is_empty(): return
	tickets().erase(q); var F: Array = FILMS[int(q.film)]; var t: TvSet = L.room.tvs[0]; t.film = int(q.film); t.show_channel(3); var c: Vector3 = (L.room as Rooms).sofa + Vector3(0, 0, (int(SEATS[int(q.s)][2]) - 2) * 1.65); var from: float = maxf(GameState.hour, TIMES[int(q.t)] - 0.02); if GameState.hour < TIMES[int(q.t)] - 0.02: L.skip(TIMES[int(q.t)] - 0.02 - GameState.hour)
	var end: float = TIMES[int(q.t)] + F[4]; L.busy = {"act": "", "sit": 1.0, "left": maxf(5.0, (end - from) * 60.0), "tv": t, "film": true, "show": true, "at": L.room.position + c + Vector3.UP * 0.02, "yaw": PI, "back": main.player.global_position, "back_yaw": PI, "done": _over.bind(end, F)}
	L._hold_player(); main.player.cam.yaw = TAU; main.player.cam.pitch = -0.02; main.player.cam._want = 1.5; main.player.cam._height = 1.25; main.player.cam.snap(); GameState.toast.emit(F[0], "Phones silent, please. [E] goes to the end of the film.")
func _over(end: float, F: Array) -> void:
	var left := end - GameState.hour; if left > 0.02: main.life.skip(left)
	GameState.energy = minf(1, GameState.energy + 0.1); GameState.count("film"); GameState.toast.emit("The end", {"Drama": "Half the hall is wiping its eyes.", "Thriller": "It was the station master. It was always the station master.", "Comedy": "Your stomach hurts from laughing.", "Sport": "Everybody claps as if they had played."}[F[1]])
func at_spot(q: Array) -> bool:
	if q[1] == "poster": board(); return true
	return false
