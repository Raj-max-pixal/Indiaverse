class_name Chatter extends Node3D
## Voices around a moving vehicle: whoever sits with you talks about the road, the rain and your driving, and people beside the road shout after a crash,
## a horn that does not stop, or a car on the footpath.
const HARD := ["Aiyo! The brakes are for stopping, not for flying!", "My head! Do you see my head?", "Next time warn me, I will hold on.", "You drive like my grandmother runs. Suddenly."]
const FAST := ["Slowly! The road will still be there tomorrow.", "Eighty! In this street! Are you mad?", "I am too young to go to heaven.", "Is somebody chasing us?"]
const BANG := ["We hit something! Stop and look!", "That will cost a tyre and a prayer.", "I said left. I said it!", "Is everybody alive?"]
const RAIN := ["Look at this rain. Close the window!", "Good weather for hot bajji.", "Mind the water, there may be a hole under it."]
const NIGHT := ["Nice and cool at night.", "All the lights. The town looks new.", "I should be asleep by now."]
const CALM := ["Good road here, not like behind the market.", "My cousin lives in that house. We do not talk.", "Shall we stop for tea?", "They are building again. Always building.", "That shop there makes the best parotta.", "You drive well. Do not become proud."]
const STREET := ["Hey! Are your eyes in your pocket?", "Look at the road, not at the sky!", "Who gave you a licence?", "Call the police! Did you see that?", "Oh, oh, oh! My vegetables!", "Stop! You cannot just drive away!"]
const HORN := ["Yes, yes, we heard you the first time!", "Is it a horn or a trumpet?", "My ears! Take your hand off it!"]
const PATH := ["This is for feet, not for wheels!", "Get off the footpath!"]
var main: Node
var said := 0
var _v0 := 0.0
var _quiet := 6.0
var _calm := 22.0
var _bub: Bubble
var _on: Node3D
var _horn := 0.0
var _seen := {}
func _rider(v: Vehicle) -> CharacterRig:
	for c in v.get_children(): if c is CharacterRig and c != main.player.rig and c.has_meta("seat") and not c.is_queued_for_deletion(): return c
	return null
func _physics_process(dt: float) -> void:
	if main.state != main.PLAY or World.P == null: return
	_quiet -= dt; _calm -= dt; var v: Vehicle = main.player.vehicle; if v == null or v is Boat or v is Aeroplane or v is Horse: _v0 = 0.0; return
	var sp := absf(v.speed); var drop := _v0 - sp; _v0 = sp; var hit: bool = drop > 3.4
	if hit and _quiet < 4.0: _street(v, STREET, 16.0)
	_horn = maxf(0.0, _horn - dt * 0.35) + (1.0 if GameInput.just("horn") else 0.0); if _horn > 2.6: _horn = 0.0; _street(v, HORN, 14.0)
	if missions_talk(): return
	var g := _rider(v); if g == null: return
	if hit: _say(g, BANG, 2.5); g.flinch(); return
	if drop > 14.0 * dt and _v0 > 1.0 and _quiet < 0: _say(g, HARD, 6.0); g.flinch(); return
	if sp > 21.0 and _quiet < 0: _say(g, FAST, 14.0); return
	if _calm < 0 and sp > 3.0: _calm = randf_range(26, 48); _say(g, RAIN if Weather.rain > 0.3 else (NIGHT if World.night > 0.7 and randf() < 0.5 else CALM), 5.0)
func missions_talk() -> bool: return is_instance_valid(main.missions._rider) or main.missions.talking()
func _pick(L: Array) -> String:      # nobody says the same thing twice in a row
	var k := hash(L[0]); var i := randi() % L.size(); if i == _seen.get(k, -1): i = (i + 1) % L.size()
	_seen[k] = i; return L[i]
func _say(g: CharacterRig, L: Array, quiet: float) -> void:
	if _on != g or not is_instance_valid(_bub): _bub = Bubble.on(g, 1.5); _on = g
	var t := _pick(L); _bub.put(t, 3.2); said += 1; _quiet = quiet; Voice.say(t, absi(g.get_instance_id()) % 97, String((g.tints.get("who", {}) as Dictionary).get("k", "")).begins_with("woman"), 0.9, true)
## The nearest two people who stand by and are not hurt call out.
func _street(v: Vehicle, L: Array, r: float) -> void:
	var o: Array = main.traffic.people.filter(func(n): return is_instance_valid(n) and n.state != "down" and n.global_position.distance_to(v.global_position) < r); o.sort_custom(func(a, b): return a.global_position.distance_to(v.global_position) < b.global_position.distance_to(v.global_position))
	for n in o.slice(0, 2): n.bark(_pick(L), 3.2); said += 1
	_quiet = maxf(_quiet, 1.0)
