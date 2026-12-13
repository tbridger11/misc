"""Works out which item is in a slot.

It compares the slot with every picture it knows: the ones from the game files, plus every slot you
have labelled. The closest match wins ("nearest neighbour"). Pixels covered by the
stack number are ignored. Training just means adding your labelled
slots to the pictures it compares against, so it learns from a single example and takes seconds.
"""
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

from . import vision
from .gamefiles import ICONS, ROOT

SIZE = 24              # pictures are compared at 24x24
CLOSE = 0.3            # items this close to the best match are too alike to be sure about
VIDEO_UNSURE = 28      # the same for videos, where the colours are further out
UNSURE = 12            # average colour difference above this means "not sure" (95% of right answers are under 11)
LABELS = ROOT / "data" / "labels.json"
SHOTS = ROOT / "screenshots"
ONLINE = ROOT / "data" / "online-examples.npz"
READY = ROOT / "data" / "ready.npz"  # everything loaded and worked out already, so the overlay starts quickly
GREY = 139             # the usual colour behind items


def visible(seen):
    """Turns 16x16 "can you see this game pixel" into 24x24."""
    big = np.kron(seen, np.ones((3, 3))).reshape(SIZE, 2, SIZE, 2)
    return big.min((1, 3)).astype(np.float32)


def shrink(a):
    return (a[..., ::2, ::2, :] + a[..., 1::2, ::2, :] + a[..., ::2, 1::2, :] + a[..., 1::2, 1::2, :]) / 4


class Model:
    def __init__(self, online=True, ready=None):
        if ready:
            self.names = ready["names"].tolist()
            self.full, self.alpha, self.mask = ready["full"], ready["alpha"], ready["mask"]
            self._quick = (GREY,) * 3, [ready["quick0"], ready["quick1"], ready["quick2"]]
            return
        names, pictures = [], []
        for path in sorted(ICONS.glob("*/*.png")):
            names.append(path.stem)
            pictures.append(np.array(Image.open(path).convert("RGBA").resize((SIZE, SIZE), Image.BOX)))
        a = np.stack(pictures)
        solid = a[..., 3:] / np.float32(255)
        self.names = names
        self.full = (a[..., :3] * solid + (1 - solid) * GREY).round().astype(np.uint8)  # on a grey slot
        self.alpha = a[..., 3]
        self.mask = np.ones(self.alpha.shape, bool)
        self._quick = None
        if online and ONLINE.exists():  # real slots from the online dataset, see datasets.py
            with np.load(ONLINE) as d:
                self.learn(list(zip(d["pictures"], d["seen"], d["names"].tolist())))

    def save(self, path, **extra):
        quick = self._tables((GREY,) * 3)
        temp = path.with_suffix(".tmp.npz")
        np.savez(temp, names=np.array(self.names), full=self.full, alpha=self.alpha, mask=self.mask,
                 quick0=quick[0], quick1=quick[1], quick2=quick[2], **extra)
        temp.replace(path)

    def learn(self, examples):
        """examples: (picture, what you can see around the number, name) for each labelled slot"""
        if not examples:
            return
        self.full = np.concatenate([self.full, np.stack([e[0] for e in examples]).astype(np.uint8)])
        self.alpha = np.concatenate([self.alpha, np.full((len(examples), SIZE, SIZE), 255, np.uint8)])
        self.mask = np.concatenate([self.mask, np.stack([visible(e[1]) for e in examples]) > 0])
        self.names = self.names + [e[2] for e in examples]
        self._quick = None

    def picture_of(self, name):
        """The clearest picture it has of an item. Real screenshots come after the drawn ones, so they win ties."""
        i = max((i for i, n in enumerate(self.names) if n == name), key=lambda i: (self.mask[i].sum(), i))
        return Image.fromarray(self.full[i])

    def _on(self, rows, background):
        """Pictures as they'd look on this background."""
        see_through = 1 - self.alpha[rows][..., None] / np.float32(255)
        return self.full[rows] + see_through * (np.float32(background) - GREY)

    def _tables(self, background):
        """Half-size pictures, arranged so one slot can be compared with all of them in a few milliseconds."""
        if not self._quick or self._quick[0] != background:
            small = shrink(self._on(slice(None), background))
            mask = shrink(self.mask[..., None].astype(np.float32))
            n = len(small)
            self._quick = background, [(small * mask).reshape(n, -1), (small ** 2 * mask).sum(-1).reshape(n, -1), mask.reshape(n, -1)]
        return self._quick[1]

    def guess(self, picture, seen, background=(GREY,) * 3, top=5, video=False):
        """The closest items as (name, difference), best first. Lower is closer."""
        background = tuple(int(c) for c in background)
        pic, see = picture.astype(np.float32), visible(seen)

        # First pass: (a - b)^2 = a^2 - 2ab + b^2, with most of it worked out beforehand
        colour, squared, mask = self._tables(background)
        p, v = shrink(pic), shrink(see[..., None])
        rough = squared @ v.ravel() - 2 * (colour @ (p * v).ravel()) + mask @ ((p ** 2).sum(-1, keepdims=True) * v).ravel()
        rough /= np.maximum(mask @ v.ravel(), 1e-6)
        near = np.argpartition(rough, 120)[:120]

        # Second pass: compare the closest ones properly
        full = self._on(near, background)[:, 1:-1, 1:-1]
        if video:
            see = cv2.erode(see, np.ones((3, 3)))  # the number is blurred, so it spreads
        mm = (self.mask[near] * see)[:, 1:-1, 1:-1]
        size = mm.sum((1, 2))
        score = np.full(len(near), np.inf, np.float32)
        for dy in (-1, 0, 1):  # allow the slot to be cut out slightly off-centre
            for dx in (-1, 0, 1):
                d = np.abs(full - np.roll(pic, (dy, dx), (0, 1))[1:-1, 1:-1]).sum(-1) / 3
                score = np.minimum(score, (d * mm).sum((1, 2)) / size)
        # The more a number hides, the less there is to get wrong. Even that out
        score = score + 0.6 * (1 - self.mask[near].mean((1, 2)))
        best = {}
        for i in np.argsort(score):
            best.setdefault(self.names[near[i]], float(score[i]))
            if len(best) == top:
                break
        return list(best.items())


