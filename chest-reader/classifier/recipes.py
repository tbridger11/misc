"""Gets crafting recipes out of your own Minecraft install, for the Farm List overlay's drop-downs.

Writes data/recipes.txt, one line per item: name, how many it makes, its ingredients, and "smelt" if it's
made in a furnace. Ingredients look like "5 Iron Ingot|1 Chest".
"""
import json
import re
from collections import Counter

from .gamefiles import ROOT, Game, find_game, read_archive, read_json, title

RECIPES = ROOT / "data" / "recipes.txt"
TAGS = {"planks": "Planks", "coals": "Coal", "logs": "Log", "wool": "White Wool", "egg": "Egg", "wooden_slabs": "Oak Slab",
        "stone_crafting_materials": "Cobblestone", "stone_tool_materials": "Cobblestone",
        "soul_fire_base_blocks": "Soul Sand", "metal_nuggets": "Iron Nugget"}
# Older recipes use one id with a number for each kind
WOODS = ["oak", "spruce", "birch", "jungle", "acacia", "dark_oak"]
COLOURS = ["white", "orange", "magenta", "light_blue", "yellow", "lime", "pink", "gray", "light_gray", "cyan", "purple",
           "blue", "brown", "green", "red", "black"]
KINDS = {"planks": [f"{w}_planks" for w in WOODS], "log": [f"{w}_log" for w in WOODS[:4]], "log2": ["acacia_log", "dark_oak_log"],
         "boat": [f"{w}_boat" for w in WOODS], "wooden_slab": [f"{w}_slab" for w in WOODS], "fence": [f"{w}_fence" for w in WOODS],
         "wool": [f"{c}_wool" for c in COLOURS], "carpet": [f"{c}_carpet" for c in COLOURS], "concrete": [f"{c}_concrete" for c in COLOURS],
         "concrete_powder": [f"{c}_concrete_powder" for c in COLOURS], "bed": [f"{c}_bed" for c in COLOURS],
         "stained_glass": [f"{c}_stained_glass" for c in COLOURS], "stained_hardened_clay": [f"{c}_terracotta" for c in COLOURS],
         "stained_glass_pane": [f"{c}_stained_glass_pane" for c in COLOURS], "shulker_box": [f"{c}_shulker_box" for c in COLOURS],
         "stone": ["stone", "granite", "polished_granite", "diorite", "polished_diorite", "andesite", "polished_andesite"],
         "coal": ["coal", "charcoal"], "sand": ["sand", "red_sand"], "dirt": ["dirt", "coarse_dirt"],
         "sandstone": ["sandstone", "chiseled_sandstone", "cut_sandstone", "smooth_sandstone"],
         "red_sandstone": ["red_sandstone", "chiseled_red_sandstone", "cut_red_sandstone", "smooth_red_sandstone"],
         "quartz_block": ["quartz_block", "chiseled_quartz_block", "quartz_pillar", "smooth_quartz"],
         "stonebrick": ["stone_bricks", "mossy_stone_bricks", "cracked_stone_bricks", "chiseled_stone_bricks"],
         "prismarine": ["prismarine", "dark_prismarine", "prismarine_bricks"], "purpur_block": ["purpur_block", None, "purpur_pillar"],
         "sponge": ["sponge", "wet_sponge"],
         "cobblestone_wall": ["cobblestone_wall", "mossy_cobblestone_wall", "granite_wall", "diorite_wall", "andesite_wall", "sandstone_wall",
                              "brick_wall", "stone_brick_wall", "mossy_stone_brick_wall", "nether_brick_wall", "end_stone_brick_wall",
                              "prismarine_wall", "red_sandstone_wall", "red_nether_brick_wall"],
         "stone_slab": ["smooth_stone_slab", "sandstone_slab", None, "cobblestone_slab", "brick_slab", "stone_brick_slab", "quartz_slab", "nether_brick_slab"],
         "stone_slab2": ["red_sandstone_slab", "purpur_slab", "prismarine_slab", "dark_prismarine_slab", "prismarine_brick_slab",
                         "mossy_cobblestone_slab", "smooth_sandstone_slab", "red_nether_brick_slab"],
         "stone_slab3": ["end_stone_brick_slab", "smooth_red_sandstone_slab", "polished_andesite_slab", "andesite_slab",
                         "diorite_slab", "polished_diorite_slab", "granite_slab", "polished_granite_slab"],
         "stone_slab4": ["mossy_stone_brick_slab", "smooth_quartz_slab", "stone_slab", "cut_sandstone_slab", "cut_red_sandstone_slab"],
         "dye": ["ink_sac", "red_dye", "green_dye", "cocoa_beans", "lapis_lazuli", "purple_dye", "cyan_dye", "light_gray_dye", "gray_dye",
                 "pink_dye", "lime_dye", "yellow_dye", "light_blue_dye", "magenta_dye", "orange_dye", "bone_meal", "black_dye",
                 "brown_dye", "blue_dye", "white_dye"]}
