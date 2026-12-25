class_name Tongue
## Short lines of a mother in the language of the state, as "letters|sound|English". Without a language of ours it is plain English.
const L := {
	"eat": {"ta": "சாப்பிட்டியா?|Saappittiyaa?", "ml": "കഴിച്ചോ?|Kazhicho?", "kn": "ಊಟ ಆಯ್ತಾ?|Oota aaytaa?", "te": "తిన్నావా?|Tinnaavaa?", "en": "Did you eat?"},
	"where": {"ta": "இப்ப எங்க இருக்க?|Ippa enga irukka?", "ml": "ഇപ്പോ എവിടെയാ?|Ippo evideyaa?", "kn": "ಈಗ ಎಲ್ಲಿದ್ದೀಯಾ?|Eega elliddeeyaa?", "te": "ఇప్పుడు ఎక్కడ ఉన్నావు?|Ippudu ekkada unnaavu?", "en": "Where are you now?"},
	"home": {"ta": "சீக்கிரம் வீட்டுக்கு வா.|Seekkiram veettukku vaa.", "ml": "വേഗം വീട്ടിലേക്ക് വാ.|Vegam veettilekku vaa.", "kn": "ಬೇಗ ಮನೆಗೆ ಬಾ.|Bega manege baa.", "te": "త్వరగా ఇంటికి రా.|Tvaragaa intiki raa.", "en": "Come home soon."},
	"temple": {"ta": "நான் கோயில்ல இருக்கேன், நீயும் வா.|Naan koyilla irukken, neeyum vaa.", "ml": "ഞാൻ അമ്പലത്തിലുണ്ട്, നീയും വാ.|Njaan ambalathilundu, neeyum vaa.", "kn": "ನಾನು ದೇವಸ್ಥಾನದಲ್ಲಿದ್ದೀನಿ, ನೀನೂ ಬಾ.|Naanu devasthaanadalliddeeni, neenoo baa.", "te": "నేను గుడిలో ఉన్నాను, నువ్వూ రా.|Nenu gudilo unnaanu, nuvvoo raa.", "en": "I am at the temple. You come too."},
	"care": {"ta": "பத்திரமா போ.|Pathiramaa po.", "ml": "സൂക്ഷിച്ച് പോ.|Sookshichu po.", "kn": "ಹುಷಾರಾಗಿ ಹೋಗು.|Hushaaraagi hogu.", "te": "జాగ్రత్తగా వెళ్ళు.|Jaagrattagaa vellu.", "en": "Go carefully."},
	"came": {"ta": "வந்துட்டியா! உனக்காக தான் காத்திருந்தேன்.|Vandhuttiyaa! Unakkaaga thaan kaathirundhen.", "ml": "വന്നല്ലോ! നിന്നെ കാത്തിരിക്കുകയായിരുന്നു.|Vannallo! Ninne kaathirikkukayaayirunnu.", "kn": "ಬಂದ್ಯಾ! ನಿನಗಾಗೇ ಕಾಯ್ತಿದ್ದೆ.|Bandyaa! Ninagaage kaaytidde.", "te": "వచ్చావా! నీ కోసమే చూస్తున్నాను.|Vacchaavaa! Nee kosame choostunnaanu.", "en": "You came! I was waiting only for you."},
	"pray": {"ta": "வா, சேர்ந்து கும்பிடலாம்.|Vaa, serndhu kumbidalaam.", "ml": "വാ, നമുക്ക് ഒരുമിച്ച് തൊഴാം.|Vaa, namukku orumichu thozhaam.", "kn": "ಬಾ, ಒಟ್ಟಿಗೆ ಕೈ ಮುಗಿಯೋಣ.|Baa, ottige kai mugiyona.", "te": "రా, కలిసి దండం పెట్టుకుందాం.|Raa, kalisi dandam pettukundaam.", "en": "Come, let us pray together."},
	"with": {"ta": "சாமி உன்னோட இருக்கு.|Saami unnoda irukku.", "ml": "ദൈവം നിന്റെ കൂടെയുണ്ട്.|Daivam ninte koodeyundu.", "kn": "ದೇವರು ನಿನ್ನ ಜೊತೆ ಇದ್ದಾರೆ.|Devaru ninna jothe iddaare.", "te": "దేవుడు నీతో ఉన్నాడు.|Devudu neetho unnaadu.", "en": "God is with you."},
	"go": {"ta": "வீட்டுக்கு போகலாம்.|Veettukku pogalaam.", "ml": "വീട്ടിലേക്ക് പോകാം.|Veettilekku pokaam.", "kn": "ಮನೆಗೆ ಹೋಗೋಣ.|Manege hogona.", "te": "ఇంటికి వెళ్దాం.|Intiki veldaam.", "en": "Let us go home."},
	"how": {"ta": "எப்படி இருக்கீங்க?|Eppadi irukkeenga?", "ml": "സുഖമാണോ?|Sukhamaano?", "kn": "ಹೇಗಿದ್ದೀರಾ?|Hegiddeeraa?", "te": "ఎలా ఉన్నారు?|Elaa unnaaru?", "en": "How are you?"},
	"from": {"ta": "எந்த ஊர் நீங்க?|Endha oor neenga?", "ml": "നാട് എവിടെയാ?|Naadu evideyaa?", "kn": "ಯಾವ ಊರು ನಿಮ್ದು?|Yaava ooru nimdu?", "te": "మీది ఏ ఊరు?|Meedi ye ooru?", "en": "Which town are you from?"}}
## The line for this place. more: English words that follow it.
static func t(k: String, more := "") -> String:
	var q: Dictionary = L[k]; var g := Local.lang(); var e: String = q.en + (" " + more if more != "" else ""); return "%s|%s" % [q[g], e] if q.has(g) else e
static func english(s: String) -> String: return s.get_slice("|", 2) if s.count("|") >= 2 else s
static func own(s: String) -> String: return s.get_slice("|", 0) if s.count("|") >= 2 else ""
## Says a line: the local words when there are some, then what is only there in English.
static func say(s: String, seed_: int, woman: bool, loud := 1.0) -> void: Voice.say(s if s.count("|") >= 2 else s.replace("|", " "), seed_, woman, loud, true)
