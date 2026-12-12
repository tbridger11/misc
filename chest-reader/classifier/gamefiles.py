"""Copies item pictures out of your own Minecraft (Bedrock) install into minecraft-icons/.

Items are flat pictures in the game files. Blocks aren't: the game draws them as little 3D
cubes, so this draws them the same way from their textures.
"""
import io
import json
import os
import re
import struct
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
ICONS = ROOT / "minecraft-icons"
SIZE = 48  # icons are saved 48x48 (the game's 16x16, three times bigger)


# ---------- reading the game's files ----------

def find_game():
    cmd = "(Get-AppxPackage *MinecraftUWP*).InstallLocation"
    # The full path, so a different powershell.exe in the current folder can't be run by mistake
    powershell = Path(os.environ["SystemRoot"], "System32", "WindowsPowerShell", "v1.0", "powershell.exe")
    out = subprocess.run([str(powershell), "-NoProfile", "-Command", cmd], capture_output=True, text=True,
                         creationflags=subprocess.CREATE_NO_WINDOW).stdout.strip()
    for folder in out.splitlines() + [r"C:\XboxGames\Minecraft for Windows\Content"]:
        packs = Path(folder) / "data" / "resource_packs"
        if (packs / "vanilla").exists():
            return packs
    raise SystemExit("Couldn't find Minecraft for Windows on this PC.")


def read_archive(path):
    """.brarchive: a 16-byte header, 256 bytes per file (name, offset, length), then the files."""
    if not path.exists():
        return {}
    data = path.read_bytes()
    _, count, _ = struct.unpack_from("<QII", data)
    base, files = 16 + 256 * count, {}
    for i in range(count):
        at = 16 + 256 * i
        name = data[at + 1:at + 1 + data[at]].decode()
        offset, length = struct.unpack_from("<II", data, at + 248)
        files[name] = data[base + offset:base + offset + length]
    return files