# Where the game's own list of names doesn't match the id
NAMES = {"redstone": "Redstone Dust", "quartz": "Nether Quartz", "repeater": "Redstone Repeater", "comparator": "Redstone Comparator",
         "noteblock": "Note Block", "golden_rail": "Powered Rail", "lit_pumpkin": "Jack o'Lantern", "hardened_clay": "Terracotta",
         "brick_block": "Bricks", "nether_brick": "Nether Bricks", "netherbrick": "Nether Brick", "packed_ice": "Packed Ice",
         "trapdoor": "Oak Trapdoor", "fence_gate": "Oak Fence Gate", "wooden_button": "Oak Button", "wooden_door": "Oak Door",
         "wooden_pressure_plate": "Oak Pressure Plate", "sign": "Oak Sign", "stone_stairs": "Cobblestone Stairs",
         "normal_stone_stairs": "Stone Stairs", "undyed_shulker_box": "Shulker Box", "reeds": "Sugar Cane", "sugar_cane": "Sugar Cane",
         "slime": "Slime Block", "web": "Cobweb", "melon_block": "Melon", "sealantern": "Sea Lantern", "seaLantern": "Sea Lantern",
         "waterlily": "Lily Pad", "magma": "Magma Block", "netherstar": "Nether Star", "nether_star": "Nether Star", "emptymap": "Empty Map", "emptyMap": "Empty Map",
         "carrotonastick": "Carrot on a Stick", "carrotOnAStick": "Carrot on a Stick", "appleenchanted": "Enchanted Golden Apple", "appleEnchanted": "Enchanted Golden Apple",
         "record_5": "Music Disc 5", "end_bricks": "End Stone Bricks", "smooth_stone": "Smooth Stone"}


def all_recipes():
    """Every crafting and furnace recipe, with newer versions of the game replacing older ones."""
    root, found = find_game().parent / "behavior_packs", {}
    version = lambda p: [int(n) for n in re.findall(r"\d+", p.name)]
    for pack in [root / "vanilla"] + sorted(root.glob("vanilla_1.*"), key=version):
        for name, data in read_archive(pack / "__brarchive" / "recipes.brarchive").items():
            if name.endswith(".json"):
                recipe = read_json(data)
                kind = next((k for k in recipe if k.startswith("minecraft:recipe_")), None)
                if kind:
                    found[name] = (kind[17:], recipe[kind])
    return found.values()


class Names:
    def __init__(self):
        self.game = Game()

    def of(self, thing):
        """The name of something in a recipe, or None if it isn't known."""
        if isinstance(thing, list):  # any of these will do
            thing = thing[0]
        if isinstance(thing, dict):
            if "tag" in thing:
                return TAGS.get(thing["tag"].split(":")[-1])
            data = thing.get("data", 0)
            thing = f"{thing.get('item', '')}:{data}" if isinstance(data, int) else thing.get("item", "")
        parts = thing.removeprefix("minecraft:").split(":")
        key = parts[0]
        number = int(parts[1]) if len(parts) > 1 and parts[1].isdigit() and int(parts[1]) < 1000 else 0
        if key in KINDS:
            if number >= len(KINDS[key]) or not KINDS[key][number]:
                return None
            key = KINDS[key][number]
        if key in NAMES:
            return NAMES[key]
        for at in (f"item.{key}", f"tile.{key}"):
            if at in self.game.names:
                return self.game.names[at]
        return title(key).replace("Wooden", "Wood" if key.endswith("wood") else "Wooden") if key else None


def read(kind, recipe, names):
    """(name, how many it makes, {ingredient: count}, smelted) or None"""
    if kind == "furnace":
        out, used = names.of(recipe["output"]), [(names.of(recipe["input"]), 1)]
        makes = 1
    elif kind in ("shaped", "shapeless") and "crafting_table" in recipe.get("tags", []):
        result = recipe["result"][0] if isinstance(recipe["result"], list) else recipe["result"]
        out, makes = names.of(result), result.get("count", 1) if isinstance(result, dict) else 1
        if kind == "shaped":
            letters = Counter("".join(recipe["pattern"]).replace(" ", ""))
            used = [(names.of(recipe["key"][c]), n) for c, n in letters.items() if c in recipe["key"]]
        else:
            used = [(names.of(i), i.get("count", 1) if isinstance(i, dict) else 1) for i in recipe["ingredients"]]
    else:
        return None
    if not out or any(not n for n, _ in used):
        return None
    total = Counter()
    for n, count in used:
        total[n] += count
    return out, makes, dict(total), kind == "furnace"


