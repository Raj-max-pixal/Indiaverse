class_name Reply extends Node
## Answers whatever you type, as the person you are talking to. It works on this PC without the internet: it finds what you mean, looks at who
## this person is, what they know and remember of you, and builds the answer. If a local Ollama runs on this computer it may word the answer instead.
static var current: Reply
const WORDS := {
	"bye": ["bye", "goodbye", "see you", "poitu varen", "later da", "good night", "gotta go"], "thanks": ["thank", "thanks", "nandri", "dhanyavad", "shukriya", "tq"], "sorry": ["sorry", "forgive", "apolog", "mannichidu", "my mistake", "maaf"],
	"name": ["your name", "who are you", "about yourself", "about you", "un per", "unga per", "un peru", "unga peyar", "what are you called", "tumhara naam", "introduce yourself"], "age": ["how old", "your age", "what age"], "job": ["your job", "what do you do", "where do you work", "your work", "enna velai", "occupation", "profession"],
	"family": ["family", "wife", "husband", "children", "kids", "married", "brother", "sister", "mother", "father", "amma", "appa", "parents"], "home": ["where do you live", "your home", "your house", "enga irukka", "from where", "where are you from", "native place"],
	"today": ["what are you doing", "what r u doing", "enna pandra", "enna panringa", "your plan", "where are you going", "enna panra", "busy", "your day", "free today", "doing now"], "how": ["how are you", "how is life", "eppadi", "epdi iru", "yepdi iru", "eppidi iru", "epdi da", "sugama", "are you ok", "are you fine", "how do you do", "how r u", "whats up", "what's up", "sup", "all good", "nalama", "kaise ho", "hows it going"],
	"like": ["i like you", "you are beautiful", "you look", "pretty", "cute", "handsome", "gorgeous", "azhaga", "lovely", "date", "love you", "marry", "girlfriend", "boyfriend", "single", "your smile"],
	"insult": ["stupid", "idiot", "fool", "shut up", "hate you", "ugly", "loosu", "waste fellow", "mental", "useless", "dirty", "donkey", "moron", "dumb"], "threat": ["kill", "beat you", "hit you", "shoot", "rob", "give me your money", "hands up", "hurt you", "gun"],
	"friend": ["be friends", "be my friend", "friendship", "nanba", "friends?"], "number": ["phone number", "your number", "contact number", "whatsapp", "mobile number", "call you"], "money": ["lend", "give me money", "some money", "rupees please", "borrow", "loan"],
	"where": ["where is", "how to go", "how do i get", "which way", "way to", "directions", "nearest", "enga irukku"], "news": ["news", "happened", "happening", "what is going on", "gossip", "rumour"], "you_know": ["remember me", "do you know me", "who am i", "know my name"],
	"food": ["hungry", "food", "eat", "sapadu", "saptiya", "lunch", "dinner", "breakfast", "biryani", "dosa", "hotel nearby", "restaurant", "tea", "coffee"], "weather": ["weather", "rain", "hot today", "climate", "mazhai", "sunny"], "time": ["what time", "time now", "the time", "time please"],
	"cricket": ["cricket", "match", "ipl", "bat", "wicket", "dhoni", "kohli"], "film": ["film", "movie", "cinema", "actor", "actress", "song", "music"], "joke": ["joke", "funny", "make me laugh", "something funny"], "police": ["police", "thief", "stole", "crime", "emergency", "attacked"], "help": ["help me", "help", "udhavi", "need something"], "yes": ["yes", "yeah", "yep", "ok", "okay", "aama", "seri", "sari", "fine", "correct", "super", "nice", "great", "good"], "no": ["no", "nope", "illa", "never", "not at all"], "sad": ["sad", "tired", "crying", "lonely", "bored", "stress", "tension", "worried"], "place": ["this place", "this town", "this city", "famous here", "visit", "tourist", "see here", "about here"],
	"work_for": ["job for me", "need a job", "any vacancy", "hiring", "find work"], "secret": ["secret", "tell me something", "something interesting", "story"], "dream": ["dream", "wish", "future", "ambition", "goal"], "study": ["exam", "study", "college", "school", "marks"], "price": ["price", "how much", "cost", "evlo", "kitna"], "god": ["god", "temple", "church", "mosque", "pray"], "robot": ["are you real", "robot", " ai ", "npc", "computer", "chatgpt", "claude"], "hi": ["hello", "hi", "hey", "vanakkam", "namaste", "namaskar", "good morning", "good evening", "adaab", "dei", "machan"]}
