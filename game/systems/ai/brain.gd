class_name Brain
## The mind of one person: a personality, needs that grow, a job with working hours, and a memory of you.
## Every few seconds it scores everything it could do and picks one of the best (utility AI).
## Reactions to danger, kindness and crime are scored the same way, so two people rarely answer the same event alike.

# name: [gesture, held item, place it happens at ("" = right here), shortest s, longest s, base score, need it answers, how much it answers]
const DO := {
	"walk": ["", "", "", 14, 40, 0.42, "", 0.0], "stroll": ["", "", "", 14, 30, 0.22, "fun", 0.2], "carry_bag": ["", "bag", "", 18, 40, 0.16, "", 0.0], "carry_load": ["load", "load", "", 20, 45, 0.05, "", 0.0], "jog": ["", "", "", 20, 50, 0.04, "fun", 0.5],
	"phone_call": ["call", "phone", "", 10, 26, 0.17, "social", 0.5], "phone_walk": ["call", "phone", "", 14, 30, 0.12, "social", 0.4], "phone_scroll": ["scroll", "phone", "", 8, 24, 0.20, "fun", 0.4], "selfie": ["selfie", "phone", "", 5, 9, 0.05, "fun", 0.3], "photo": ["film", "phone", "", 5, 10, 0.05, "fun", 0.3],
	"look_around": ["look", "", "", 4, 9, 0.12, "", 0.0], "check_time": ["watch", "", "", 2, 4, 0.08, "", 0.0], "wait": ["fold", "", "", 6, 14, 0.09, "tired", 0.1], "stand": ["akimbo", "", "", 5, 12, 0.09, "tired", 0.1], "stretch": ["stretch", "", "", 5, 9, 0.05, "tired", 0.2], "yoga": ["yoga", "", "", 12, 25, 0.02, "fun", 0.4], "dance": ["dance", "", "", 6, 14, 0.02, "fun", 0.8], "fan": ["fan", "paper", "", 6, 12, 0.03, "tired", 0.2],
	"read": ["read", "paper", "", 14, 34, 0.08, "fun", 0.4], "sit_ground": ["", "", "", 14, 40, 0.06, "tired", 0.7], "sit_bench": ["", "", "bench", 14, 40, 0.18, "tired", 0.9], "sit_phone": ["scroll", "phone", "bench", 14, 34, 0.12, "tired", 0.8],
	"tea": ["drink", "glass", "tea", 14, 30, 0.20, "thirst", 0.9], "snack": ["eat", "plate", "stall", 12, 24, 0.16, "hunger", 0.7], "shop": ["talk", "", "shop", 8, 18, 0.16, "hunger", 0.3], "browse": ["look", "", "shop", 6, 14, 0.12, "fun", 0.3], "bus_wait": ["watch", "", "bus", 18, 45, 0.14, "", 0.0],
	"view_photo": ["film", "phone", "view", 6, 14, 0.30, "", 0.0], "view_selfie": ["selfie", "phone", "view", 5, 10, 0.22, "fun", 0.2], "view_admire": ["lookup", "", "view", 7, 16, 0.30, "fun", 0.2], "view_point": ["point", "", "view", 4, 8, 0.12, "", 0.0], "view_rest": ["", "", "view", 14, 30, 0.12, "tired", 0.6],
	"wade": ["splash", "", "wade", 12, 30, 0.55, "fun", 0.6], "wade_photo": ["selfie", "phone", "wade", 6, 12, 0.14, "fun", 0.3], "wade_look": ["akimbo", "", "wade", 8, 18, 0.18, "tired", 0.2],
	"pray": ["pray", "", "temple", 8, 20, 0.20, "faith", 0.9], "sweep": ["sweep", "broom", "", 14, 34, 0.03, "", 0.0], "sell": ["shout", "", "vendor", 8, 20, 0.02, "", 0.0], "serve": ["akimbo", "", "vendor", 10, 24, 0.02, "", 0.0],
	"farm": ["sweep", "broom", "", 14, 30, 0.0, "", 0.0], "chat": ["talk", "", "", 14, 40, 0.22, "social", 0.9], "argue": ["argue", "", "", 7, 14, 0.03, "", 0.0], "wave": ["wave", "", "", 2, 4, 0.05, "social", 0.1], "hail_auto": ["hail", "", "", 5, 12, 0.05, "", 0.0], "patrol": ["", "", "", 20, 45, 0.0, "", 0.0], "guide": ["point", "", "", 5, 10, 0.02, "", 0.0], "sightsee": ["lookup", "", "", 6, 14, 0.04, "fun", 0.5],
}
const MOVING := ["walk", "stroll", "carry_bag", "carry_load", "jog", "phone_walk", "patrol"]
# job: [start hour, end hour, what they do on shift, what they do otherwise]
const JOBS := {
	"doctor": [9, 18, {"walk": 1.4, "phone_call": 1.8, "check_time": 1.6}, {"stroll": 1.5, "tea": 1.4, "read": 1.5}], "nurse": [8, 17, {"walk": 1.4, "check_time": 1.6}, {"carry_bag": 2, "bus_wait": 1.6, "chat": 1.5}], "teacher": [8, 16, {"walk": 1.4, "read": 2}, {"read": 2, "carry_bag": 2, "tea": 1.4}], "bank clerk": [9, 17, {"walk": 1.4, "check_time": 1.8}, {"bus_wait": 1.6, "tea": 1.4, "phone_scroll": 1.4}],
	"shopkeeper": [8, 20, {"walk": 1.4, "tea": 1.5}, {"stroll": 1.4, "chat": 1.6}], "farmer": [6, 17, {"walk": 1.4, "carry_load": 1.0, "sit_ground": 1.8}, {"tea": 1.8, "chat": 1.6, "sit_ground": 1.6}],
	"office worker": [9, 18, {"walk": 1.4, "phone_walk": 2, "phone_call": 1.6, "tea": 1.4, "check_time": 2, "bus_wait": 1.5}, {"stroll": 1.5, "tea": 1.3, "sit_phone": 1.6, "bus_wait": 1.5}], "student": [8, 16, {"walk": 1.3, "phone_scroll": 1.8, "chat": 1.6, "bus_wait": 1.6, "read": 1.5}, {"selfie": 3, "chat": 1.8, "snack": 1.8, "phone_scroll": 1.8, "dance": 2.5}],
	"home maker": [7, 12, {"carry_bag": 4, "shop": 2.4, "sweep": 6, "pray": 1.5, "chat": 1.4}, {"stroll": 1.4, "chat": 1.6, "pray": 1.6, "carry_bag": 1.6}], "street vendor": [6, 24, {"sell": 26, "serve": 24}, {"walk": 1.4, "tea": 1.4}], "labourer": [7, 17, {"carry_load": 14, "walk": 1.3, "tea": 1.8, "sit_ground": 2.0, "stretch": 2}, {"tea": 1.8, "sit_ground": 2, "chat": 1.4}],
	"postman": [9, 17, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"electrician": [8, 18, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"traffic police": [7, 21, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"waste collector": [6, 13, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"delivery worker": [9, 21, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"gardener": [6, 17, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"mason": [8, 17, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"security guard": [6, 22, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"water supplier": [6, 18, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"milk seller": [4, 9, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"plumber": [8, 18, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"painter": [8, 17, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"health worker": [9, 16, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"newspaper boy": [4, 9, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"surveyor": [9, 17, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"cobbler": [8, 19, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"flower seller": [5, 20, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"tea boy": [6, 20, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"fisher": [4, 18, {"walk": 1.6, "tea": 1.8, "stand": 1.6}, {"stroll": 1.4, "tea": 1.6, "chat": 1.6, "sit_ground": 1.4}],
	"sweeper": [5, 11, {"sweep": 28}, {"sit_ground": 2, "tea": 1.7, "walk": 1.2}], "retired": [6, 10, {"stroll": 3, "yoga": 8, "read": 3, "tea": 1.6}, {"sit_bench": 2.6, "read": 3.2, "chat": 1.8, "tea": 1.5, "fan": 2.5}], "tourist": [8, 19, {"photo": 6, "selfie": 5, "sightsee": 7, "browse": 2, "stroll": 2.2, "guide": 2}, {"stroll": 2, "snack": 1.6}], "driver": [6, 22, {"stand": 2.4, "tea": 2, "read": 2.2, "chat": 1.7, "wait": 2}, {"walk": 1.4, "tea": 1.4}], "devotee": [5, 9, {"pray": 5, "walk": 1.5}, {"pray": 2.6, "stroll": 1.4, "chat": 1.3}], "police": [0, 24, {"patrol": 60, "stand": 8, "look_around": 7}, {}],
}
const NAMES := {"Tamil Nadu": ["Murugan", "Karthik", "Senthil", "Priya", "Kavitha", "Meena", "Ravi", "Divya", "Kumar", "Valli"], "Kerala": ["Unni", "Biju", "Rajesh", "Anjali", "Sreeja", "Lekha", "Vishnu", "Asha", "Jose", "Fathima"], "Karnataka": ["Manju", "Basava", "Girish", "Shilpa", "Kavya", "Roopa", "Naveen", "Sudha", "Raghu", "Lata"], "Telangana": ["Raju", "Imran", "Srinu", "Swapna", "Ayesha", "Lavanya", "Naresh", "Padma", "Yusuf", "Sirisha"], "Puducherry": ["Anand", "Louis", "Selva", "Marie", "Kavitha", "Meena", "Ravi", "Divya", "Kumar", "Valli"], "Andhra Pradesh": ["Ramana", "Satish", "Venkat", "Durga", "Lakshmi", "Sravani", "Prasad", "Jyothi", "Suresh", "Anitha"]}
const REGION := {"Punjab": 1, "Haryana": 1, "Chandigarh": 1, "West Bengal": 2, "Tripura": 2, "Assam": 2, "Odisha": 2, "Maharashtra": 3, "Goa": 3, "Gujarat": 4, "Rajasthan": 4, "Dadra and Nagar Haveli and Daman and Diu": 4, "Meghalaya": 5, "Mizoram": 5, "Nagaland": 5, "Manipur": 5, "Sikkim": 5, "Arunachal Pradesh": 5, "Jammu and Kashmir": 6, "Ladakh": 6}
const NORTH := [["Amit", "Rahul", "Suresh", "Pooja", "Sunita", "Neha", "Vikas", "Asha", "Imran", "Rekha"], ["Gurpreet", "Harjit", "Manpreet", "Simran", "Jaspreet", "Kiran", "Balwinder", "Neelam", "Ranjit", "Parminder"], ["Subho", "Arindam", "Bikash", "Mitali", "Sharmila", "Rupa", "Tapan", "Moushumi", "Rafiq", "Jaya"], ["Sachin", "Ganesh", "Prakash", "Snehal", "Vaishali", "Smita", "Nitin", "Manisha", "Dilip", "Shanta"], ["Jignesh", "Bhavesh", "Kishan", "Hetal", "Komal", "Payal", "Mahesh", "Geeta", "Salim", "Lalita"], ["Lalrin", "Tashi", "Donkupar", "Mary", "Pema", "Rosy", "Thoiba", "Grace", "Jigme", "Ibemhal"], ["Bashir", "Tariq", "Sonam", "Nasreen", "Rubina", "Dolma", "Yasin", "Shazia", "Ajay", "Parveena"]]
const HELLO := {"Tamil Nadu": "Vanakkam", "Kerala": "Namaskaram", "Karnataka": "Namaskara", "Telangana": "Namasthe", "Andhra Pradesh": "Namaskaram", "Puducherry": "Vanakkam"}
var npc                              # the body
var id := 0
var visitor := false                # came to see the sights: stays around the monument
var name := ""
var full := ""                       # with the initial the household shares
var job := "walker"
var look := ""
var folk := PackedStringArray()      # faith and way of life, see Folk
var tints := {}                      # colours, face and hair, see People: theirs for good
var brave := 0.5
var temper := 0.5
var kind := 0.5
var social := 0.5
var curious := 0.5
var health := 100.0
var opinion := 0.0                   # of the player, -1 hates .. +1 likes; kept while the game runs
var home := Vector3.INF             # their own front door
var work := {}                      # the place they work or study at
## Where their day has them now: "work", "home" (asleep) or "out".
func due() -> String:
	if job in ["street vendor", "police"]: return "out"
	var k: String = Citizens.now(self)[1]; return "out" if trail.size() > 0 or not k in Citizens.INSIDE else ("work" if k == "work" else "home")
var family := {}                     # id -> what they are to this person
var field := Vector3.INF             # a farmer's land
var plan: Array = []                 # today: [hour, kind, what, where, name]
var step := 0                        # the part of the plan they have reached
var trail := PackedVector3Array()    # the way they are on
var run := 0.0                       # metres done of it
var haste := 1.4
var circle: Array = []              # the people they sit with: [ids, hour, where, name]
var pos := Vector3.ZERO              # where they are, body or not
var seen_at := 0.0
var cab = null                       # the auto they are sitting in
var gone := false                    # dead, or locked up
func away() -> bool: return gone or is_instance_valid(npc) or is_instance_valid(cab)      # somebody else moves them now
var needs := {"hunger": 0.3, "thirst": 0.3, "tired": 0.2, "social": 0.3, "fun": 0.3, "faith": 0.2}
var last: Array[String] = []
var news: Array = []                 # what this person saw or was told: {what, text, you, bad, seen, t}
var friends := {}                    # other people's id -> how well known, 0..1
var r := RandomNumberGenerator.new()

static func make(seed_: int, state: String, job_ := "") -> Brain:
	var b := Brain.new(); b.id = seed_; b.r.seed = seed_; for k in ["brave", "temper", "kind", "social", "curious"]: b.set(k, clampf(b.r.randfn(0.5, 0.22), 0.02, 0.98))
	for k in b.needs: b.needs[k] = b.r.randf_range(0.05, 0.75)
	var w := {"office worker": 5, "student": 5, "home maker": 5, "labourer": 3, "sweeper": 1, "retired": 3, "tourist": 2, "driver": 2, "devotee": 2}; var t := b.r.randf() * 28.0; b.job = "student"
	for k in w: t -= w[k]; if t <= 0: b.job = k; break
	if job_ != "": b.job = job_
	var fem := b.r.randf() < 0.45 and not b.job in ["driver", "labourer", "police", "postman", "electrician", "mason", "security guard", "plumber", "tea boy", "newspaper boy", "fisher", "water supplier", "painter", "cobbler"] or b.job == "home maker"; var k2 := b.r.randf()
	if fem: b.look = "woman_elder" if b.job == "retired" or b.job == "home maker" and k2 > 0.72 else (["woman_kurta", "woman_tee"][int(k2 > 0.6)] if b.job in ["student", "tourist"] else ("woman_kurta" if k2 < 0.3 else "woman_sari"))
	elif b.job in ["retired", "devotee"] or b.job in ["street vendor", "labourer", "driver", "farmer", "shopkeeper"] and k2 < (0.35 if state in ["Tamil Nadu", "Kerala"] else 0.12): b.look = "man_veshti"
	elif b.job in ["office worker", "police", "doctor", "teacher", "bank clerk", "traffic police", "postman", "security guard"]: b.look = "man_formal" if b.job in ["police", "traffic police", "postman", "security guard"] or k2 < 0.7 else "man_shirt"
	else: b.look = "man_tee" if b.job in ["student", "tourist"] and k2 < 0.75 or k2 > 0.8 else "man_shirt"
	# the newer clothes: chosen by the person's own number, so nothing else about them changes
	var k3 := absi(hash([seed_, "clothes"])) % 100; var hindi := state in ["Rajasthan", "Punjab", "Haryana", "Delhi", "Uttar Pradesh"]
	if b.look == "woman_kurta" and k3 < 45 or b.look == "woman_sari" and k3 < (24 if hindi else 8): b.look = "woman_salwar"
	elif b.look == "man_veshti" and not b.job in ["retired", "devotee"] and k3 < 75: b.look = "man_lungi"
	elif b.look == "man_shirt" and b.job in ["electrician", "mason", "plumber", "painter", "mechanic", "worker"] and k3 < 40: b.look = "man_work"
	elif b.look == "man_shirt" and b.job in ["labourer", "street vendor", "farmer", "fisher", "driver"] and k3 < (30 if state in ["Tamil Nadu", "Kerala"] else 8): b.look = "man_lungi"
	elif b.look == "man_shirt" and k3 > (70 if hindi or state in ["Telangana", "Maharashtra"] else 90): b.look = "man_kurta"
	var n: Array = NAMES.get(state, NORTH[REGION.get(state, 0)]); b.name = n[[3, 4, 5, 7, 9][b.r.randi() % 5] if fem else [0, 1, 2, 6, 8][b.r.randi() % 5]]; Folk.settle(b, state); return b
func tick(dt: float) -> void: for k in needs: needs[k] = minf(1.0, needs[k] + dt * {"hunger": 0.0030, "thirst": 0.0050, "tired": 0.0040, "social": 0.0050, "fun": 0.0050, "faith": 0.0015}[k])

## Everything this person could do now, scored. Only real places nearby are offered.
func options(spots: Dictionary, partner: bool) -> Array:
	var h := GameState.hour; var J: Array = JOBS.get(job, JOBS["office worker"]); var on: bool = h >= J[0] and h < J[1]; var mul: Dictionary = J[2] if on else J[3]; var o := []; var night := World.night
	for a in DO:
		var d: Array = DO[a]; if d[2] != "" and not spots.has(d[2]): continue
		if visitor and (a in MOVING or d[2] in ["shop", "bus"]) or a.begins_with("view_") and not visitor: continue
		if a == "chat" and not partner: continue
		if a in ["sell", "serve"] and job != "street vendor" or a == "patrol" and job != "police" or a == "carry_load" and job != "labourer" or a == "farm": continue
		var s: float = d[5]; if d[6] != "": var n: float = needs[d[6]]; s *= 0.25 + 2.6 * n * n
		s *= mul.get(a, 1.0)
		match a:
			"chat", "wave": s *= 0.4 + 1.3 * social
			"argue": s *= temper * temper * 4
			"jog", "yoga", "stretch": s *= 3.0 if h < 8.5 or h > 17 and h < 19.5 else 0.15; if look in CharacterRig.SKIRTS and a == "jog": s = 0
			"photo", "selfie", "sightsee", "browse": s *= 0.4 + 1.2 * curious
			"dance": s *= social * curious * 3
			"read", "sweep", "fan": s *= 1.0 - 0.8 * night
			"sit_ground", "sit_bench": s *= 1.3 if h > 11.5 and h < 15.5 else 1.0
			"pray": s *= 2.0 if h < 9 or h > 17.5 and h < 20 else 0.8
		if a in last: s *= 0.15
		if s > 0.001: o.append([a, s * r.randf_range(0.75, 1.25)])
	o.sort_custom(func(x, y): return x[1] > y[1]); return o
func choose(spots: Dictionary, partner: bool) -> String:
	var o := options(spots, partner); var top := mini(5, o.size()); if top == 0: return "walk"
	var sum := 0.0; for i in top: sum += o[i][1]
	var t := r.randf() * sum; var a: String = o[0][0]
	for i in top: t -= o[i][1]; if t <= 0: a = o[i][0]; break
	last.append(a); if last.size() > 3: last.pop_front()
	return a
func satisfied(a: String) -> void: var d: Array = DO.get(a, []); if d.size() > 0 and d[6] != "": needs[d[6]] = maxf(0.0, needs[d[6]] - d[7])

## What to do about something that just happened. ev: punch, crash, theft, scream, fight, horn, hurt
## Not everybody runs: about half the men and a third of the women hit back when somebody hits them.
func fights() -> bool:
	if job in ["police", "goon", "security guard"]: return true
	var g := absi(hash([id, "grit"])) % 100; return brave > 0.22 and g < (12 if look == "woman_elder" or job == "retired" else (32 if look.begins_with("woman") else 58))
func react(ev: String, dist: float, mine: bool) -> String:
	var near := clampf(1.0 - dist / 30.0, 0.0, 1.0); var danger: float = {"punch": 0.55, "fight": 0.7, "crash": 0.6, "theft": 0.5, "scream": 0.45, "horn": 0.1, "hurt": 0.2, "shot": 0.95, "fire": 0.35}.get(ev, 0.3); var fear := danger * near * (1.35 - brave) * (1.6 if mine else 1.0); var s := {}
	if job == "police": return "arrest" if ev != "horn" else "ignore"
	if ev == "horn": return "flinch" if near > 0.7 else "ignore"
	s["flee"] = fear * 0.92; s["cower"] = fear * (1.0 - brave) * 0.9; s["ignore"] = 0.16 + 0.25 * (1.0 - near) - 0.1 * float(mine); s["film"] = curious * (1.0 - fear) * 0.62 * float(not mine); s["watch"] = curious * 0.45 * (1.0 - fear) * float(not mine); s["shout"] = temper * 0.62 * near; s["call_police"] = (0.55 * kind + 0.25 * brave) * danger * 1.1 * float(ev != "scream"); s["help"] = kind * brave * 1.0 * float(ev in ["hurt", "crash", "punch"] and not mine)
	s["fight"] = brave * temper * (2.7 if mine else 0.7) * clampf(1.0 - opinion, 0.4, 1.8) * (health / 100.0); if ev == "theft": s["chase"] = brave * (1.5 if mine else 0.5)
	if look in ["woman_sari", "woman_elder"] or job == "retired": s["fight"] *= 0.45
	var best := "ignore"; var bs := -1.0
	for k in s: var v: float = s[k] * r.randf_range(0.75, 1.25); if v > bs: bs = v; best = k
	return best

## What they say when you talk to them: depends on what they think of you, their job, their need, the hour and the place.
func line() -> String:
	var P := World.P; var hi: String = HELLO.get(P.head.state, "Namaste"); var h := GameState.hour
	if opinion < -0.5: return pick(["You again? Stay away from me.", "I remember what you did. Go!", "One more step and I call the police."])
	if opinion < -0.1: return pick(["I'm not talking to you.", "Mind your hands this time.", "Hmph."])
	if plan.size() > 0 and r.randf() < 0.35: return today()
	if opinion > 0.6: return pick(["%s, my friend! Good to see you again." % hi, "Ah, it's you! All well?", "I told my family about you. Come home for food one day."])
	var L: Array = {"office worker": ["Late for office. Traffic like this every day!", "Meeting at %d. Must run." % (int(h) + 1)], "student": ["Exams next week. I haven't opened the book.", "Bunking? Me? Never.", "Did you see last night's match?"], "home maker": ["Tomato price went up again. Can you believe it?", "I must finish shopping before the sun gets hot."], "street vendor": ["Hot, hot! Fresh now only. What will you have?", "Business is slow in the heat, picks up by evening."], "labourer": ["Since six in the morning I am lifting. Good work, but heavy.", "One tea and I'm new again."], "sweeper": ["I clean, they throw. I clean again.", "Use the bin, please. That's all I ask."], "retired": ["In my days this road had two bicycles and one cow.", "Morning walk keeps the doctor away."], "tourist": ["Which way is %s, please?" % landmark(), "I took two hundred photos already!"], "driver": ["Need an auto? Coming, going, anywhere.", "Petrol price is killing us, boss."], "devotee": ["Come early, the queue is small at five.", "God is there. Everything will be fine."], "police": ["Drive slowly. No helmet, no mercy.", "Everything in order here. Move along."]}.get(job, ["Nice day."])
	if work.size() > 0 and r.randf() < 0.3: return pick(["I %s at %s, on the way to %s.", "You know %3$s? I %1$s there, at %2$s."].slice(0, 1)) % ["study" if job == "student" else "work", Life.title(work), World.place_name(Vector3(work.p[0], 0, work.p[2]))]
	var g := ["%s! I'm %s." % [hi, name], "Welcome to %s. This part is %s." % [P.head.name, P.head.area], "You should see %s. Everyone does." % landmark()]
	if needs.thirst > 0.75: g.append("So hot. I need something to drink.")
	if needs.hunger > 0.75: g.append("I haven't eaten since morning.")
	if h > 23 or h < 5: g.append("Getting late. Go home safe.")
	elif h > 16.5: g.append("Best time of the day, this light.")
	return pick(L) if r.randf() < 0.6 else pick(g)
## Their own day, in their own words.
## The hour as people say it: "5 in the evening".
static func clock_word(h: float) -> String:
	var n := posmod(roundi(h), 24); return "midnight" if n == 0 else ("noon" if n == 12 else "%d %s" % [(n + 11) % 12 + 1, "at night" if n < 4 or n >= 20 else ("in the morning" if n < 12 else ("in the afternoon" if n < 16 else "in the evening"))])
func today() -> String:
	var k := Citizens.due(self); var s := ""
	for i in range(k + 1, plan.size()): var q: Array = plan[i]; if q[0] > GameState.hour and (q[4] != plan[k][4]) and (q[1] == "home" or str(q[4]).strip_edges() != ""): s = ("Later I go %s, around %s." if q[1] == "home" else "Later I go to %s, around %s.") % ["home" if q[1] == "home" else q[4], clock_word(q[0])]; break
	var f := ""; if family.size() > 0: var id: int = family.keys()[r.randi() % family.size()]; f = " My %s %s." % [family[id], ["is waiting at home", "keeps calling me", "asked me to bring vegetables"][r.randi() % 3]]
	return ("I'm %s %s. " % ["an" if job.left(1) in "aeiou" else "a", "police officer" if job == "police" else job] if r.randf() < 0.5 else "") + (s if s != "" else "My day is over. Time to rest.") + f
func know(o: Brain) -> float: return friends.get(o.id, 0.45 if (id * 7 + o.id * 7) % 5 < 2 else 0.0)      # some have been neighbours for years
func learn(n: Dictionary) -> void:
	for q in news: if q.text == n.text: return
	var c := n.duplicate(); news.append(c); if news.size() > 4: news.pop_front()
	if n.you and not n.seen: opinion = clampf(opinion + (-0.2 if n.bad else 0.15), -1, 1)      # hearing it is weaker than seeing it
## The latest thing this person knows and o does not. News older than ten minutes is not news.
func news_for(o: Brain) -> Dictionary:
	for i in range(news.size() - 1, -1, -1):
		var n: Dictionary = news[i]; if Talk.clock - n.t < 600 and not o.news.any(func(q): return q.text == n.text): var c := n.duplicate(); c.seen = false; c["told"] = n.seen; return c
	return {}
static func landmark() -> String:
	for l in World.P.head.landmarks: if l.name != "": return l.name
	return "the market"
func pick(a: Array) -> String: return a[r.randi() % a.size()]
