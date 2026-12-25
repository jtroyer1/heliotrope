class_name Tongues
extends RefCounted
## One small word, in the mouths of the people who say it.
##
## Some of these languages have two of them: one that leaves out whoever you are
## talking to, and one that does not. Wherever there is a choice this is the second.
##
## What the glass can spell, the language, how it is written, which typeface it is
## printed in, and the voice that says it. tools/make_world.py bakes them into the bricks
## of two towers: the one that hangs upside down in hour seven, and the green one that
## everybody shares in hour eleven.

const WE: Array[Array] = [
	["WE", "English", "we", "jost", "en-us"],
	["NOSOTROS", "Spanish", "nosotros", "limelight", "es"],
	["NOUS", "French", "nous", "limelight", "fr-fr"],
	["WIR", "German", "wir", "jost", "de"],
	["NOS", "Portuguese", "nós", "limelight", "pt-br"],
	["NOI", "Italian", "noi", "limelight", "it"],
	["EMEIS", "Greek", "εμείς", "sans", "el"],
	["MY", "Russian", "мы", "jost", "ru"],
	["NAHNU", "Arabic", "نحن", "arabic", "ar"],
	["ANACHNU", "Hebrew", "אנחנו", "hebrew", "he"],
	["HAM", "Hindi", "हम", "deva", "hi"],
	["AMRA", "Bengali", "আমরা", "bengali", "bn"],
	["NAAM", "Tamil", "நாம்", "tamil", "ta"],
	["WO MEN", "Mandarin", "我们", "sc", "cmn"],
	["WATASHITACHI", "Japanese", "私たち", "jp", "ja"],
	["URI", "Korean", "우리", "kr", "ko"],
	["RAO", "Thai", "เรา", "thai", "th"],
	["CHUNG TA", "Vietnamese", "chúng ta", "sans", "vi"],
	["SISI", "Swahili", "sisi", "limelight", "sw"],
	["EGNA", "Amharic", "እኛ", "ethiopic", "am"],
	["CHVEN", "Georgian", "ჩვენ", "georgian", "ka"],
	["MENK", "Armenian", "մենք", "armenian", "hy"],
	["BIZ", "Turkish", "biz", "jost", "tr"],
	["KAKOU", "Hawaiian", "kākou", "sans", "haw"],
	["TATOU", "Māori", "tātou", "sans", "mi"],
	["KITA", "Indonesian", "kita", "limelight", "id"],
	["NUQANCHIK", "Quechua", "ñuqanchik", "sans", "qu"],
	["NANDE", "Guarani", "ñande", "limelight", "gn"],
	["MA", "Persian", "ما", "arabic", "fa"],
	["TEHUANTIN", "Nahuatl", "tehuantin", "jost", "nci"],
	["UAGUT", "Greenlandic", "uagut", "jost", "kl"],
	["RONA", "Setswana", "rona", "limelight", "tn"],
	["NI", "Welsh", "ni", "limelight", "cy"],
	["ME", "Finnish", "me", "limelight", "fi"],
]
## the first brick was baked in Babylon
const STONE := "𒉌𒉡"


## what the voice file is called
static func id(i: int) -> String:
	return "we_" + str(WE[i][0]).to_lower().replace(" ", "")
