class_name Local
## Everyday talk in the language of the state: "script|how it sounds|meaning". Written for this game.
const LANG := {"Tamil Nadu": "ta", "Puducherry": "ta", "Kerala": "ml", "Karnataka": "kn", "Telangana": "te", "Andhra Pradesh": "te"}
const TALK := {
	"ta": {
		"open": [["எப்படி இருக்கீங்க?|Eppadi irukkeenga?|How are you?", "நல்லா இருக்கேன்!|Nalla irukken!|I'm fine!"]],
		"bye": [["சரி, நான் கிளம்புறேன்.|Sari, naan kelamburen.|Okay, I'm leaving.", "பார்த்து போயிட்டு வாங்க.|Paathu poyittu vaanga.|Go safely, come again."]],
		"rain": [["மழை வர்ற மாதிரி இருக்கு.|Mazhai varra maadhiri irukku.|Looks like rain.", "துணி எல்லாம் மாடில காயுது!|Thuni ellaam maadila kaayudhu!|All my clothes are drying upstairs!"]],
		"any": [
			["டீ சாப்பிடலாமா?|Tea saapidalaama?|Shall we have tea?", "வாங்க போலாம்!|Vaanga polaam!|Come, let's go!"],
			["என்ன வெயில் இன்னைக்கு!|Enna veyil innaikku!|What heat today!", "ஆமா, குடை எடுத்துட்டு வரணும்.|Aama, kudai eduthuttu varanum.|Yes, we should carry an umbrella."],
			["பஸ் போயிடுச்சா?|Bus poyiduchaa?|Has the bus gone?", "இப்போ தான் போச்சு. அடுத்தது பத்து நிமிஷம்.|Ippo thaan pochu. Aduthathu pathu nimisham.|It just left. Next in ten minutes."],
			["வீட்ல எல்லாரும் நல்லா இருக்காங்களா?|Veetla ellaarum nalla irukkaangala?|Is everyone fine at home?", "எல்லாரும் சௌக்கியம். நீங்க?|Ellaarum sowkiyam. Neenga?|All well. You?", "ஏதோ ஓடிட்டு இருக்கு.|Edho odittu irukku.|Going on somehow."],
			["தக்காளி விலை கேட்டீங்களா?|Thakkaali vilai ketteengala?|Did you ask the price of tomatoes?", "கேட்டேன். கேட்டதும் திரும்பி வந்துட்டேன்!|Ketten. Kettadhum thirumbi vandhutten!|I asked, and came straight back!"],
			["நேத்து ஆளையே காணோம்?|Nethu aalaiye kaanom?|Nobody saw you yesterday?", "ஊருக்கு போயிருந்தேன்.|Oorukku poyirundhen.|I had gone to my home town."],
			["இந்த சிக்னல் எப்போ மாறும்?|Indha signal eppo maarum?|When will this signal change?", "மாறும்போது மாறும், விடுங்க!|Maarumbodhu maarum, vidunga!|When it changes, it changes!"]],
		"near": ["பார்த்து போங்க!|Paathu ponga!|Watch where you go!"], "angry_driver": ["ஹாரன் கேக்கலையா? நகருங்க!|Horn kekkalaiya? Nagarunga!|Can't you hear the horn? Move!", "வண்டிய எடுங்க சார்!|Vandiya edunga sir!|Move the vehicle, sir!"],
		"sell": ["வாங்க வாங்க! எல்லாம் ஃப்ரெஷ்!|Vaanga vaanga! Ellaam fresh!|Come, come! All fresh!"], "hail_auto": ["ஆட்டோ! கொஞ்சம் நில்லுங்க!|Auto! Konjam nillunga!|Auto! Stop a moment!"], "shout": ["ஏய்! என்ன பண்றீங்க?|Ei! Enna panreenga?|Hey! What are you doing?"], "hi": ["வணக்கம்!|Vanakkam!|Hello!"]},
	"ml": {
		"open": [["സുഖമാണോ?|Sukhamaano?|Are you well?", "സുഖം തന്നെ!|Sukham thanne!|Very well!"]],
		"bye": [["എന്നാ ഞാൻ ഇറങ്ങട്ടെ.|Enna njaan irangatte.|Then let me leave.", "ശരി, പിന്നെ കാണാം.|Shari, pinne kaanaam.|Okay, see you later."]],
		"rain": [["മഴ വരുന്നുണ്ട്, കുട എടുത്തോ?|Mazha varunnundu, kuda edutho?|Rain is coming. Did you take an umbrella?", "അയ്യോ, വീട്ടിൽ മറന്നു!|Ayyo, veettil marannu!|Oh no, I forgot it at home!"]],
		"any": [
			["ഒരു ചായ കുടിച്ചാലോ?|Oru chaaya kudichaalo?|Shall we have a tea?", "പിന്നെന്താ, വാ!|Pinnentha, vaa!|Why not, come!"],
			["എന്തൊരു ചൂടാ ഇന്ന്!|Enthoru choodaa innu!|How hot it is today!", "വൈകിട്ട് മഴ പെയ്യും, നോക്കിക്കോ.|Vaikittu mazha peyyum, nokkikko.|It will rain by evening, you'll see."],
			["ബസ് പോയോ?|Bus poyo?|Has the bus gone?", "ഇപ്പോ പോയതേ ഉള്ളൂ. അടുത്തത് പത്ത് മിനിറ്റ്.|Ippo poyathe ulloo. Aduthathu pathu minute.|It only just left. Next in ten minutes."],
			["വീട്ടിൽ എല്ലാർക്കും സുഖമല്ലേ?|Veettil ellaarkkum sukhamalle?|Everyone well at home?", "എല്ലാർക്കും സുഖം. അമ്മ അന്വേഷിച്ചു.|Ellaarkkum sukham. Amma anweshichu.|All well. Mother asked about you."],
			["മീനിന് എന്താ വില?|Meeninu enthaa vila?|What is the price of fish?", "ചോദിക്കാതിരിക്കുന്നതാ നല്ലത്!|Chodikkaathirikkunnathaa nallathu!|Better not to ask!"],
			["ഇന്നലെ കണ്ടില്ലല്ലോ?|Innale kandillallo?|Didn't see you yesterday?", "നാട്ടിൽ പോയതാ.|Naattil poyathaa.|I had gone to my home town."],
			["ഈ ബ്ലോക്ക് എപ്പോ തീരും?|Ee block eppo theerum?|When will this jam end?", "തീരുമ്പോൾ തീരും, വിട്!|Theerumbol theerum, vidu!|When it ends, it ends!"]],
		"near": ["നോക്കി നടക്ക്!|Nokki nadakku!|Look where you walk!"], "angry_driver": ["ഹോൺ കേൾക്കുന്നില്ലേ? മാറ്!|Horn kelkkunnille? Maaru!|Can't you hear the horn? Move!", "വണ്ടി ഒന്ന് മാറ്റൂ ചേട്ടാ!|Vandi onnu maattoo chetta!|Move the vehicle a little, brother!"],
		"sell": ["വരൂ വരൂ! എല്ലാം ഫ്രഷ് ആണ്!|Varoo varoo! Ellaam fresh aanu!|Come, come! It's all fresh!"], "hail_auto": ["ഓട്ടോ! ഒന്ന് നിർത്തൂ!|Auto! Onnu nirthoo!|Auto! Please stop!"], "shout": ["ഏയ്! എന്താ ഈ ചെയ്യുന്നേ?|Ey! Enthaa ee cheyyunne?|Hey! What are you doing?"], "hi": ["നമസ്കാരം!|Namaskaaram!|Hello!"]},
	"kn": {
		"open": [["ಹೇಗಿದ್ದೀರಾ?|Hegiddeera?|How are you?", "ಚೆನ್ನಾಗಿದ್ದೀನಿ!|Chennaagiddeeni!|I'm fine!"]],
		"bye": [["ಸರಿ, ನಾನು ಹೊರಡ್ತೀನಿ.|Sari, naanu horadteeni.|Okay, I'm leaving.", "ಹುಷಾರಾಗಿ ಹೋಗಿ ಬನ್ನಿ.|Hushaaraagi hogi banni.|Go safely, come again."]],
		"rain": [["ಮಳೆ ಬರೋ ಹಾಗಿದೆ.|Male baro haagide.|Looks like rain.", "ಅಯ್ಯೋ, ಛತ್ರಿ ಮನೇಲಿದೆ!|Ayyo, chhatri manelide!|Oh no, the umbrella is at home!"]],
		"any": [
			["ಕಾಫಿ ಕುಡಿಯೋಣ್ವಾ?|Coffee kudiyonvaa?|Shall we have coffee?", "ಬನ್ನಿ ಹೋಗೋಣ!|Banni hogona!|Come, let's go!"],
			["ಏನ್ ಬಿಸಿಲು ಇವತ್ತು!|En bisilu ivattu!|What sun today!", "ಹೌದು, ನೆರಳಲ್ಲಿ ನಿಲ್ಲೋಣ.|Howdu, neralalli nillona.|Yes, let's stand in the shade."],
			["ಬಸ್ ಹೋಯ್ತಾ?|Bus hoytaa?|Has the bus gone?", "ಈಗ ತಾನೇ ಹೋಯ್ತು. ಇನ್ನೊಂದು ಹತ್ತು ನಿಮಿಷ.|Eega taane hoytu. Innondu hattu nimisha.|It just left. Another in ten minutes."],
			["ಮನೇಲಿ ಎಲ್ಲಾ ಚೆನ್ನಾಗಿದ್ದಾರಾ?|Maneli ella chennaagiddaaraa?|Is everyone fine at home?", "ಎಲ್ಲಾ ಆರಾಮ. ನಿಮ್ಮನ್ನ ಕೇಳ್ತಿದ್ರು.|Ella aaraama. Nimmanna keltidru.|All fine. They were asking about you."],
			["ಟೊಮೇಟೊ ಕೆಜಿಗೆ ಎಷ್ಟು?|Tomato kg-ge eshtu?|How much are tomatoes a kilo?", "ಕೇಳ್ಬೇಡಿ, ಸುಮ್ನೆ ನೋಡಿ ಹೋಗಿ!|Kelbedi, sumne nodi hogi!|Don't ask, just look and go!"],
			["ನಿನ್ನೆ ಕಾಣ್ಲೇ ಇಲ್ಲ?|Ninne kaanle illa?|Didn't see you yesterday?", "ಊರಿಗೆ ಹೋಗಿದ್ದೆ.|Oorige hogidde.|I had gone to my home town."],
			["ಈ ಟ್ರಾಫಿಕ್ ಯಾವಾಗ ಕರಗುತ್ತೆ?|Ee traffic yaavaaga karagutte?|When will this traffic melt?", "ರಾತ್ರಿ ಹನ್ನೊಂದಕ್ಕೆ!|Raatri hannondakke!|At eleven at night!"]],
		"near": ["ನೋಡ್ಕೊಂಡು ಹೋಗಿ!|Nodkondu hogi!|Look where you're going!"], "angry_driver": ["ಹಾರ್ನ್ ಕೇಳಿಸ್ತಿಲ್ವಾ? ಸೈಡ್ ಬಿಡಿ!|Horn kelistilvaa? Side bidi!|Can't you hear the horn? Give way!", "ಗಾಡಿ ತೆಗೀರಿ ಸಾರ್!|Gaadi tegeeri saar!|Move the vehicle, sir!"],
		"sell": ["ಬನ್ನಿ ಬನ್ನಿ! ಎಲ್ಲಾ ಫ್ರೆಶ್!|Banni banni! Ella fresh!|Come, come! All fresh!"], "hail_auto": ["ಆಟೋ! ಸ್ವಲ್ಪ ನಿಲ್ಸಿ!|Auto! Swalpa nilsi!|Auto! Stop a moment!"], "shout": ["ಏಯ್! ಏನ್ ಮಾಡ್ತಿದ್ದೀರಾ?|Ei! En maadtiddeeraa?|Hey! What are you doing?"], "hi": ["ನಮಸ್ಕಾರ!|Namaskaara!|Hello!"]},
	"te": {
		"open": [["ఎలా ఉన్నారు?|Elaa unnaaru?|How are you?", "బాగున్నాను!|Baagunnaanu!|I'm fine!"]],
		"bye": [["సరే, నేను బయల్దేరతాను.|Sare, nenu bayalderataanu.|Okay, I'm leaving.", "జాగ్రత్తగా వెళ్ళి రండి.|Jaagrattagaa velli randi.|Go safely, come again."]],
		"rain": [["వర్షం వచ్చేలా ఉంది.|Varsham vachhelaa undi.|Looks like rain.", "అయ్యో, గొడుగు తేలేదు!|Ayyo, godugu teledu!|Oh no, I didn't bring an umbrella!"]],
		"any": [
			["టీ తాగుదామా?|Tea taagudaamaa?|Shall we have tea?", "పదండి వెళ్దాం!|Padandi veldaam!|Come, let's go!"],
			["ఏం ఎండ ఈరోజు!|Em enda eeroju!|What sun today!", "అవును, బయటికి రాలేకపోతున్నాం.|Avunu, bayatiki raalekapotunnaam.|Yes, we can hardly step out."],
			["బస్సు వెళ్ళిపోయిందా?|Bassu vellipoyindaa?|Has the bus gone?", "ఇప్పుడే వెళ్ళింది. ఇంకో పది నిమిషాలు.|Ippude vellindi. Inko padi nimishaalu.|It just left. Ten more minutes."],
			["ఇంట్లో అందరూ బాగున్నారా?|Intlo andaroo baagunnaaraa?|Is everyone fine at home?", "అందరూ బాగున్నారు. మీరు?|Andaroo baagunnaaru. Meeru?|All fine. You?", "ఏదో అలా నడుస్తోంది.|Edo alaa nadustondi.|Going on somehow."],
			["టమాటా ధర అడిగారా?|Tomato dhara adigaaraa?|Did you ask the price of tomatoes?", "అడిగాను. అడిగి వెనక్కి వచ్చేశాను!|Adigaanu. Adigi venakki vachhesaanu!|I asked, and came straight back!"],
			["నిన్న కనిపించలేదే?|Ninna kanipinchalede?|Didn't see you yesterday?", "ఊరికి వెళ్ళాను.|Ooriki vellaanu.|I had gone to my home town."],
			["ఈ ట్రాఫిక్ ఎప్పుడు కదులుతుంది?|Ee traffic eppudu kadulutundi?|When will this traffic move?", "కదిలినప్పుడు కదులుతుంది, వదిలేయండి!|Kadilinappudu kadulutundi, vadileyandi!|When it moves, it moves!"]],
		"near": ["చూసి నడవండి!|Choosi nadavandi!|Look where you walk!"], "angry_driver": ["హారన్ వినిపించట్లేదా? జరగండి!|Horn vinipinchatledaa? Jaragandi!|Can't you hear the horn? Move!", "బండి తీయండి సార్!|Bandi teeyandi saar!|Move the vehicle, sir!"],
		"sell": ["రండి రండి! అన్నీ ఫ్రెష్!|Randi randi! Annee fresh!|Come, come! All fresh!"], "hail_auto": ["ఆటో! కొంచెం ఆపండి!|Auto! Konchem aapandi!|Auto! Stop a moment!"], "shout": ["ఏయ్! ఏం చేస్తున్నారు?|Ey! Em chestunnaaru?|Hey! What are you doing?"], "hi": ["నమస్తే!|Namaste!|Hello!"]},
}
static func lang() -> String: return LANG.get(World.P.head.state, "") if World.P and Settings.v.local_talk else ""
## One short shout in the local language, or "" when there is none for it.
static func shout(k: String, r: RandomNumberGenerator) -> String:
	var L: Dictionary = TALK.get(lang(), {}); if not L.has(k): return ""
	return L[k][r.randi() % L[k].size()]
## A conversation between a and b in the shape Talk.chat gives; empty when they would rather speak English.
static func chat(a: Brain, b: Brain) -> Array:
	var L: Dictionary = TALK.get(lang(), {}); var o := []; if L.is_empty() or a.visitor or b.visitor or a.job == "tourist" or b.job == "tourist": return o
	var r := a.r; var wet: bool = Weather.rain > 0.2; var say := func(s: Array, from: int) -> void: for k in s.size(): o.append([(k + from) % 2, s[k], "laugh" if k == s.size() - 1 and s[k].contains("!") else "talk"])
	say.call([L.hi[0], L.hi[0]] if a.know(b) < 0.3 else L.open[0], 0); if a.know(b) < 0.3 and r.randf() < 0.5: say.call(L.open[0], 0)
	for i in 2 if a.social + b.social > 1.0 else 1: say.call(L.rain[0] if wet and i == 0 else Talk._fresh(L.any, r), i)
	say.call(L.bye[0], r.randi() % 2); return o
