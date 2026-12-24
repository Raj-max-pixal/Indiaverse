class_name Talk
## What people say. Two residents build a conversation from who they are, the hour, the place and what they have seen;
## news travels from person to person, so the street slowly hears what you did. Everything is worked out on this PC.
static var used: Array[String] = []          # lines heard lately anywhere on the street, so it does not repeat itself
static var clock := 0.0                      # seconds of play; dates the news

# topic: [speaker, line, answer, line, ...] in turns. {me} {you} names, {place} {spot} {street} {food} {price} filled in
const SMALL := {
	"price": [["Onion is {price} rupees a kilo now. Did you see?", "{price}? Last week it was half of that!", "The shop near {street} gives a little less.", "I will go there on the way home, then.", "Go before six. After that only small ones are left."], ["Auto fellow asked me hundred rupees for two kilometres.", "Did you pay?", "I paid seventy and one long argument.", "Then you won. I always lose."]],
	"traffic": [["{street} is blocked again. One bus, two cars, nobody will reverse.", "Every evening it is the same.", "If one person waits two minutes, all will go.", "Who will be that one person?"], ["That bus nearly touched my elbow!", "Walk on the inside, {you}. These drivers look only at the phone.", "At least he used the horn.", "Horn is not a brake."], ["They put a signal, but who is stopping?", "I stop.", "Yes, and everyone behind you is honking.", "Let them honk. I will reach alive."]],
	"food": [["Did you eat?", "Not yet. You?", "One {food} in the morning, that's all.", "Come, we will eat something. My treat.", "Your treat? Then I am hungry."], ["The {food} here has become very good.", "New person is cooking, that is why.", "Don't tell everyone. The queue is long already."]],
	"family": [["How is everyone at home?", "All fine. My daughter got ninety-one in maths.", "Super! She takes after her mother.", "That's what her mother also says."], ["When is the wedding?", "In {month}. The hall is booked, the cook is not.", "My cousin cooks for five hundred people. I'll give his number.", "You saved me, {you}."], ["Your son is still in the city?", "Yes. He calls on Sunday and says he is eating well.", "Is he?", "No. I can hear the noodles in his voice."]],
	"cricket": [["Did you see the match?", "Don't tell me! I recorded it.", "Okay, okay. But watch the last over.", "Now you told me everything!"], ["They should send the left-hander first.", "He gets out in two balls.", "Two balls, but what two balls!"]],
	"work": [["How is work?", "Work is there. Salary is also there. Only sleep is not there.", "Take one day leave.", "On that day also they will call."], ["My manager wants it by evening.", "What does he want?", "He also doesn't know. But by evening."]],
	"study": [["How much did you finish?", "Two chapters.", "Out of?", "Eleven.", "Good. I finished the index."], ["Tomorrow is the last date for the form.", "Tomorrow? You said next week!", "I said check the website.", "Come fast, the browsing centre closes at eight."]],
	"heat": [["What heat today!", "Even the crows are sitting in the shade.", "Drink something. Your face has gone red.", "Let's stand under that roof for two minutes."], ["Morning itself it is like this. What about afternoon?", "Afternoon nobody should come out.", "Tell that to my boss."]],
	"night": [["So late and still outside?", "Shop work finished only now. You?", "Walking a little. Food must go down.", "Go home by the lighted road."], ["The street is nice now, no? Quiet.", "This is the only time I can hear my own thoughts.", "And the dogs.", "Yes, and the dogs."]],
	"morning": [["You're early today!", "Doctor said walk forty minutes. I walk twenty and drink tea for twenty.", "Total is forty. Correct only."], ["Fresh air is only till eight o'clock.", "After that it is all horn and smoke.", "So walk fast, {you}."]],
	"place": [["More visitors than usual for {spot}.", "Holiday season. Not one room is free.", "Good for the shops, at least.", "And bad for finding a seat in the bus."], ["You know, I live ten minutes from {spot} and I last went in as a child.", "Everybody here is like that.", "This Sunday, we go. Fixed?", "Fixed. You said this last year also."], ["They want to widen {street}.", "Where will all these shops go?", "That's what my uncle is asking them."]],
	"phone": [["Your phone is new?", "Second hand. Camera is good.", "Take one photo of me, then.", "Stand there. Smile. Not that much!"], ["I sent you ten messages!", "It was on silent.", "For three days?", "...it is a very silent phone."]],
	"mall": [["You went to the new mall?", "Went. The cold air is free, that is the best thing in it.", "You bought anything?", "One coffee. For that price I could have bought the cup."], ["Which shop has good shoes?", "Any shop. Press them near the toe first.", "And the price?", "Say half, then walk slowly to the door."], ["My wife asked for jasmine and I brought marigold.", "And you are still alive?", "I am sleeping in the hall, {you}."]],
	"film": [["That new film is still running?", "Third week. The songs are good, the story went out for tea.", "Then I will go for the songs.", "Take a corner seat. The middle ones squeak."], ["Did you see the interval fight?", "I was in the line for popcorn!", "You missed the whole film, then."]],
	"dreams": [["If I win one lottery, I'll buy this whole street.", "And then?", "Then I'll put one bench and sit.", "You can sit now also, for free."], ["I am thinking of opening a small shop.", "What will you sell?", "Whatever you people ask for.", "Then sell patience. Nobody here has it."]],
	"health": [["My knee is telling rain will come.", "Your knee said that last week also.", "Last week it was the other knee."], ["You look tired, {you}.", "Mosquitoes had a meeting in my room.", "Close the window before six.", "They come through the door, like guests."]],
	"dogs": [["That brown dog follows me every day up to {street}.", "He knows you carry biscuits.", "I bought them for myself!", "Tell him that."]],
	"bus": [["Did the bus go?", "One went, full. People were hanging on the door.", "Next one?", "They say ten minutes. So, half an hour."]],
	"temple": [["You went for darshan?", "Early morning. No line at all.", "I went at ten. Two hours standing.", "Go on a weekday, {you}."]],
	"business": [["How is business today?", "Morning was dull. Now it's moving.", "Rain didn't come, that itself is good.", "Yes. Buy something also, don't only talk!"]],
	"visit": [["First time in {place}?", "Yes! We came to see {spot}.", "Go close to sunset. The light is beautiful.", "And where do we eat after that?", "Any small place with a crowd. Ask for {food}."], ["Is it far to {spot}?", "Walkable. Don't pay for an auto.", "The auto driver said it is very far.", "Of course he said."]],
}
const NEWS_WORD := {"punch": "hit someone", "fight": "started a fight", "hurt": "left a person lying on the road", "crash": "crashed into people", "theft": "took a vehicle", "scream": "made everybody run", "shot": "fired a gun", "fire": "started a fire"}