const JOKES := ["A man asked the bus conductor, does this bus stop at the beach? He said, if it does not stop, there will be a big splash.", "My phone fell in the well. Now it has deep connections.", "Teacher asked, why are you late? I said, the board says School Ahead, Go Slow.", "I told my doctor I broke my arm in two places. He said stop going to those places.", "My neighbour bought a treadmill. Now his shirts have a very good place to dry."]
const SECRETS := ["The best tea here is not from the famous shop. Go to the one with the broken bench.", "I once told my boss I was sick, and we met in the same cinema. In the same row.", "Under the big tree near {spot} the watchman sleeps from two to four. Don't tell.", "My first salary I lost in the bus. I still look under the seats.", "I sing. Only in the bathroom. The neighbours have requested songs."]
const DREAMS := ["One small house with a veranda, one chair on it, and nobody asking when I will finish.", "To see snow once. Only once. Then I will come back and complain about it.", "My own shop, with my mother's name on the board.", "To send my children to any college they want.", "To sleep till nine o'clock on a Monday."]
const LIKES := ["Rain on a tin roof", "Hot jalebi", "Old songs on the radio", "A window seat in the bus", "Mango pickle", "Sunday cricket", "The smell of jasmine", "Filter coffee at five in the morning"]
var _http := HTTPRequest.new()
var _llm := ""                       # name of a local model, when there is one
var _asked := false
func _ready() -> void: current = self; add_child(_http); _http.timeout = 9.0
static func norm(t: String) -> String:
	var o := " "; for c in t.to_lower(): o += c if c >= "a" and c <= "z" or c >= "0" and c <= "9" or c == "?" else ("" if c == "'" else " ")
	while o.contains("  "): o = o.replace("  ", " ")
	return o + " "
static func intent(t: String) -> String:
	var n := norm(t); var best := ""; var bl := 0; for k in WORDS: for w: String in WORDS[k]:
		var q := norm(w).strip_edges(); var L := q.length() + (4 if q.contains(" ") else 0); if k == "hi": L = 1
		if L > bl and (n.contains(" " + q + " ") or q.length() > 4 and n.contains(" " + q)): best = k; bl = L
	return best
## What a person remembers of you: your name, what you said you like, how often you met, promises.
static func memory(b: Brain) -> Dictionary:
	var M: Dictionary = GameState.more.get("minds", {}); GameState.more["minds"] = M; var k := str(b.id); if not M.has(k): M[k] = {"met": 0, "facts": [], "day": GameState.day, "last": ""}
	return M[k]
