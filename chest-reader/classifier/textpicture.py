"""Reads a list of materials written in a picture, such as "20 Beds" on screen in a farm tutorial.

Windows' own text reader does the reading (see ocr.ps1). This works out which lines are the list and
which are subtitles, video titles, buttons or the overlays.
"""
import difflib
import math
import os
import re
import subprocess
import tempfile
from collections import Counter
from pathlib import Path

import cv2
import numpy as np

from . import textlist

BIGGEST = 2500  # Windows won't read pictures much larger than this
# The full path, so a different powershell.exe in the current folder can't be run by mistake
POWERSHELL = Path(os.environ["SystemRoot"], "System32", "WindowsPowerShell", "v1.0", "powershell.exe")


def versions(image):
    """The picture prepared a few ways, with how much each was scaled. Each gets different words right."""
    grow = min(1, BIGGEST / max(image.shape[:2]))
    if grow < 1:
        image = cv2.resize(image, None, fx=grow, fy=grow, interpolation=cv2.INTER_AREA)
    bright = np.clip((image.min(2).astype(int) - 150) * 3, 0, 255).astype(np.uint8)  # white writing only
    dark = 255 - bright
    yield "1", image, grow
    yield "2", dark, grow
    yield "3", cv2.resize(dark, None, fx=0.6, fy=0.6, interpolation=cv2.INTER_AREA), grow * 0.6
    if max(image.shape[:2]) * 2 <= BIGGEST:  # small writing
        yield "4", cv2.resize(image, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC), grow * 2


