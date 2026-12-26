class_name Ageing
## You begin at 22. A year of the game has 28 days; whoever wants can let the years pass faster, or not at all. From 40 on grey comes into the hair and the beard, and past 55 the breath is shorter. Colour from the barber covers the grey.
const START := 22
const PACE := [["Not at all", 0.0], ["28 days are a year", 1.0 / 28.0], ["4 days are a year", 0.25], ["Every day a year", 1.0]]
static func pace() -> int: return clampi(int(GameState.more.get("ageing", 1)), 0, PACE.size() - 1)
## The years so far are kept as a number, so changing the pace never jumps.
static func years() -> float: return minf(95.0, START + float(GameState.more.get("years", 0.0)))
static func grey() -> float: return smoothstep(40.0, 72.0, years())
static func breath() -> float: return lerpf(1.0, 0.62, smoothstep(55.0, 85.0, years()))      # how fast you catch it again
static func hair(c: Color) -> Color:
	if GameState.worn.get("hair", "hair_black") != "hair_black": return c      # dyed: stays as you paid for it
	return c.lerp(Color(4.8, 4.8, 4.85), grey())      # a factor on the black of the picture
static func new_day(P: Player) -> void:
	var a := int(years()); var g := grey(); GameState.more["years"] = float(GameState.more.get("years", 0.0)) + PACE[pace()][1]; var b := int(years())
	if absf(grey() - g) > 0.01: Goods.dress(P)
	if b > a and b % 10 == 0: GameState.toast.emit("You are %d" % b, {30: "The knees say good morning before you do.", 40: "One grey hair. The barber says it is the light.", 50: "Young people call you uncle or aunty now, and mean it kindly.", 60: "You have a story for every street corner.", 70: "They offer you the seat in the bus. You take it."}.get(b, "Another ten years, and still curious."))