static func fill(t: String, me: Brain, you: Brain, r: RandomNumberGenerator) -> String:
	var P := World.P; var st := ""
	if t.contains("{street}"): st = _street(me)
	return t.format({"me": me.name, "you": you.name if you else "friend", "place": P.head.name, "spot": Brain.landmark(), "street": st, "food": ["idli", "dosa", "biryani", "parotta", "vada", "pongal"][r.randi() % 6], "price": [48, 55, 62, 70][r.randi() % 4], "month": ["January", "February", "April", "May", "August", "November"][r.randi() % 6]})
static func _street(b: Brain) -> String:
	var n := World.place_name(b.npc.global_position) if b.npc and is_instance_valid(b.npc) else ""; return n if n != "" and n != World.P.head.area else "the main road"
## Fresh lines first: whatever was heard recently on this street is passed over.
static func _fresh(pool: Array, r: RandomNumberGenerator) -> Variant:
	var o := pool.filter(func(q): return not str(q[0] if q is Array else q) in used); if o.is_empty(): o = pool
	var q = o[r.randi() % o.size()]; used.append(str(q[0] if q is Array else q)); if used.size() > 26: used.pop_front()
	return q

## A whole conversation between a and b: [[who (0 = a, 1 = b), line, mood], ...]
static func chat(a: Brain, b: Brain) -> Array:
	if a.news_for(b).is_empty() and b.news_for(a).is_empty() and a.r.randf() < 0.65: var here := Local.chat(a, b); if not here.is_empty(): return here
	var r := a.r; var o := []; var hi: String = Brain.HELLO.get(World.P.head.state, "Namaste"); var known: float = a.know(b)
	if known > 0.3: o.append([0, ["%s, how are you?", "Ei %s! Long time.", "%s! I was just thinking of you.", "Look who it is. %s!", "%s! You got thinner, or the shirt got bigger?", "Hey %s, one minute."][r.randi() % 6] % b.name, "talk"]); o.append([1, ["All good, %s. You?", "Going on, %s, going on.", "Oh, %s! Come, come.", "Same as yesterday, %s. That is a good thing.", "Alive and hungry, %s.", "Tell, %s, what news?"][r.randi() % 6] % a.name, "talk"])
	else: o.append([0, ["%s. Hot day, no?" if GameState.hour > 10 and GameState.hour < 17 else "%s. You are from here?", "Excuse me, %s..."][r.randi() % 2] % hi, "talk"]); o.append([1, ["%s. Tell me.", "%s. Yes?"][r.randi() % 2] % hi, "talk"])
	var n := a.news_for(b); if n.is_empty(): var m := b.news_for(a); if not m.is_empty(): _tell(o, 1, b, a, m)
	if not n.is_empty(): _tell(o, 0, a, b, n)
	for i in 2 if a.social + b.social > 1.35 and o.size() < 4 else 1:
		var s: Array = _fresh(SMALL[topic(a, b)], r); for k in s.size(): o.append([k % 2, fill(s[k], a if k % 2 == 0 else b, b if k % 2 == 0 else a, r), "laugh" if k == s.size() - 1 and r.randf() < 0.6 else "talk"])
	if a.temper + b.temper > 1.35 and r.randf() < 0.5: o.append([0, "You always say that. You are always wrong!", "argue"]); o.append([1, "Me wrong? Who told you {spot} closes at five?".format({"spot": Brain.landmark()}), "argue"]); o.append([0, "Okay, that was one time.", "laugh"])
	o.append([0, ["Okay, I'll make a move.", "Right, see you.", "Let me go, it's getting late.", "My phone is ringing. We will talk.", "I have to buy milk before they close.", "Enough gossip. Work is waiting."][r.randi() % 6], "talk"]); o.append([1, ["Okay, bye!", "Go carefully.", "Say hello at home.", "Come home on Sunday!", "See you, see you.", "Don't forget what I said!"][r.randi() % 6], "wave"]); return o
