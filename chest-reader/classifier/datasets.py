"""Downloads part of a labelled online dataset into datasets/.

"Minecraft Inventory Capture" by MinhLe999 on Hugging Face: real chest screenshots with every slot
labelled. It's Java Edition, so some pictures and names differ from Bedrock. Its licence is listed as
"other" with no details, so keep it to yourself and don't upload it anywhere.
https://huggingface.co/datasets/MinhLe999/minecraft-inventory-capture
"""
import hashlib
import json
import re
import tarfile
import urllib.request
from pathlib import Path

import numpy as np

from . import vision
from .gamefiles import ICONS, ROOT, Game, title

URL = "https://huggingface.co/datasets/MinhLe999/minecraft-inventory-capture/resolve/e7b0e7290a2ecb732aac8c5958f573045702c6c7/"
FOLDER = ROOT / "datasets" / "minecraft-inventory-capture"
# 9 GB in all, these are 665 MB. The long numbers are SHA-256 fingerprints, so a changed file is refused
PARTS = {"data/happyvn/shard_04.tar": "e3b29d2beb3f6933806ffb44202a1642efe0b895576e3f6d1ba3ee489ec1a696",
         "data/focus/natural_2/shard_00.tar": "6309d607721a64da40d3a81f3342c835f028f2c96d704460c25bc557d3ac7f21",
         "data/focus/happyvn/shard_01.tar": "43a0a5deb602a781f98f10742c7ea7020b86dd2198dd117c068941ec5078cac9"}


def download():
    for part, fingerprint in PARTS.items():
        done = FOLDER / Path(part).with_suffix("")
        if done.exists():
            continue
        print("Downloading", part)
        temp = FOLDER / "part.tar"
        FOLDER.mkdir(parents=True, exist_ok=True)
        urllib.request.urlretrieve(URL + part, temp)
        with open(temp, "rb") as f:
            if hashlib.file_digest(f, "sha256").hexdigest() != fingerprint:
                f.close()
                temp.unlink()
                raise SystemExit(f"{part} isn't the file that was expected, so it wasn't used. Try again.")
        with tarfile.open(temp) as tar:
            for entry in tar:  # only pictures and labels, and only by their own names
                name = Path(entry.name).name
                if entry.isfile() and name.endswith((".png", ".json")):
                    done.mkdir(parents=True, exist_ok=True)
                    (done / name).write_bytes(tar.extractfile(entry).read())
        temp.unlink()
    print(f"{len(list(FOLDER.rglob('*.png')))} labelled screenshots in {FOLDER.relative_to(ROOT)}")


# ---------- using it ----------

EXAMPLES = ROOT / "data" / "online-examples.npz"
UK = [("gray", "grey"), ("Gray", "Grey"), ("Chiseled", "Chiselled"), ("Oxidized", "Oxidised"), ("Armor", "Armour")]
SAME = {"repeater": "Redstone Repeater", "comparator": "Redstone Comparator", "packed_ice": "Compressed Ice"}


def namer():
    """Turns Java names like minecraft:iron_block into the names used here."""
    game = Game()
    known = {p.stem.lower(): p.stem for p in ICONS.glob("*/*.png")}

    def name(java):
        key = re.sub(r"^(waxed|infested)_", "", java.split(":")[-1])
        key = {"infested_stone": "stone"}.get(key, key)
        tries = [SAME.get(key), game.names.get(f"tile.{key}"), game.names.get(f"item.{key}"), title(key).replace("Wooden", "Wood") if key.endswith("wood") else title(key)]
        if key.endswith("_block"):
            tries.append("Block of " + title(key[:-6]))
        british = []
        for text in filter(None, tries):
            for a, b in UK:
                text = text.replace(a, b)
            british.append(text)
        for text in british + [t for t in tries if t]:
            if text.lower() in known:
                return known[text.lower()]
        return re.sub(r"[^\w '()&-]", "", british[-1])
    return name


def is_test(path):
    """One part, and every fifth screenshot of the others, are never learned from."""
    return "natural_2" in path.parts or int(path.stem) % 5 == 0


def slots_in(path):
    """(picture, what the number leaves uncovered, item, count, GUI size) for every full slot."""
    data, image = json.loads(path.read_text("utf-8")), vision.load(path.with_suffix(".png"))
    for s in data["slots"] + data["player_slots"]:
        if s["id"] != "empty" and s["size"] >= 16:
            unit = s["size"] / 16
            slot = vision.Slot(s["x"] - unit, s["y"] - unit, 18 * unit)
            text = "" if s["count"] == 1 else str(s["count"])
            yield vision.crop(image, slot, 24), vision.around(text), s["id"], s["count"], round(unit)


def build(per_size=2):
    """Saves real pictures of each item for the model to compare with.

    The game redraws items for each GUI size and tiny details move, so it needs each item at every size."""
    print("Picking examples from the online dataset...")
    name, best = namer(), {}
    for path in sorted(FOLDER.rglob("*.json")):
        if not is_test(path):
            for picture, seen, java, _, size in slots_in(path):
                mine = best.setdefault((name(java), size), [])
                mine.append((-int(seen.sum()), len(mine), picture, seen))
                mine.sort(key=lambda e: e[:2])  # the least covered are best
                del mine[per_size:]
    rows = [(e[2], e[3], item) for (item, _), mine in sorted(best.items()) for e in mine]
    EXAMPLES.parent.mkdir(exist_ok=True)
    np.savez_compressed(EXAMPLES, pictures=np.stack([r[0] for r in rows]), seen=np.stack([r[1] for r in rows]), names=[r[2] for r in rows])
    print(f"Saved {len(rows)} examples of {len({r[2] for r in rows})} items")


if __name__ == "__main__":
    download()
    build()
