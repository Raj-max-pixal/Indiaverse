class_name Venues
## Places the map data does not know: gym, radio studio, night club, games hall, workshop, licensed arms counter, a gang's back room.
## They stand at doors of real buildings near the start, but the businesses are invented. Known companies are placed as plain names where the data has no address.
const WANT := [["gym", 90.0], ["radio", 210.0], ["club", 260.0], ["games", 160.0], ["workshop", 120.0], ["arms", 300.0], ["gang", 380.0]]
## Small shops of one trade each; how many a place gets depends on how many doors it has.
const SMALL := [["tea", 45.0], ["vegetables", 70.0], ["coffee", 110.0], ["laptops", 150.0], ["tailor", 95.0], ["cakes", 180.0], ["pizza", 230.0], ["fishshop", 130.0], ["burger", 290.0], ["meat", 200.0], ["momo", 250.0], ["motors", 170.0]]
const NAMES := {"gym": ["Iron Temple Gym", "Veeram Fitness", "Bheema Gym"], "radio": ["Radio Thendral 94.6", "Radio Namma 91.9", "Radio Alai 98.3"], "club": ["Club Minnal", "The Banyan Lounge", "Neon Kadal"], "games": ["Goli Games Hall", "Potti Play Zone"], "workshop": ["Selvam Auto Works", "Raja Motors Service"], "arms": ["Kaveri Licensed Arms", "Southern Sports and Arms"], "gang": ["Old godown", "Rusty shutter"], "police": ["Town Police Station"], "fire": ["Fire and Rescue Station"]}
## Real companies by plain name; where exactly their door is was not in the map data, so the door is a guess and marked so.
const FIRMS := {"nagercoil": ["CapeStart"], "bengaluru": ["Google", "Infosys", "Wipro", "Flipkart"], "chennai": ["Zoho", "Tata Consultancy Services"], "hyderabad": ["Google", "Microsoft", "Amazon"]}
static func add(P: Place, life: Life) -> void:
	var F: Array = P.head.facilities if P.head.has("facilities") else []; P.head["facilities"] = F; if P.has_meta("venues"): return
	P.set_meta("venues", true); Doors.mend(P); var want: Array = WANT.duplicate(); for t in ["police", "fire"]: if not F.any(func(f): return f.t == t): want.append([t, 240.0])
	for n in FIRMS.get(P.id, []): if not F.any(func(f): return f.t == "office" and str(f.n).to_lower().begins_with(n.to_lower())): want.append(["office", 330.0, n])
	want.append_array(SMALL)
	var doors := life.doors(want.size() + 8, 30.0, 700.0, 77); var used := []
	for q in want:
		var best := {}; var bs := INF; for d in doors: if not d in used: var s := absf(d.far - q[1]); if s < bs: bs = s; best = d
		if best.is_empty(): break
		used.append(best); var nm: Array = NAMES.get(q[0], [""]); F.append({"t": q[0], "n": q[2] if q.size() > 2 else nm[absi(hash(P.id + q[0])) % nm.size()], "p": best.p, "yaw": best.yaw, "c": best.c, "guess": 1, "venue": true})
	var near_: Array = life.doors(14, 150.0, 760.0, 78).filter(func(d): return not used.any(func(u): return Vector2(u.p[0] - d.p[0], u.p[2] - d.p[2]).length() < 4.0))      # chosen apart, so that no other shop moves
	if near_.is_empty(): near_ = doors.filter(func(d): return not d in used)
	if near_.is_empty(): near_ = life.doors(3, 30.0, 2500.0, 79, 4000.0)
	if near_.size() > 0: var d: Dictionary = near_[0]; F.append({"t": "dealer", "n": DEALER[absi(hash(P.id)) % DEALER.size()], "p": d.p, "yaw": d.yaw, "c": d.c, "guess": 1, "venue": true})
	OwnPlaces.doors(P, life)
const DEALER := ["Kuruvi Old and Odd Things", "Pazhaya Porul Shop", "Kuruvi and Nobody, Antiques"]