static func remember(b: Brain, fact: String) -> void: var m := memory(b); if not fact in m.facts: m.facts.append(fact); if m.facts.size() > 8: m.facts.pop_front()
static func my_name() -> String: return GameState.more.get("name", "")
static func age(b: Brain) -> int: var h := absi(hash(b.id)); return {"student": 18 + h % 6, "retired": 60 + h % 18}.get(b.job, 58 + h % 12 if b.look == "woman_elder" else 24 + h % 30)
static func married(b: Brain) -> bool: return b.family.values().any(func(q): return str(q).to_lower() in ["wife", "husband", "son", "daughter"]) or age(b) > 34 or b.id % 5 < 2
static func woman(b: Brain) -> bool: return b.look.begins_with("woman")
static func pick(b: Brain, a: Array) -> String: return a[b.r.randi() % a.size()]
## [answer, change of opinion, what the person does]
static func answer(b: Brain, t: String) -> Array:
	var m := memory(b); var n := norm(t); var k := intent(t); var P := World.P; var hi: String = Brain.HELLO.get(P.head.state, "Namaste"); var warm := b.opinion > 0.45; var cold := b.opinion < -0.25; var repeat: bool = m.last == n and not k in ["", "hi", "yes", "no", "where"]; m.last = n      # only the very same sentence is a repeat
	# things you tell about yourself
	for q in [[" my name is ", "name"], [" i am called ", "name"], [" call me ", "name"], [" en peru ", "name"], [" i like ", "likes"], [" i love ", "likes"], [" i work as ", "works as"], [" i am from ", "is from"], [" i live in ", "lives in"], [" i want to ", "wants to"], [" i am a ", "is a"], [" i have ", "has"]]:
		var i := n.find(q[0]); if i < 0 or n.contains("?") or k in ["like", "threat", "insult"]: continue
		var v := n.substr(i + q[0].length()).strip_edges(); v = " ".join(v.split(" ").slice(0, 1 if q[1] == "name" else 5)); if v == "" or v.begins_with("you"): continue
		if q[1] == "name": GameState.more["name"] = v.capitalize(); remember(b, "name " + v.capitalize()); return [pick(b, ["%s. Good name. I will remember it.", "%s! My cousin has the same name.", "Nice to meet you, %s."]) % v.capitalize(), 0.08, "greet"]
		remember(b, "%s %s" % [q[1], v]); v = v if q[1] != "likes" else v.left(1).to_upper() + v.substr(1); return [{"likes": pick(b, ["%s? Me too! We should do that together some day.", "%s... I never understood that. But you say it with such a face, I believe you."]), "works as": "So you work as %s. Is the money coming on time at least?", "is from": "From %s! That is far. How is the food there?", "lives in": "%s? My aunt's house is near there.", "wants to": "You want to %s. Then why are you standing here? Go, do it!", "is a": "A %s! I would never have guessed.", "has": "You have %s. Good, good. I have only debts."}[q[1]] % v, 0.06, "talk"]
	if cold and not k in ["sorry", "bye", "threat", "insult"]: return [pick(b, ["I have nothing to say to you.", "After what you did? No.", "Ask somebody who has forgotten. I have not."]), 0.0, "fold"]
	if repeat and b.r.randf() < 0.6: return [pick(b, ["You asked me this just now.", "Again? The answer did not change."]), -0.01, "talk"]
	var taste := _taste(b, n); if taste != "" and not k in ["like", "threat", "insult"]: return [taste, 0.03, "talk"]
	match k:
		"help": return [pick(b, ["Tell me, what do you need? If you ask me for a place, I show you the way.", "Yes, tell. The way, some work, food, a doctor?", "What happened? Slowly, tell me."]) if b.kind > 0.3 else "I am a bit busy. Ask at the shop.", 0.02, "talk"]
		"yes": return [pick(b, ["Good, good.", "Okay then.", "Right. Anything else?", "Super."]), 0.0, "talk"]
		"no": return [pick(b, ["No? Fine, no problem.", "All right, leave it.", "Okay, okay."]), 0.0, "talk"]
		"sad": return [pick(b, ["Come, drink a tea first. After that it looks smaller.", "Such days come to everybody. They also go.", "Call somebody at home today. It helps, truly."]), 0.05, "talk"]
		"hi": var who: String = "" if not m.facts.any(func(f): return f.begins_with("name ")) else my_name(); m.met += 1; return [("%s, %s! Back again?" % [hi, who]) if who != "" else pick(b, ["%s! Do I know you?" % hi, "%s. Yes, tell me." % hi, "%s! Hot day, no?" % hi if GameState.hour > 9 and GameState.hour < 17 else "%s! Nice evening." % hi]), 0.02, "greet"]
		"how": return [pick(b, ["Going on. The knee hurts, the heart is fine.", "Better than yesterday, not as good as Sunday.", "All good. You came and asked, that itself is nice."]) if b.needs.tired < 0.6 else "Tired, honestly. I have been on my feet since morning.", 0.03, "talk"]
		"name": return ["I'm %s, %s %s. And you?" % [b.full if b.full != "" else b.name, "an" if b.job.left(1) in "aeiou" else "a", "police officer" if b.job == "police" else b.job] if my_name() == "" else "%s. Don't forget it again, %s!" % [(b.full if b.full != "" else b.name).trim_suffix("."), my_name()], 0.02, "talk"]
		"age": return ["%d. Do I look it?" % age(b) if b.r.randf() < 0.7 else "Old enough to know better, young enough to do it anyway.", 0.0, "laugh"]
		"job": return ["I'm %s %s%s. %s" % ["an" if b.job.left(1) in "aeiou" else "a", "police officer" if b.job == "police" else b.job, " at " + Life.title(b.work) if b.work.size() > 0 else "", pick(b, ["It feeds the house.", "Some days I even like it.", "Do not ask about the salary."])], 0.02, "talk"]
		"family":
			if b.family.is_empty(): return [pick(b, ["Only me and my mother at home.", "They are in the village. I call on Sundays.", "Married? %s" % ("Yes, eleven years. Still she wins every argument." if married(b) and not woman(b) else ("Yes, he is a good man. He cannot cook." if married(b) else "Not yet. Please don't join the aunties."))]), 0.02, "talk"]
			var L := []; for id in b.family: L.append("my " + str(b.family[id])); return ["At home there is %s. %s" % [", ".join(L.slice(0, 4)), pick(b, ["The noise is unbelievable.", "I would not change one of them.", "Come and eat with us some day."])], 0.04, "talk"]
		"home": return ["I came here only to visit. I'm staying near %s." % Brain.landmark() if b.visitor else ("Near %s. The house with the %s gate." % [World.place_name(b.home) if b.home != Vector3.INF and b.home != Vector3.ZERO else P.head.area, pick(b, ["blue", "green", "broken", "white"])]), 0.02, "talk"]
		"today": return [b.today() if b.plan.size() > 0 else "Nothing special. Walking, buying a few things, going home.", 0.02, "talk"]
		"like": return flirt(b)
		"insult": return [pick(b, ["Mind your tongue.", "Is that how they taught you to talk at home?", "Say that once more. Slowly."]), -0.3, "argue"]
		"threat": return [pick(b, ["Help! Somebody call the police!", "Take it easy! I have a family!", "You and which army?"]) if b.brave < 0.75 else "Try it.", -0.6, "threat"]
		"friend": return befriend(b)
		"number": return number(b)
		"money": return ["Here, twenty rupees. Eat something." if warm and b.kind > 0.4 and GameState.more.get("gift_day", -1) != GameState.day else pick(b, ["Money? I came out to borrow some myself.", "Ask me something easier.", "First return what you took from the last person."]), -0.02 if not warm else 0.0, "gift" if warm and b.kind > 0.4 and GameState.more.get("gift_day", -1) != GameState.day else "talk"]
		"where":
			var places := Talk.places_near(b.npc.global_position if is_instance_valid(b.npc) else Life.current.player.global_position); var best: Array = []; var bs := 0
			for f in Life.current.facilities(): var s := 0; for w in norm(Life.title(f) + " " + Life.TITLE.get(f.t, "")).split(" ", false): if w.length() > 2 and n.contains(" " + w): s += 1
			for q in places:
				var s := 0; for w in norm(q[0]).split(" ", false): if w.length() > 2 and n.contains(" " + w): s += 2
				if s > bs: bs = s; best = q
			for ty in Life.TITLE: for w in norm(Life.TITLE[ty]).split(" ", false): if w.length() > 2 and n.contains(" " + w) and not w in ["shop", "station", "the"]: var f: Dictionary = Life.current.nearest(ty, Life.current.player.global_position); if not f.is_empty() and bs < 3: bs = 3; best = [Life.title(f), Life.front(f)]
			if best.is_empty(): return ["That I do not know. Ask at the tea shop, they know everything.", 0.0, "lookup"]
			var r := Talk.directions(Life.current.player.global_position, best[1], best[0]); Life.current.main.way = r[1]; return [r[0], 0.03, "point"]
		"news": return [Talk.reply(b, "news"), 0.0, "talk"]
		"you_know": var f: Array = m.facts; return [("Of course. %s" % describe(f)) if f.size() > 0 else pick(b, ["Your face I have seen. Your name you never told me.", "Should I?"]), 0.05 if f.size() > 0 else 0.0, "talk"]
		"food": var s: Dictionary = Life.current.nearest("food", Life.current.player.global_position); return [pick(b, ["Go to %s. Tell them less oil, they will do more oil, but it is good.", "%s. Sit near the kitchen, it comes faster.", "Did you eat? No? Then why are we talking! %s, go."]) % (Life.title(s) if not s.is_empty() else "the corner shop"), 0.03, "point"]
		"weather": return ["It is pouring! Stand under something." if Weather.rain > 0.3 else pick(b, ["Hot. Tomorrow also hot. I can read the news on TV now.", "The clouds are thinking about it.", "My washing is outside, so it will surely rain."]), 0.01, "lookup"]
		"time": return ["%d:%02d. %s" % [int(GameState.hour), int(fmod(GameState.hour, 1.0) * 60), "Late already!" if GameState.hour > 22 or GameState.hour < 5 else "Plenty of day left."], 0.01, "watch"]
		"cricket": return [pick(b, ["Don't talk about last night. My heart is still in the last over.", "Our street team needs one more. Can you bowl?", "In my time we played with a coconut branch. And we won."]), 0.05, "laugh"]
		"film": return [pick(b, ["The new one at %s? Go for the songs, close your eyes for the story." % Life.title(Life.current.nearest("cinema", Life.current.player.global_position)) if Life.current.facilities("cinema").size() > 0 else "No good film now.", "I cry in every film. Even the comedies.", "The old songs had words in them. Now only noise."]), 0.04, "talk"]
		"joke": return [pick(b, JOKES), 0.06, "laugh"]
		"police": return ["Call 100 from your phone. Stay where people can see you. Shall I wait with you?" if b.kind > 0.4 else "Police matter? Then I saw nothing.", 0.02, "talk"]
		"place": return ["You must see %s. Go early, or go late, never at noon. %s" % [Brain.landmark(), pick(b, ["And eat something on the way.", "I was born here and I still look up.", "The people are the best part. Mostly."])], 0.03, "point"]
		"work_for": return ["Ask at %s, inside, at the counter. And tie your hair." % Life.title(Life.current.nearest(["office", "food", "grocery"][b.id % 3], Life.current.player.global_position)), 0.02, "point"]
		"secret": return [pick(b, SECRETS).format({"spot": Brain.landmark()}) if b.opinion > 0.1 else "Secret? We met two minutes ago!", 0.04, "talk"]
		"dream": return [pick(b, DREAMS), 0.05, "talk"]
		"study": return ["Exams again. The book is new, I have not even opened it." if b.job == "student" else "I studied up to the bench at the back.", 0.02, "laugh"]
		"price": return ["Half of whatever he says first. Then walk away. He will call you.", 0.02, "talk"]
		"god": return [pick(b, ["I go when I'm worried. So, often.", "Whoever is listening, I say thank you first and ask after.", "It is quiet inside. That itself is a blessing."]), 0.02, "pray"]
		"robot": return [pick(b, ["Real? I have a real electricity bill, come and pay it.", ("My husband also asks me this when I am on the phone." if woman(b) else "My wife also asks me this when I am watching cricket.") if married(b) else "My mother also asks me this when I am on the phone.", "What kind of question is that? Did you sleep?"]), 0.0, "laugh"]
		"thanks": return [pick(b, ["No need for thanks.", "It is nothing.", "Say it with a tea next time."]), 0.05, "greet"]
		"sorry": return [pick(b, ["All right. Leave it.", "Sorry is a small word. But I heard it."]) if b.opinion > -0.7 else "Sorry does not fix it. But thank you for saying it.", 0.18, "talk"]
		"bye": return [pick(b, ["Okay, go carefully.", "See you. Eat on time.", "Bye bye. Don't run in the road."]), 0.02, "bye"]
	# nothing recognised: say so like a person does, never repeat a word that was not understood
	if m.facts.size() > 0 and b.r.randf() < 0.12: return ["By the way, I remember: %s" % describe(m.facts), 0.02, "talk"]
	if n.contains("?") or n.begins_with(" what ") or n.begins_with(" why ") or n.begins_with(" who ") or n.begins_with(" when ") or n.begins_with(" how ") or n.begins_with(" can ") or n.begins_with(" is ") or n.begins_with(" do "):
		return [_fresh(b, ["That I really don't know. Ask me about this town, that I know.", "Good question. My son would look it up in the phone.", "No idea! I can tell you the way, the food and the gossip.", "Hmm. I would only be guessing.", "You ask big things. I know the bus times.", "That one you should ask a teacher."]), 0.01, "talk"]
	return [_fresh(b, ["Oh! And then?", "Is it? Tell me more.", "I see. And what did you do?", "That is how life is.", "Really? You are making me curious.", "Yes yes, I am listening."]), 0.02, "talk"]
