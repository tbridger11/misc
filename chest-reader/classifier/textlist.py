"""Reads a written list of materials, such as one copied from a video's description.

Understands things like "64 hoppers", "Hopper x64", "- Glass: 2 stacks" and "1 stack + 32 stone".
"""
import re

from .gamefiles import ICONS
from .recipes import RECIPES

ALIASES = {"redstone": "Redstone Dust", "repeater": "Redstone Repeater", "comparator": "Redstone Comparator", "quartz": "Nether Quartz",
           "iron": "Iron Ingot", "gold": "Gold Ingot", "copper": "Copper Ingot", "iron block": "Block of Iron", "gold block": "Block of Gold",
           "redstone block": "Block of Redstone", "diamond block": "Block of Diamond", "coal block": "Block of Coal", "copper block": "Block of Copper",
           "emerald block": "Block of Emerald", "quartz block": "Block of Quartz", "slime ball": "Slimeball", "wood plank": "Planks", "wooden plank": "Planks",
           "wood": "Log", "note": "Note Block", "minecart with hopper": "Hopper Minecart", "minecart with chest": "Chest Minecart",
           "shulker box": "Undyed Shulker Box", "steak": "Cooked Beef", "oak wood": "Oak Log", "trap door": "Oak Trapdoor", "trapdoor": "Oak Trapdoor"}
SIXTEEN = re.compile(r"Pearl$|^Egg$|^Snowball$|^Bucket$|Sign$|Banner$|Honey Bottle|Armou?r Stand")  # these stack to 16
SPELLING = [(r"\bgray\b", "grey"), (r"\barmor\b", "armour"), (r"\bchiseled\b", "chiselled"), (r"\boxidized\b", "oxidised"), (r"\bcolor", "colour")]
NUMBER = r"(?:\d{1,3}(?:,\d{3})+|\d+)"
STACKS = r"(?:stacks?|stx|s)\b"
AMOUNT = rf"{NUMBER}(?:\s*(?:\+|and|&)\s*{NUMBER})?"


def simple(text):
    text = text.lower()
    for pattern, right in SPELLING:
        text = re.sub(pattern, right, text)
    return re.sub(r"[^a-z0-9' ]+", " ", text).strip()


def singular(text):
    if re.search(r"(ch|sh|x)es$", text):  # torches, boxes
        return text[:-2]
    return text[:-1] if text.endswith("s") and not text.endswith("ss") else text


class Known:
    """The names of everything in the game, so prose can be told apart from items."""

    def __init__(self):
        names = {p.stem for p in ICONS.glob("*/*.png")}
        if RECIPES.exists():
            for line in RECIPES.read_text("utf-8").splitlines():
                names.add(line.split("\t")[0])
        self.exact = {simple(n): n for n in sorted(names)}
        self.loose = {singular(k): n for k, n in self.exact.items()}
        self.kinds = {singular(k).split()[-1] for k in self.exact if len(k.split()) > 1}

    def find(self, text):
        text = re.sub(r"^(?:of|an?|the|some)\s+", "", re.sub(r"\s+", " ", simple(text)))
        if text in self.exact:
            return self.exact[text]
        one = singular(text)
        found = ALIASES.get(text) or ALIASES.get(one) or self.exact.get(one) or self.loose.get(one)
        return found or self.exact.get(re.sub(r"^(\w+?)s (with|of) ", r"\1 \2 ", text))

    def vague(self, text):
        """"beds" or "birch trees": not one exact item, but worth keeping on the list."""
        text = simple(text)
        if 0 < len(text.split()) <= 3 and singular(text).split()[-1] in self.kinds:
            return text.capitalize()


def number(text):
    return int(text.replace(",", ""))


def read_line(line, known, anything=False):
    """(name, count) or None if it doesn't look like an item. With anything, "20 Villagers" counts too."""
    line = re.sub(r"\([^)]*\)|\[[^\]]*\]", " ", line)                  # notes in brackets
    line = re.sub(r"^[^\w]+", "", line).strip(" .;:-\u2013\u2014\t")  # bullets
    if not line or re.search(r"https?:|www\.|@|^\d{1,2}:\d\d", line):  # links and video chapters
        return None
    stacks = re.search(rf"(?<![\w,]){NUMBER}(?:\.5)?\s*{STACKS}(?:\s*(?:\+|and|&)\s*({NUMBER})(?!\s*{STACKS}))?", line, re.I)
    if stacks:
        whole = float(re.match(rf"{NUMBER}(?:\.5)?", stacks[0])[0].replace(",", ""))
        rest, name = number(stacks[1] or "0"), line[:stacks.start()] + " " + line[stacks.end():]
    else:
        m = re.match(rf"(?:x\s*)?({NUMBER})\s*x?\s+(.+)$", line, re.I) or re.match(rf"({NUMBER})x?([a-z].+)$", line, re.I)
        if m:
            whole, rest, name = 0, number(m[1]), m[2]
        else:
            m = re.match(rf"(.+?)(?:\s*[:=\u2013\u2014-]\s*|\s+)x?\s*({NUMBER})\s*x?$", line, re.I)
            whole, rest, name = (0, number(m[2]), m[1]) if m else (0, 0, line)
    found = known.find(name) or (known.vague(name) if whole or rest else None)
    if not found and anything and (whole or rest) and re.fullmatch(r"[A-Za-z][A-Za-z' -]{2,30}", name.strip()):
        found = simple(name).capitalize()
    if not found:
        return None
    count = int(whole * (16 if SIXTEEN.search(found) else 64)) + rest
    return found, min(9999, count or 1)


def read(text):
    """{item: count} in the order they were written."""
    known, total = Known(), {}
    for line in text.splitlines()[:400]:
        whole = read_line(line, known)
        # "64 hoppers, 2 stacks of glass" on one line
        parts = [whole] if whole else [read_line(p, known) for p in re.split(r",(?!\d{3}\b)|;|\u2022|\band\b", re.sub(r"^[^:,]*:\s*(?=.*,)", "", line))]
        for item in parts:
            if item:
                total[item[0]] = min(9999, total.get(item[0], 0) + item[1])
    return total