def words(image):
    """[((x, y, width, height, text), ...), straighten] for each version of the picture, all measured on the original."""
    with tempfile.TemporaryDirectory() as folder:
        scales = {}
        for name, picture, scale in versions(image):
            scales[name] = scale
            if picture.ndim == 3:
                picture = cv2.cvtColor(picture, cv2.COLOR_RGB2BGR)
            cv2.imencode(".png", picture)[1].tofile(str(Path(folder, name + ".png")))
        run = subprocess.run([str(POWERSHELL), "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(Path(__file__).with_name("ocr.ps1")), folder],
                             capture_output=True, timeout=30, creationflags=subprocess.CREATE_NO_WINDOW)
    if run.returncode:
        raise RuntimeError(run.stderr.decode("utf-8", "replace")[:500] or f"text reader stopped ({run.returncode})")
    found = []
    for line in run.stdout.decode("utf-8").splitlines():
        parts = line.split("\t")
        if parts[0] == "picture":
            found.append(([], math.radians(float(parts[2]))))
            scale = scales[parts[1]]
        elif len(parts) == 5:
            found[-1][0].append((*(int(p) / scale for p in parts[:4]), parts[4]))
    return found


def phrases(found, angle=0, middle=(0, 0)):
    """Joins words that sit next to each other. A wide gap means it's something else on the same row."""
    rows = []
    for word in sorted(found, key=lambda w: w[0]):
        x, y, w, h, _ = word
        for row in rows:
            lx, ly, lw, lh, _ = row[-1]
            if abs((y + h / 2) - (ly + lh / 2)) < max(h, lh) * 0.45 and x - (lx + lw) < max(h, lh) * 1.3:
                row.append(word)
                break
        else:
            rows.append([word])
    for row in rows:
        text = [w[4] for w in row]
        if re.fullmatch(r"[\dOolIS]+x?", text[0]) and (re.search(r"\d", text[0]) or text[0] in ("l", "I")):  # 2O is 20
            text[0] = text[0].translate(str.maketrans("OolIS", "00115"))
        if re.fullmatch(r"[xX][\dOolIS]+", text[-1]):  # xIO is x10
            text[-1] = "x" + text[-1][1:].translate(str.maketrans("OolIS", "00115"))
        top, bottom = min(w[1] for w in row), max(w[1] + w[3] for w in row)
        dx, dy = row[0][0] - middle[0], (top + bottom) / 2 - middle[1]  # back to where it is in the picture
        x, y = middle[0] + dx * math.cos(angle) - dy * math.sin(angle), middle[1] + dx * math.sin(angle) + dy * math.cos(angle)
        yield {"x": x, "y": y, "tall": float(np.median([w[3] for w in row])), "text": " ".join(text)}


class Misread(textlist.Known):
    """Also finds names that were read with a letter or two wrong, such as "Sticky Pistpns"."""

    def find(self, text):
        found = super().find(text)
        if found:
            return found
        text = textlist.singular(textlist.simple(text))
        close = difflib.get_close_matches(text, self.loose, 1, 0.86) if len(text) > 5 else None
        return self.loose[close[0]] if close else None


WAFFLE = re.compile(r"\b(any|following|these|those|more|each|per|videos?|episodes?|minutes?|hours?|seconds?|views|subscribers|likes)\b", re.I)


def read(image):
    """{item: count}, top to bottom and then the next column, or {} if there's no list in the picture."""
    known, lines = Misread(), []
    middle = image.shape[1] / 2, image.shape[0] / 2
    for number, (found, angle) in enumerate(words(image)):
        for line in phrases(found, angle, middle):
            line["version"] = number
            line["counted"] = bool(re.search(r"\d", line["text"]))
            item = textlist.read_line(line["text"], known)
            if not line["counted"]:  # without an amount it could be anything, unless it's exactly an item
                item = (item[0], 1) if item and known.exact.get(textlist.simple(line["text"])) else None
            line["sure"] = bool(item)
            line["item"] = item or (line["counted"] and textlist.read_line(line["text"], known, anything=True))
            if line["item"] and not WAFFLE.search(line["text"]):
                lines.append(line)
    if any(line["sure"] and line["counted"] for line in lines):
        lines = [line for line in lines if line["counted"]]
    sure = [line for line in lines if line["sure"]]
    if not sure:
        return {}

    # The list is whichever size of writing has the most items in it. Each column lines up down one side
    def alike(a, b):
        return 0.65 < a["tall"] / b["tall"] < 1.55

    def under(a, b):
        return abs(a["x"] - b["x"]) < max(a["tall"], b["tall"])
    main = max(sure, key=lambda a: (sum(alike(a, b) and under(a, b) for b in sure), a["tall"]))
    sure = [line for line in sure if alike(line, main)]
    kept = sure + [line for line in lines if not line["sure"] and alike(line, main) and any(under(line, s) for s in sure)]

    # Each version of the picture has its own go at a line. Go with what most of them said
    rows = []
    for line in sorted(kept, key=lambda a: a["y"]):
        same = next((r for r in rows if abs(r[0]["y"] - line["y"]) < main["tall"] * 0.6 and abs(r[0]["x"] - line["x"]) < main["tall"] * 2), None)
        same.append(line) if same else rows.append([line])
    if not any(line["counted"] for line in sure) and len(rows) < 3:
        return {}  # one or two item names by themselves are more likely to be a title or subtitles
    columns = []
    for row in sorted(rows, key=lambda r: r[0]["x"]):
        near = next((c for c in columns if abs(c[0][0]["x"] - row[0]["x"]) < main["tall"] * 4), None)
        near.append(row) if near else columns.append([row])
    total, done, certain = {}, [], sum(any(line["sure"] for line in row) for row in rows)
    for row in (r for c in columns for r in sorted(c, key=lambda r: r[0]["y"])):
        votes = Counter(line["item"] for line in row if line["sure"]) or Counter(line["item"] for line in row)
        if not any(line["sure"] for line in row) and (certain < 2 or len({line["version"] for line in row}) < 2 and certain < 4):
            continue  # it isn't an item in the game, and there's not enough to show it belongs to a list
        name, count = votes.most_common(1)[0][0]
        saw = {line["version"] for line in row}
        if any(item == (name, count) and not saw & others and abs(y - row[0]["y"]) < main["tall"] * 3 for item, others, y in done):
            continue  # the same line, seen a bit higher or lower in another version
        done.append(((name, count), saw, row[0]["y"]))
        total[name] = min(9999, total.get(name, 0) + count)
    return total