def too_close(guesses):
    """Other items that match nearly as well as the first guess, so it could be any of them."""
    limit = guesses[0][1] + max(CLOSE, guesses[0][1] * 0.1)
    return [name for name, difference in guesses[1:] if difference < limit]


def look(image, slot, video=False, where=None):
    """What the model needs to know about a slot."""
    count, seen = vision.read_count(image, slot, video, where)
    if video:
        return vision.smooth_crop(image, slot, SIZE), count, seen
    if count == 1:
        seen = vision.hide_bar(image, slot, seen)
    return vision.crop(image, slot, SIZE), count, seen


def guess_in_video(brain, image, slot, seen, back):
    """Like guess. Some versions of the game draw blocks a little bigger, so it tries two sizes."""
    best = {}
    for zoom in (1, 1.05):
        edge = slot.size * (1 - zoom) / 2
        picture = vision.smooth_crop(image, vision.Slot(slot.x + edge, slot.y + edge, slot.size * zoom), SIZE)
        for name, difference in brain.guess(picture, seen, back, video=True):
            best[name] = min(difference, best.get(name, 1e9))
    return sorted(best.items(), key=lambda g: g[1])


def line_up(brain, image, slots, back):
    """Nudges the slots found in a video by parts of a pixel, to wherever the items match best."""
    full = [s for s in slots if not vision.is_empty(image, s)]
    some = [(s, look(image, s, video=True)[2]) for s in full[::max(1, len(full) // 8)][:8]]
    if not some:
        return slots

    def moved(s, x, y):
        return vision.Slot(s.x + x * s.size / 18, s.y + y * s.size / 18, s.size)

    def difference(at):
        return np.mean([brain.guess(vision.smooth_crop(image, moved(s, *at), SIZE), seen, back, top=1, video=True)[0][1] for s, seen in some])
    best = min([(x, y) for x in (-0.3, 0, 0.3) for y in (-0.3, 0, 0.3)], key=difference)
    return [moved(s, *best) for s in slots]


def background(image, slots):
    """The colour behind the items, from the corners of every slot."""
    corners = [vision.crop(image, s, 16)[y, x] for s in slots for y, x in ((0, 0), (0, 15))]
    return np.median(corners, axis=0) if corners else np.array([139, 139, 139])


# ---------- labels ----------

def load_labels():
    return json.loads(LABELS.read_text("utf-8")) if LABELS.exists() else {}


def save_labels(labels):
    LABELS.parent.mkdir(exist_ok=True)
    temp = LABELS.with_suffix(".tmp")
    temp.write_text(json.dumps(labels, indent=1, ensure_ascii=False), "utf-8")
    temp.replace(LABELS)


def examples(labels, use):
    """Every labelled slot in the screenshots used for "train" or "test"."""
    out = []
    for name, entry in labels.items():
        if entry["use"] != use or not (SHOTS / name).exists():
            continue
        image = vision.load(SHOTS / name)
        slots = [vision.Slot(s["x"], s["y"], s["size"]) for s in entry["slots"]]
        back = background(image, slots)
        for info, slot in zip(entry["slots"], slots):
            if info.get("item"):
                picture, count, seen = look(image, slot)
                out.append({"picture": picture, "seen": seen, "item": info["item"], "read": count,
                            "count": info["count"], "back": back, "from": name})
    return out


def trained():
    """The model with everything you've marked for training. Kept in data/ready.npz until something changes."""
    here = Path(__file__).parent
    files = [LABELS, ONLINE, ICONS / "digits.png", here / "model.py", here / "vision.py", here / "gamefiles.py"]
    state = json.dumps([p.exists() and [p.stat().st_mtime_ns, p.stat().st_size] for p in files])
    try:
        with np.load(READY) as saved:
            if str(saved["state"]) == state:
                return Model(ready=saved)
    except (OSError, KeyError, ValueError):
        pass  # not made yet, or damaged, so make it again
    model = Model()
    model.learn([(e["picture"], e["seen"], e["item"]) for e in examples(load_labels(), "train")])
    try:
        READY.parent.mkdir(exist_ok=True)
        model.save(READY, state=np.array(state))
    except OSError:
        pass  # only costs time
    return model


# ---------- testing ----------

def test(model, tests):
    """Returns the score as text, and the ones it got wrong."""
    wrong, items, counts = [], 0, 0
    for e in tests:
        guess, _ = model.guess(e["picture"], e["seen"], e["back"], top=1)[0]
        items += guess == e["item"]
        counts += e["read"] == e["count"]
        if guess != e["item"] or e["read"] != e["count"]:
            wrong.append(f"It said {e['read']} x {guess}, you said {e['count']} x {e['item']}")
    n = len(tests)
    return f"items {items}/{n} ({items / n:.0%}), numbers {counts}/{n} ({counts / n:.0%})", wrong


def report(labels):
    """Trains, tests, and says how it went."""
    train, tests = examples(labels, "train"), examples(labels, "test")
    text = f"Labelled so far: {len(train)} items for training, {len(tests)} for testing"
    if not tests:
        return text + "\nEvery fourth screenshot is kept for testing, so add a few more to see a score."
    model = Model()
    before, _ = test(model, tests)
    model.learn([(e["picture"], e["seen"], e["item"]) for e in train])
    after, wrong = test(model, tests)
    text += f"\n\nBefore training: {before}\nAfter training: {after}"
    if wrong:
        text += "\n\nStill wrong:\n" + "\n".join(wrong[:12])
        if len(wrong) > 12:
            text += f"\nand {len(wrong) - 12} more"
    return text