## Not the same line twice in a row from one person.
static func _fresh(b: Brain, a: Array) -> String:
	var m := memory(b); var s := pick(b, a); if s == m.get("said", ""): s = a[(a.find(s) + 1) % a.size()]
	m["said"] = s; return s
## "Do you like dosa?" gets a yes or a no, and it stays the same tomorrow.
static func _taste(b: Brain, n: String) -> String:
	for q in [" do you like ", " do u like ", " you like ", " do you eat ", " do you drink ", " do you watch ", " do you play "]:
		var i := n.find(q); if i < 0: continue
		var v := " ".join(n.substr(i + q.length()).replace("?", "").strip_edges().split(" ").slice(0, 3)); if v == "" or v in ["me", "it", "this", "that"]: return ""
		var yes := absi(hash([b.id, v])) % 10 < 7; if q.contains("like"): return ("Yes! I like %s very much." % v if yes else "Honestly? Not so much. But my family likes %s." % v)
		return "Yes, sometimes." if yes else "No, not me."
	return ""
static func describe(f: Array) -> String:
	var o := []; for q: String in f.slice(-3): o.append("your name is " + q.trim_prefix("name ") if q.begins_with("name ") else "you " + {"likes": "like", "works": "work", "is": "are", "lives": "live", "wants": "want", "has": "have"}.get(q.get_slice(" ", 0), "said") + " " + q.substr(q.find(" ") + 1))
	return ("%s." % ", ".join(o)).left(1).to_upper() + ("%s." % ", ".join(o)).substr(1)