def read_json(data):
    """The game's JSON has comments and stray commas in it."""
    text = data.decode("utf-8-sig")
    text = re.sub(r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/', lambda m: m[1] or "", text, flags=re.S)
    return json.loads(re.sub(r",(\s*[}\]])", r"\1", text), strict=False)


class Game:
    """Everything needed from the game. Newer versions are layered over older ones, as the game does."""

    def __init__(self):
        root = find_game()
        version = lambda p: [int(n) for n in re.findall(r"\d+", p.name)]
        self.items, self.terrain, self.blocks, self.names, self.pictures = {}, {}, {}, {}, {}
        for pack in [root / "vanilla"] + sorted(root.glob("vanilla_1.*"), key=version):
            archive = pack / "__brarchive"
            top = read_archive(archive / "textures.brarchive")
            for name, into in (("item_texture.json", self.items), ("terrain_texture.json", self.terrain)):
                loose = pack / "textures" / name
                data = loose.read_bytes() if loose.exists() else top.get(name)
                if data:
                    into.update(read_json(data)["texture_data"])
            if (pack / "blocks.json").exists():
                for key, block in read_json((pack / "blocks.json").read_bytes()).items():
                    if isinstance(block, dict):  # newer versions only list what changed
                        self.blocks[key] = {**self.blocks.get(key, {}), **block}
            for kind in ("items", "blocks"):
                for folder, files in self._folders(archive / "textures", kind):
                    for name, data in files.items():
                        if name.endswith((".png", ".tga")):
                            self.pictures[f"textures/{folder}/{name[:-4]}"] = data
            lang = pack / "texts" / "en_GB.lang"
            if lang.exists():
                for line in lang.read_text("utf-8-sig").splitlines():
                    m = re.match(r"(item|tile)\.(.+?)\.name=([^\t#]*)", line)
                    if m:
                        self.names[f"{m[1]}.{m[2]}"] = m[3].strip()
        self.font = read_archive(root / "vanilla/__brarchive/font.brarchive")["default8.png"]

    @staticmethod
    def _folders(base, kind):
        yield kind, read_archive(base / f"{kind}.brarchive")
        for path in (base / kind).rglob("*.brarchive"):
            yield path.relative_to(base).with_suffix("").as_posix(), read_archive(path)

    def picture(self, path):
        data = self.pictures.get(path)
        if not data:
            return None
        im = Image.open(io.BytesIO(data)).convert("RGBA")
        side = min(im.size)  # animated ones are tall strips: take the first frame
        return im.crop((0, 0, side, side)).resize((16, 16), Image.NEAREST) if side != 16 else im.crop((0, 0, 16, 16))


def extract_raw():
    """Copies every texture out of the game exactly as it is, into minecraft-raw/."""
    print("Copying the raw textures from Minecraft...")
    root = find_game()
    version = lambda p: [int(n) for n in re.findall(r"\d+", p.name)]
    out, total = ROOT / "minecraft-raw", {}
    for pack in [root / "vanilla"] + sorted(root.glob("vanilla_1.*"), key=version):  # newer ones replace older ones
        base = pack / "__brarchive"
        for archive in [base / "textures.brarchive", base / "font.brarchive", *(base / "textures").rglob("*.brarchive")]:
            folder = archive.relative_to(base).with_suffix("")
            for name, data in read_archive(archive).items():
                if name.endswith((".png", ".tga")):
                    total[folder / name] = data
        for loose in (pack / "textures").rglob("*"):
            if loose.suffix in (".png", ".tga"):
                total[loose.relative_to(pack)] = loose.read_bytes()
    for path, data in total.items():
        to = (out / path).with_suffix(".png")
        to.parent.mkdir(parents=True, exist_ok=True)
        if path.suffix == ".png":
            to.write_bytes(data)
        else:  # a few are .tga, which most programs can't open
            try:
                Image.open(io.BytesIO(data)).save(to)
            except OSError:  # damaged, so keep the original
                to.with_suffix(".tga").write_bytes(data)
    print(f"Saved {len(total)} textures in {out.name}/")


# ---------- names ----------

# "boat_oak" in the files is "Oak Boat" in the game
FLIP = {"boat": "Boat", "bed": "Bed", "dye_powder": "Dye", "sign": "Sign", "seeds": "Seeds", "bucket": "Bucket",
        "minecart": "Minecart", "door": "Door", "spawn_egg": "Spawn Egg", "potion_bottle": "Potion",
        "harness": "Harness", "bundle": "Bundle", "cushion": "Cushion"}
EXACT = {"minecart_normal": "Minecart", "bucket_empty": "Bucket", "book_normal": "Book", "book_writable": "Book and Quill",
         "book_enchanted": "Enchanted Book", "book_written": "Written Book", "apple_golden": "Golden Apple", "carrot_golden": "Golden Carrot",
         "melon_speckled": "Glistering Melon Slice", "map_empty": "Empty Map", "map_filled": "Map", "slimeball": "Slimeball",
         "door_wood": "Oak Door", "door_iron": "Iron Door", "potion_bottle_empty": "Glass Bottle", "clock_item": "Clock",
         "compass_item": "Compass", "bow_standby": "Bow", "crossbow_standby": "Crossbow", "dye_powder_white": "Bone Meal",
         "dye_powder_black": "Ink Sac", "dye_powder_brown": "Cocoa Beans", "dye_powder_blue": "Lapis Lazuli",
         "dye_powder_white_new": "White Dye", "dye_powder_black_new": "Black Dye", "dye_powder_brown_new": "Brown Dye",
         "dye_powder_blue_new": "Blue Dye", "dye_powder_glow": "Glow Ink Sac", "spider_eye_fermented": "Fermented Spider Eye",
         "item_frame": "Item Frame", "nether_star": "Nether Star", "redstone_dust": "Redstone Dust", "reeds": "Sugar Cane",
         "fireworks_charge": "Firework Star", "sign": "Oak Sign", "boat_bamboo_raft": "Bamboo Raft", "quartz": "Nether Quartz", "bamboo": "Bamboo", "fishing_rod_uncast": "Fishing Rod", "comparator": "Redstone Comparator", "repeater": "Redstone Repeater",
         "minecart_command_block": "Minecart with Command Block"}
WORDS = {"darkoak": "Dark Oak", "silver": "Light Grey", "gray": "Grey", "tnt": "TNT", "wood": "Wooden", "gold": "Golden",
         "bigoak": "Dark Oak", "and": "and", "on": "on", "a": "a", "with": "with", "the": "the", "of": "of"}


def title(text):
    return " ".join(WORDS.get(w, w.capitalize()) for w in text.split("_") if w)


def item_name(game, key, stem, only_one):
    if stem in EXACT:
        return EXACT[stem]
    if only_one and f"item.{key}" in game.names:
        return game.names[f"item.{key}"]
    if f"item.{stem}" in game.names:
        return game.names[f"item.{stem}"]
    if stem.startswith("record_"):
        return "Music Disc " + title(stem[7:])
    for prefix, name in FLIP.items():
        if stem.startswith(prefix + "_"):
            return f"{title(stem[len(prefix) + 1:])} {name}"
    for word in ("raw", "cooked", "baked", "poisonous"):
        if stem.endswith("_" + word):
            return f"{word.capitalize()} {title(stem[:-len(word) - 1])}"
    if re.search(r"_(axe|pickaxe|shovel|sword|hoe|helmet|chestplate|leggings|boots|ingot|nugget)$", stem):
        return title(stem)
    return title(stem).replace("Wooden", "Wood").replace("Golden", "Gold")


# ---------- drawing blocks ----------

def tinted(game, name):
    """A texture by its short name, with the green the game adds to grass and leaves."""
    entry = game.terrain.get(name, {}).get("textures")
    if isinstance(entry, dict) and "variations" in entry:
        entry = entry["variations"]
    if isinstance(entry, list):
        entry = entry[0] if entry else None
    if isinstance(entry, dict) and "variations" in entry:
        entry = entry["variations"][0]
    colour = None
    if isinstance(entry, dict):
        colour = entry.get("overlay_color") or entry.get("tint_color")
        entry = entry.get("path")
    im = game.picture(entry) if entry else None
    if im is None:
        return None
    a = np.array(im).astype(float)
    if colour:
        rgb = [int(colour.lstrip("#")[-6:][i:i + 2], 16) for i in (0, 2, 4)]
        overlay = a[..., 3] < 250  # these pictures use see-through to mark the part that gets coloured
        a[overlay, :3] = a[overlay, :3] * rgb / 255
        a[..., 3] = 255
    grey = np.abs(a[..., :3].max(-1) - a[..., :3].min(-1)).mean() < 6
    if grey and re.search(r"leaves|vine|fern|tallgrass|short_grass|grass_top|grass_carried|waterlily", name):
        a[..., :3] *= np.array([119, 171, 47]) / 255
    return Image.fromarray(a.astype(np.uint8))


def box(x0, y0, z0, x1, y1, z1):
    return x0 / 16, y0 / 16, z0 / 16, x1 / 16, y1 / 16, z1 / 16


SHAPES = [  # first match wins; boxes are listed back to front
    (r"_slab$", [box(0, 0, 0, 16, 8, 16)]),
    (r"_stairs$", [box(0, 0, 0, 16, 8, 16), box(8, 8, 0, 16, 16, 16)]),
    (r"fence_gate$", [box(6, 2, 0, 10, 16, 3), box(7, 5, 3, 9, 15, 13), box(6, 2, 13, 10, 16, 16)]),
    (r"fence$", [box(6, 0, 0, 10, 16, 4), box(7, 5, 4, 9, 7, 12), box(7, 12, 4, 9, 15, 12), box(6, 0, 12, 10, 16, 16)]),
    (r"_wall$", [box(5, 0, 0, 11, 13, 4), box(4, 0, 4, 12, 16, 12), box(5, 0, 12, 11, 13, 16)]),
    (r"pressure_plate$", [box(1, 6, 1, 15, 8, 15)]),
    (r"_button$", [box(5, 6, 6, 11, 10, 10)]),
    (r"trapdoor$", [box(0, 6, 0, 16, 9, 16)]),
    (r"carpet$", [box(0, 6, 0, 16, 7, 16)]),
    (r"^daylight_detector$", [box(0, 2, 0, 16, 8, 16)]),
    (r"chest$", [box(1, 0, 1, 15, 14, 15)]),
    (r"anvil$", [box(2, 0, 2, 14, 4, 14), box(4, 4, 3, 12, 5, 13), box(6, 5, 4, 10, 10, 12), box(3, 10, 0, 13, 16, 16)]),
]
CUBE = [box(0, 0, 0, 16, 16, 16)]
SEE_THROUGH = r"leaves|glass$|trapdoor|grate|spawner|scaffolding|slime|honey|vault|ice$|fence|wall|stairs|slab"


def turned(boxes):
    """The same shape facing the other way: across instead of along, and stairs climbing to the left."""
    if boxes == SHAPES[1][1]:
        return [boxes[0], box(0, 8, 0, 8, 16, 16)]
    return [(z0, y0, x0, z1, y1, x1) for x0, y0, z0, x1, y1, z1 in boxes]


# How bright the left and right faces are, and how far the top is turned. Measured from real screenshots
BEDROCK, JAVA = ((0.75, 0.5), 90), ((0.675, 0.446), 0)


def draw_boxes(boxes, top, left, right, shades=BEDROCK[0]):
    big = SIZE * 4
    unit = big / 16 * 0.625 * 16
    canvas = Image.new("RGBA", (big, big))

    def at(x, y, z):  # the game's angle: turned 45 degrees and tipped 30
        return (big / 2 + (x - z) * 0.7071 * unit,
                big / 2 + ((x + z - 1) * 0.3536 - (y - 0.5) * 0.866) * unit)

    def face(tex, shade, corners, part):
        u0, v0, u1, v1 = [round(p * 16) for p in part]
        tex = tex.crop((u0, v0, max(u1, u0 + 1), max(v1, v0 + 1)))
        a = np.array(tex).astype(float)
        a[..., :3] *= shade
        tex = Image.fromarray(a.astype(np.uint8)).resize((tex.width * 16, tex.height * 16), Image.NEAREST)
        (ox, oy), (ux, uy), (vx, vy) = corners
        m = np.linalg.inv([[(ux - ox) / tex.width, (vx - ox) / tex.height, ox],
                           [(uy - oy) / tex.width, (vy - oy) / tex.height, oy], [0, 0, 1]])
        canvas.alpha_composite(tex.transform((big, big), Image.AFFINE, m[:2].flatten(), Image.NEAREST))

    for x0, y0, z0, x1, y1, z1 in boxes:
        face(left, shades[0], (at(x0, y1, z1), at(x1, y1, z1), at(x0, y0, z1)), (x0, 1 - y1, x1, 1 - y0))
        face(right, shades[1], (at(x1, y1, z1), at(x1, y1, z0), at(x1, y0, z1)), (1 - z1, 1 - y1, 1 - z0, 1 - y0))
        face(top, 1.0, (at(x0, y1, z0), at(x1, y1, z0), at(x0, y1, z1)), (x0, z0, x1, z1))
    return canvas.resize((SIZE, SIZE), Image.BOX)


def draw_block(game, key, block):
    """Every way the block might be drawn. Java and Bedrock differ in shading and which way blocks face."""
    tex = block.get("carried_textures") or block.get("textures")
    if not tex:
        return []
    if isinstance(tex, str):
        tex = dict.fromkeys(("up", "left", "right"), tex)
    else:
        side = tex.get("side")
        tex = {"up": tex.get("up", side), "left": tex.get("south", side), "right": tex.get("east", side)}
    faces = [tinted(game, tex[f]) if tex[f] else None for f in ("up", "left", "right")]
    if None in faces:
        return []
    clear = (np.array(faces[1])[..., 3] < 128).mean()
    if "glass_pane" in key or (clear > 0.3 and not re.search(SEE_THROUGH, key)):
        return [faces[1].resize((SIZE, SIZE), Image.NEAREST)]  # plants, rails, torches and so on are flat
    shape = next((b for pattern, b in SHAPES if re.search(pattern, key)), CUBE)
    top, left, right = faces
    return [im for shades, turn in (BEDROCK, JAVA) for im in (draw_boxes(shape, top.rotate(turn), left, right, shades),
                                                              draw_boxes(turned(shape), top.rotate(turn), right, left, shades))]


# Technical blocks you can't hold, and old names that newer ones replaced
SKIP = re.compile(r"^(air|bed|bell|bamboo_sapling|(?!.*trap).*door|deprecated_.*|format_version|planks|wool|log2?|wood|leaves2?|stained_.*|concrete|concretePowder|coral.*|sapling|stone_slab\d*"
                  r"|wooden_slab|shulker_box|carpet|fence|red_flower|yellow_flower|monster_egg|info_update2?|movingBlock|reserved6"
                  r"|skull|tallgrass|double_plant|purpur_block|prismarine|sponge|.*[aA]rmCollision|.*_stem|client_request.*"
                  r"|border_block|allow|deny|light_block.*|structure_.*|barrier|invisible.*|glowingobsidian|netherreactor|stonecutter"
                  r"|cave_vines.*|sweet_berry_bush|pitcher_crop|torchflower_crop|bubble_column|fire|soul_fire|portal|end_portal|end_gateway"
                  r"|wheat|carrots|potatoes|beetroot|cocoa|frosted_ice|farmland)$"
                  r"|double_|_double|^element_|^hard_|^chemical|^waxed_|^infested_|^lit_|^unlit_|^powered_(re|com)|^unpowered|flowing_|^lava|^water$"
                  r"|standing_|wall_(sign|banner)|^colored_torch|_hang\d?$|_head$|_skull$|candle_cake|^unknown|_cauldron$|_daylight")


# ---------- all together ----------

def extract():
    print("Copying item pictures from Minecraft (only needed once)...")
    game = Game()
    made, seen, others = {}, set(), []

    twice = {"Tropical Bucket": "Tropical Fish Bucket", "Tropicalfish Spawn Egg": "Tropical Fish Spawn Egg",
             "Gold Nautilus Armor": "Golden Nautilus Armour"}

    def keep(kind, name, im):
        name = twice.get(name, name)
        name = re.sub(r"[^\w '()&-]", "", name).strip()
        if im is None or not name or name.lower() in made:
            return
        pixels = im.tobytes()
        if pixels in seen or np.array(im)[..., 3].mean() < 4:
            return
        seen.add(pixels)
        made[name.lower()] = (kind, name, im)

    for key, entry in game.items.items():
        tex = entry.get("textures")
        tex = tex if isinstance(tex, list) else [tex]
        for t in tex:
            path = t.get("path") if isinstance(t, dict) else t
            stem = str(path).split("/")[-1]
            if not path or re.search(r"empty_|_pulling|overlay|quiver|_empty_slot|portfolio|ruby|^egg_|bundle_.*_open|^map_.*_|fishing_rod_cast|chalkboard|_dyed$", stem):
                continue
            im = game.picture(path)
            keep("items", item_name(game, key, stem, len(tex) == 1), im and im.resize((SIZE, SIZE), Image.NEAREST))
    # When two blocks share a picture, the one the picture is named after wins
    for key, block in sorted(game.blocks.items(), key=lambda kv: kv[1].get("textures") != kv[0]):
        if SKIP.search(key) or not isinstance(block, dict):
            continue
        name = game.names.get(f"tile.{key}") or title(key).replace("Golden", "Gold").replace("Wooden", "Wood")
        drawn = draw_block(game, key, block)
        if drawn:
            keep("blocks", name, drawn[0])
            for i, im in enumerate(drawn[1:], 2):
                if im.tobytes() not in seen and name.lower() in made and made[name.lower()][0] == "blocks":
                    seen.add(im.tobytes())
                    others.append((f"blocks-{i}", made[name.lower()][1], im))

    for kind, name, im in [*made.values(), *others]:
        (ICONS / kind).mkdir(parents=True, exist_ok=True)
        im.save(ICONS / kind / f"{name}.png")
    font = Image.open(io.BytesIO(game.font)).convert("RGBA")
    digits = Image.new("RGBA", (50, 7))  # each digit is 5 wide and 7 tall
    for d in range(10):
        digits.paste(font.crop((d * 8, 39, d * 8 + 5, 46)), (d * 5, 0))
    digits.save(ICONS / "digits.png")
    print(f"Saved {len(made)} pictures in {ICONS.name}/")


def contact_sheet(paths, out, columns=20):
    sheet = Image.new("RGB", (columns * 52, (len(paths) + columns - 1) // columns * 52), (139, 139, 139))
    for i, p in enumerate(paths):
        im = Image.open(p)
        sheet.paste(im, (i % columns * 52 + 2, i // columns * 52 + 2), im)
    sheet.save(out)


if __name__ == "__main__":
    extract()
    extract_raw()
    from classifier import recipes
    recipes.extract()