static func _tell(o: Array, w: int, a: Brain, b: Brain, n: Dictionary) -> void:
	o.append([w, "Did you hear? %s" % n.text, "talk"]); o.append([1 - w, ["Really? Here?", "Aiyo! When?", "What are you saying!"][a.r.randi() % 3], "talk"])
	o.append([w, "I saw it myself." if n.get("told", n.seen) else "Somebody at the tea stall told me.", "talk"]); o.append([1 - w, ("I'll keep away from that one." if n.bad else "Good people are still there.") if n.you else "What is happening to this town.", "talk"])
## What these two would talk about now.
static func topic(a: Brain, b: Brain) -> String:
	var h := GameState.hour; var w := {"price": 1.0, "traffic": 1.4, "food": 1.0 + a.needs.hunger + b.needs.hunger, "family": 1.2, "cricket": 0.8 * (a.curious + b.curious), "place": 0.9, "phone": 0.6, "dreams": 0.7, "health": 0.7, "dogs": 0.5, "mall": 0.9, "film": 0.7}; var j := [a.job, b.job]
	if h > 10.5 and h < 16: w["heat"] = 1.6
	if h > 19.5 or h < 4: w["night"] = 3.0
	if h > 4 and h < 8.5: w["morning"] = 3.0
	if "office worker" in j or "labourer" in j or "driver" in j: w["work"] = 1.4
	if a.job == "student" and b.job == "student": w["study"] = 4.0
	if "devotee" in j: w["temple"] = 2.0
	if "street vendor" in j: w["business"] = 3.0
	if a.visitor or a.job == "tourist": w["visit"] = 3.0 if b.job != "tourist" else 0.6
	if a.last.has("bus_wait") or b.last.has("bus_wait"): w["bus"] = 3.0
	var sum := 0.0; for k in w: sum += w[k]
	var t := a.r.randf() * sum; for k in w: t -= w[k]; if t <= 0: return k
	return "traffic"
## Afterwards both know each other better, and the news has a new carrier. What they heard about you changes how they see you.
static func shared(a: Brain, b: Brain) -> void:
	for q in [[a, b], [b, a]]:
		q[0].friends[q[1].id] = minf(1.0, q[0].know(q[1]) + 0.25); var n: Dictionary = q[0].news_for(q[1]); if not n.is_empty(): q[1].learn(n)
	a.needs.social = maxf(0, a.needs.social - 0.6); b.needs.social = maxf(0, b.needs.social - 0.6)