## A light compliment to a grown-up. Many smile, some are married, some say no, and a no is a no.
static func can_flirt(b: Brain) -> bool: return b.job != "student" and age(b) >= 21 and age(b) < 60
static func flirt(b: Brain) -> Array:
	var m := memory(b); if not can_flirt(b): return ["Ha! Go and do your homework.", -0.03, "laugh"]
	if m.get("no", false): return ["I told you already. Please leave it.", -0.25, "fold"]
	if married(b): return [pick(b, ["That is sweet. My %s will laugh when I tell this." % ("husband" if woman(b) else "wife"), "I am married! But say it once more, slowly."]), 0.03, "laugh"]
	var luck := b.opinion * 0.7 + b.social * 0.35 + b.r.randf() * 0.35 + 0.1 * minf(3, int(m.get("nice", 0))); m["nice"] = int(m.get("nice", 0)) + 1
	if luck > 0.95: m["fond"] = int(m.get("fond", 0)) + 1; remember(b, "likes talking to me"); return [pick(b, ["You always know what to say. Shall we have a coffee some evening?", "Stop it. No, don't stop. Continue.", "My mother asked who I keep smiling about."]), 0.14, "laugh"]
	if luck > 0.42: return [pick(b, ["Is that line from a film?", "Smooth. How many people heard that today?", "Okay, that one made me smile. Only a little."]), 0.07, "laugh"]
	m["no"] = b.r.randf() < 0.45; return ["Thank you, but no. Let us just talk normally." if m.no else "Very funny. Next topic.", -0.06, "fold"]
