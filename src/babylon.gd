class_name Babylon
extends RefCounted
## Everybody who works there. Each of them has something that is no use to the company
## whatsoever, and has never mentioned it.

## what they say when they get out, the same in English, what the card says about it, the
## colour they turn out to have, what the company makes of it, and what the card says then
const PEOPLE := [
	["CRIO ABEJAS", "I KEEP BEES", "Somebody got out, and keeps bees. (That was Spanish.)", Color("ffb91f"), "WE VALUE BEES", "The bees belong to the company now."],
	["J'AIME LA PLUIE", "I LIKE THE RAIN", "Somebody got out, and likes the rain. (That was French.)", Color("3f8fff"), "WE VALUE RAIN", "The rain belongs to the company now."],
	["CANTO MALE", "I SING BADLY", "Somebody got out, and sings badly. (That was Italian.)", Color("ff4636"), "WE VALUE SINGING", "The singing belongs to the company now."],
	["EU FACO PIPAS", "I MAKE KITES", "Somebody got out, and makes kites. (That was Portuguese.)", Color("35c56e"), "WE VALUE KITES", "The kites belong to the company now."],
	["KUJIRA GA SUKI", "I LIKE WHALES", "Somebody got out, and likes whales. (That was Japanese.)", Color("1fb0c9"), "WE VALUE WHALES", "The whales belong to the company now."],
	["I PAINT DOORS", "NOT FOR MONEY", "Somebody got out, and paints doors. Nobody pays for that.", Color("ff4fa8"), "WE VALUE DOORS", "The doors belong to the company now."],
	["WO YANG JINYU", "I KEEP GOLDFISH", "Somebody got out, and keeps goldfish. (That was Chinese.)", Color("ff7d1f"), "WE VALUE FISH", "The goldfish belong to the company now."],
	["AGAC DIKERIM", "I PLANT TREES", "Somebody got out, and plants trees. (That was Turkish.)", Color("86cf3e"), "WE VALUE TREES", "The trees belong to the company now."],
]
## the first one says it in English, so that you know what is going on. The last one only
## gets out when there is nothing left to get out of
const ORDER: Array[int] = [5, 0, 4, 1, 6, 2, 7, 3]