# --- you and one person ---------------------------------------------------------
const ASK := [["chat", "How is your day going?"], ["way", "Which way to..."], ["news", "What is happening around here?"], ["kind", "Say something nice"], ["rude", "Say something rude"]]
static func reply(b: Brain, k: String) -> String:
	var r := b.r
	match k:
		"news":
			b.opinion = minf(1, b.opinion + 0.02); if b.opinion < -0.3: return "Ask someone else."
			var n: Dictionary = {}; for q in b.news: if not q.you: n = q
			var y: Dictionary = {}; for q in b.news: if q.you: y = q
			if not y.is_empty(): return "People are talking about you. They say you %s." % y.what
			if not n.is_empty(): return n.text
			return fill(_fresh(["Nothing much. For {place}, that is good news.", "They are digging {street} again. Nobody knows why.", "Crowd is more near {spot} today.", "The bus is late, the tea is hot. Same as yesterday."], r), b, null, r)
		"kind":
			var up := 0.18 * (1.0 if b.opinion > -0.4 else 0.4); b.opinion = minf(1, b.opinion + up)
			return b.pick(["Ha! You want money or what?", "Hm. Words are easy."]) if b.opinion < -0.2 else b.pick(["That made my day, thank you!", "Ayyo, stop it. But say it once more.", "You speak well. Where are you from?", "Such good words so early! Bless you."] if b.kind > 0.4 else ["Okay, okay. Thanks.", "Fine. What do you need?"])
		"rude":
			b.opinion = maxf(-1, b.opinion - 0.35); b.learn({"what": "were rude for no reason", "text": "Somebody here has a very dirty tongue.", "you": true, "bad": true, "seen": true, "t": clock})
			return b.pick(["Say that once more. Say it!", "Mind your words!", "Who taught you to talk like this?"]) if b.temper > 0.5 else b.pick(["Why do you speak like that?", "I did nothing to you.", "I'm leaving."])
	return b.line()
## The known places around p, nearest first: [[name, position, metres], ...]
static func places_near(p: Vector3, count := 4) -> Array:
	var o := []; for q in World.P.head.get("pois", []): var d := Vector2(q[0] - p.x, q[1] - p.z).length(); if d > 60: o.append([q[2], Vector3(q[0], 0, q[1]), d * (0.45 if q[3] == "sight" else 1.0), d])
	o.sort_custom(func(x, y): return x[2] < y[2]); return o.slice(0, count)
## Spoken directions along the real streets, and the way itself for the map.
static func directions(from: Vector3, to: Vector3, name_: String) -> Array:
	var w := World.P.route(from, to); if w.size() < 2: return ["%s? I don't know a road to it from here." % name_, w]
	var L := 0.0; for i in range(1, w.size()): L += w[i].distance_to(w[i - 1])
	var steps: Array[String] = []; var run := 0.0; var i := 1
	while i < w.size() - 1 and steps.size() < 3:
		run += w[i].distance_to(w[i - 1]); var j := i; var ahead := 0.0
		while j < w.size() - 1 and ahead < 9: ahead += w[j + 1].distance_to(w[j]); j += 1
		var u := w[i] - w[i - 1]; var v := w[j] - w[i]; var a := Vector2(u.x, u.z).angle_to(Vector2(v.x, v.z))      # z points south, so a positive angle is a right turn
		if absf(a) > 0.75 and v.length() > 4:
			var st := World.P.street_name(w[mini(j + 1, w.size() - 1)]); steps.append("%s, turn %s%s" % [("go %d metres" if steps.is_empty() else "after %d metres") % maxi(10, roundi(run / 10) * 10), "right" if a > 0 else "left", " into " + st if st != World.P.head.area else ""]); run = 0; i = j; continue
		i += 1
	var s := "%s? " % name_ + ". ".join(steps.map(func(q): return q[0].to_upper() + q.substr(1))) if steps.size() > 0 else "%s? Straight along this road" % name_
	return [s + ". About %s. I'm marking it for you." % ("%d metres" % (roundi(L / 10) * 10) if L < 950 else "%.1f kilometres" % (L / 1000)), w]