static func befriend(b: Brain) -> Array:
	var m := memory(b); if m.get("friend", false): return ["We are friends already, no? Or did you forget?", 0.02, "laugh"]
	if b.opinion + b.social * 0.35 + 0.05 * m.facts.size() > 0.42: m["friend"] = true; GameState.count("friend"); return [pick(b, ["Friends? Why not. Friends!", "Done. But friends pay for the tea, know that.", "Okay nanba. You looked like a good one."]), 0.2, "greet"]
	return [pick(b, ["We only just met. Talk a little more first.", "Friends take time. Come tomorrow also.", "First tell me something about yourself."]), 0.03, "talk"]
static func number(b: Brain) -> Array:
	var m := memory(b); if m.get("phone", false): return ["You have it already. Look in your contacts.", 0.0, "scroll"]
	if m.get("friend", false) and (b.id % 7 != 0 or b.opinion > 0.7) or b.opinion > 0.65: m["phone"] = true; add_contact(b); return ["Write: nine, eight, four... done? Give me one missed call.", 0.05, "scroll"]
	if m.get("friend", false): return ["I don't give my number, sorry. Nothing personal. You will find me here.", 0.0, "fold"]
	return ["My number? We are not even friends yet!", -0.02, "laugh"]
static func contacts() -> Array:
	if not GameState.more.has("contacts"): GameState.more["contacts"] = []
	return GameState.more.contacts
