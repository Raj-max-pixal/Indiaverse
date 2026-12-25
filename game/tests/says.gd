extends "res://tests/new.gd"
## Reads thousands of lines that people say and looks for broken ones.
var bad := {}
var n := 0
func _look(t: String, from: String) -> void:
	n += 1; var why := ""
	for q in ["%s", "%d", "{", "}", "<null>", "null", "  ", "()", "[", "]", " ,", " .", "..  ", " a a ", " the the ", "I'm a a", "INF", " nan ", " to ,", "17 o", "@"]: if t.contains(q): why = q
	if t.strip_edges() == "": why = "empty"
	elif t.length() > 210: why = "long"
	elif not t.strip_edges().right(1) in [".", "!", "?", "\"", "”", "…", ")", "\u0964"]: why = "end"
	if why != "": var k := from + " " + why; if not bad.has(k): bad[k] = []
	if why != "" and bad[from + " " + why].size() < 4: bad[from + " " + why].append(t)
func v9_says() -> void:
	Settings.v.npcs = 0; Settings.v.traffic = 0; var words := []; for k in Reply.WORDS: words.append(Reply.WORDS[k][0])
	words.append_array(["what is the capital of france?", "blue elephants are dancing", "my name is ravi", "i like mangoes", "i am a doctor", "where is the hospital", "ok", "hmm", "why?", "epdi irukinga", "tell me about yourself", "i went to the market yesterday and bought fish", "do you like dosa?", "what are you doing", "can you help me", "you look nice"]); print("NOTE words ", words.size())
	for id in ["chennai", "kochi", "hampi"]:
		await _open(id); var R: Array = main.traffic.residents
		for i in mini(40, R.size()):
			var b: Brain = R[i]; for w in words: var a: Array = Reply.answer(b, w); _look(str(a[0]), "answer '%s'" % w); b.opinion = 0.1 if randf() < 0.7 else 0.6
			var o: Brain = R[(i + 7) % R.size()]; for l in Talk.chat(b, o): _look(str(l[1]) if l is Array else str(l), "chat")
			for k in ["news", "today", "work", "place", "gossip"]: _look(Talk.reply(b, k), "reply " + k)
	for k in bad: print("NOTE BAD ", k, " | ", " | ".join(bad[k]))
	ok(bad.is_empty(), "%d lines, all of them whole" % n, bad.keys())
	for i in 40: var b: Brain = main.traffic.residents[i % main.traffic.residents.size()]; b.opinion = 0.1; var w: String = words[-1 - i % 16]; print("NOTE ", b.look, " ", b.job, " Q ", w, " A ", Reply.answer(b, w)[0])