# The same item under the name the screenshot reader uses
ALSO = {"Steak": "Cooked Beef", "Minecart with Hopper": "Hopper Minecart", "Minecart with Chest": "Chest Minecart",
        "Minecart with TNT": "TNT Minecart", "Shulker Box": "Undyed Shulker Box"}


def built_in():
    """Recipes the game doesn't keep in its files, because they come in so many colours and woods."""
    for colour in (title(c) for c in COLOURS):
        dye = {f"{colour} Dye": 1}
        yield f"{colour} Bed", 1, {f"{colour} Wool": 3, "Planks": 3}
        if colour != "White":
            yield f"{colour} Wool", 1, {"White Wool": 1, **dye}
        yield f"{colour} Carpet", 3, {f"{colour} Wool": 2}
        yield f"{colour} Concrete Powder", 8, {"Sand": 4, "Gravel": 4, **dye}
        yield f"{colour} Stained Glass", 8, {"Glass": 8, **dye}
        yield f"{colour} Stained Glass Pane", 16, {f"{colour} Stained Glass": 6}
        yield f"{colour} Terracotta", 8, {"Terracotta": 8, **dye}
        yield f"{colour} Shulker Box", 1, {"Undyed Shulker Box": 1, **dye}
    for wood in (title(w) for w in WOODS):
        yield f"{wood} Trapdoor", 2, {f"{wood} Planks": 6}
        yield f"{wood} Pressure Plate", 1, {f"{wood} Planks": 2}
        yield f"{wood} Button", 1, {f"{wood} Planks": 1}


# Ways of making things you'd only use if you had the odd ingredient lying around
ODD = re.compile(r"Crimson|Warped|Mangrove|Cherry|Pale|Bamboo|Acacia|Birch|Jungle|Spruce|Dark Oak|Stripped|Wood$|Charcoal|Red Sand|Deepslate|Blackstone"
                 r"|Waxed|Nugget$")
GEAR = re.compile(r"(Axe|Pickaxe|Shovel|Sword|Hoe|Spear|Helmet|Chestplate|Leggings|Boots|Armou?r|Ore)$")


def best(recipes):
    """The most ordinary recipe for each item. Leaves out ones that only unpack storage blocks, and smelting
    ores or old gear, as that's not how you'd usually get those."""
    makes_block = {(out, *used) for out, _, used, _ in recipes if len(used) == 1}
    chosen = {}
    for place, (out, makes, used, smelted) in enumerate(recipes):
        only = next(iter(used)) if len(used) == 1 else None
        nugget = out.endswith("Nugget")
        if out in used or smelted and (nugget or GEAR.search(only)):
            continue
        if only and not nugget and (only.endswith("Nugget") or (only, out) in makes_block and makes > 1):
            continue
        if out == "Honey Bottle" or only and "Waxed" in only and "Waxed" not in out:
            continue
        odd = sum(bool(ODD.search(name)) and not (ODD.search(name)[0] in out) for name in used)
        recolour = any(name.split()[-1] == out.split()[-1] and name.split()[0] != "White" for name in used)
        worse = (smelted, odd, recolour, place)
        if out not in chosen or worse < chosen[out][0]:
            chosen[out] = (worse, makes, used, smelted)
    return {out: entry[1:] for out, entry in chosen.items()}


def extract():
    print("Copying crafting recipes from Minecraft...")
    names = Names()
    recipes = best([r for kind, recipe in all_recipes() if (r := read(kind, recipe, names))])
    recipes.setdefault("Planks", (4, {"Log": 1}, False))
    for out, makes, used in built_in():
        recipes.setdefault(out, (makes, used, False))
    for name, other in ALSO.items():
        if name in recipes:
            recipes.setdefault(other, recipes[name])
    RECIPES.parent.mkdir(exist_ok=True)
    lines = [f"{out}\t{makes}\t{'|'.join(f'{n} {name}' for name, n in used.items())}\t{'smelt' if smelted else ''}"
             for out, (makes, used, smelted) in sorted(recipes.items())]
    RECIPES.write_text("\n".join(lines) + "\n", "utf-8", newline="\n")
    print(f"Saved {len(lines)} recipes in {RECIPES.relative_to(ROOT)}")


if __name__ == "__main__":
    extract()