static func add_contact(b: Brain) -> void: contacts().append({"id": b.id, "name": b.full if b.full != "" else b.name, "job": b.job, "place": World.P.id, "woman": woman(b), "state": World.P.head.state, "num": "98%03d %05d" % [absi(hash(b.id)) % 1000, absi(hash(b.id + 9)) % 100000]}); GameState.toast.emit("New contact", "%s is saved in your phone." % b.name)
## The answer for the game. f(text, opinion, act) is called now, or a little later when a local model words it.
func ask(b: Brain, t: String, f: Callable) -> void:
	var a := answer(b, t); var k := intent(t); if k in ["threat", "insult", "friend", "number", "where", "bye", "like"] or Web.on() or not Settings.v.get("local_ai", true): f.call(a); return
	if not _asked: _asked = true; _find()
	if _llm == "" or _http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: f.call(a); return
	var m := memory(b); var say := "You are %s, %d, %s in %s, India. Mood towards the visitor: %s. You remember: %s. Answer the visitor in one or two short, natural, kind-of-funny spoken sentences, as this person only. Never mention being an AI or a game. Keep it clean.\nVisitor: %s\n%s:" % [b.full, age(b), b.job, World.P.head.name, "warm" if b.opinion > 0.4 else ("cold" if b.opinion < -0.2 else "neutral"), ", ".join(m.facts), t.left(200), b.name]
	var done := func(res: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		var j = JSON.parse_string(body.get_string_from_utf8()) if res == OK and code == 200 else null; if j is Dictionary and str(j.get("response", "")).strip_edges() != "": a[0] = str(j.response).strip_edges().replace("\n", " ").left(220)
		f.call(a)
	_http.request_completed.connect(done, CONNECT_ONE_SHOT); if _http.request("http://127.0.0.1:11434/api/generate", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify({"model": _llm, "prompt": say, "stream": false, "options": {"num_predict": 60, "temperature": 0.9}})) != OK: _http.request_completed.disconnect(done); f.call(a)
func _find() -> void:      # only this computer is asked, never the internet
	var h := HTTPRequest.new(); h.timeout = 1.5; add_child(h); h.request_completed.connect(func(res, code, _x, body):
		if res == OK and code == 200:
			var j = JSON.parse_string(body.get_string_from_utf8()); if j is Dictionary and j.get("models", []) is Array and j.models.size() > 0: _llm = str(j.models[0].get("name", ""))
		h.queue_free()); if h.request("http://127.0.0.1:11434/api/tags") != OK: h.queue_free()
