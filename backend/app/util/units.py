"""Unit vocabulary shared by the description splitter and merger."""

# Units of other languages. One line per language; the first word of a group is
# the spelling the others merge under.
_LOCAL_GROUPS = """
# German
dose dosen
glas gläser
packung packungen pck pckg
päckchen
beutel
tüte tüten
flasche flaschen
becher
schachtel schachteln
kiste kisten
bund
tasse tassen
prise prisen
stück stk
el
tl
gramm
liter
# French
boîte boîtes
paquet paquets
sachet sachets
bouteille bouteilles
pot pots
botte bottes
pincée pincées
gousse gousses
càs
càc
gramme grammes
litre litres
# Spanish and Portuguese
lata latas
bote botes
paquete paquetes
botella botellas
manojo manojos
taza tazas
pizca pizcas
cucharada cucharadas
cucharadita cucharaditas
frasco frascos
pacote pacotes
garrafa garrafas
saco sacos
maço maços
xícara xícaras
chávena chávenas
pitada pitadas
colher colheres
gramo gramos
grama gramas
litro litros
# Italian
lattina lattine
scatola scatole
barattolo barattoli
bottiglia bottiglie
confezione confezioni
busta buste
mazzo mazzi
tazza tazze
pizzico pizzichi
cucchiaio cucchiai
cucchiaino cucchiaini
grammo grammi
# Dutch
blik blikken
blikje blikjes
pak pakken
pakje pakjes
fles flessen
zak zakken
zakje zakjes
potje potjes
bos bossen
kopje kopjes
snufje snufjes
# Polish
puszka puszki puszek
słoik słoiki słoików
opakowanie opakowania opakowań
butelka butelki butelek
pęczek pęczki pęczków
szklanka szklanki szklanek
szczypta szczypty szczypt
łyżka łyżki łyżek
łyżeczka łyżeczki łyżeczek
"""
_LOCAL = [line.split() for line in _LOCAL_GROUPS.strip().splitlines() if line[0] != "#"]
_LOCAL_PATTERN = "|".join(
    sorted({word for group in _LOCAL for word in group}, key=len, reverse=True)
)

# The word units outrank the SI ones so that "lb" and "pt" are not read as a
# litre followed by a stray letter.
TERMINALS = r"""
COUNT.5: "x"i
SI_WEIGHT.5: "mg"i | "g"i | "kg"i
SI_VOLUME.5: "ml"i | "l"i
IMPERIAL_WEIGHT.6: /(?:oz|lbs?)\b/i
IMPERIAL_VOLUME.6: /(?:tsps?|tbsps?|fl\s?oz|cups?|pts?|qts?)\b/i
PACKAGING.6: /(?:packs?|packets?|bags?|tins?|cans?|jars?|bottles?|bunch(?:es)?|box(?:es)?|punnets?|dozen)\b/i
LOCAL.6: /(?:""" + _LOCAL_PATTERN + r""")\b/i
"""

NAMED = "COUNT | SI_WEIGHT | SI_VOLUME | IMPERIAL_WEIGHT | IMPERIAL_VOLUME | PACKAGING | LOCAL"

# Units spelled as words read better separated from the number: "3 tins", but
# "500g".
SPACED = {"DESCRIPTION", "IMPERIAL_WEIGHT", "IMPERIAL_VOLUME", "PACKAGING", "LOCAL"}

# Units whose plural spelling should merge with the singular. Listed rather
# than derived because stripping a trailing s turns "bottles" into "bottl".
PLURALS = {
    "lbs": "lb",
    "tsps": "tsp",
    "tbsps": "tbsp",
    "cups": "cup",
    "pts": "pt",
    "qts": "qt",
    "packs": "pack",
    "packets": "packet",
    "bags": "bag",
    "tins": "tin",
    "cans": "can",
    "jars": "jar",
    "bottles": "bottle",
    "bunches": "bunch",
    "boxes": "box",
    "punnets": "punnet",
    **{word: group[0] for group in _LOCAL for word in group[1:]},
}


def canonical(unit: str) -> str:
    """Fold a unit to the spelling it should merge under."""
    value = unit.lower().strip().replace(" ", "")
    return PLURALS.get(value, value)
