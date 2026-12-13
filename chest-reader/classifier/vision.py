"""Finds the inventory slots in a screenshot and reads the little stack numbers."""
from collections import Counter
from dataclasses import dataclass

import cv2
import numpy as np
from PIL import Image

from .gamefiles import ICONS

# Every slot is 18x18 game pixels: a dark edge (55) top and left, a white edge bottom and right,
# grey (139) inside. The game draws each game pixel as a 1x1, 2x2, 3x3... square on screen.
DARK, GREY, WHITE = 55, 139, 255
WHOLE = [1, 2, 3, 4, 5, 6, 7, 8]
BETWEEN = [1.25, 1.5, 1.75, 2.25, 2.5, 2.75, 3.25, 3.5, 3.75, 4.5, 5.5]  # resized screenshots


@dataclass
class Slot:
    x: float     # top left corner in the screenshot
    y: float
    size: float  # width in screen pixels


def load(path_or_image):
    im = path_or_image if isinstance(path_or_image, Image.Image) else Image.open(path_or_image)
    return np.array(im.convert("RGB"))


# ---------- finding slots ----------

def frame(scale):
    """A picture of an empty slot's edge, and which parts of it to compare."""
    n = round(18 * scale)
    edge = max(1, round(scale))
    pic, mask = np.full((n, n), GREY, np.float32), np.zeros((n, n), np.float32)
    pic[:edge], pic[:, :edge], pic[-edge:], pic[:, -edge:] = DARK, DARK, WHITE, WHITE
    mask[:edge, :-edge] = mask[:-edge, :edge] = 1
    mask[-edge:, edge:n // 3] = mask[edge:n // 3, -edge:] = 1  # the number covers the rest of these
    return pic, mask


def matches(grey, scale, limit):
    pic, mask = frame(scale)
    n = len(pic)
    if n > min(grey.shape):
        return []
    diff = cv2.matchTemplate(grey, pic, cv2.TM_SQDIFF, mask=mask) / mask.sum()
    diff = np.nan_to_num(diff, nan=1e9, posinf=1e9)
    found = []
    while len(found) < 400:
        y, x = np.unravel_index(diff.argmin(), diff.shape)
        if diff[y, x] > limit ** 2:
            break
        found.append(Slot(float(x), float(y), 18 * scale))
        r = n // 2
        diff[max(0, y - r):y + r + 1, max(0, x - r):x + r + 1] = 1e9
    return found


def find_slots(image):
    """All slots, sorted in reading order within each block of touching slots."""
    grey = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY).astype(np.float32)
    best = max((matches(grey, s, 18) for s in WHOLE), key=len)
    if len(best) < 4:
        best = max([best] + [matches(grey, s, 45) for s in BETWEEN], key=len)
    return [s for group in blocks_of(best) for s in group] if len(best) >= 2 else best


def video_frame():
    """A slot's edge at 2 screen pixels per game pixel, a little soft, and which parts of it to compare."""
    pic, mask = np.full((36, 36), GREY, np.float32), np.zeros((36, 36), np.float32)
    pic[:2], pic[:, :2], pic[-2:], pic[:, -2:] = DARK / 2, DARK / 2, WHITE, WHITE
    mask[:4, 1:-2] = mask[1:-2, :4] = 1
    mask[-4:, 4:14] = mask[4:14, -4:] = 1
    return cv2.GaussianBlur(pic, (0, 0), 0.8, borderType=cv2.BORDER_REPLICATE), mask


def find_video_slots(image):
    """Finds a chest in a paused video, where it can be any size, blurred and too bright or dark.

    Looks for the pattern of a slot's edge rather than its exact colours, at every size. One slot
    could be a coincidence, so it only counts if they line up in a grid 9 wide."""
    grey = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)
    (pic, mask), best = video_frame(), (0, 0, [])
    for scale in np.geomspace(1.15, 8, 66):
        shrink = 2 / scale  # change the size of the screenshot, so the pattern never has to
        small = cv2.resize(grey, None, fx=shrink, fy=shrink, interpolation=cv2.INTER_AREA if shrink < 1 else cv2.INTER_LINEAR).astype(np.float32)
        if min(small.shape) < 37 or small.shape[1] < 300:
            continue
        like = np.nan_to_num(cv2.matchTemplate(small, pic, cv2.TM_CCOEFF_NORMED, mask=mask), nan=0, posinf=0, neginf=0)
        like[like > 1.01] = 0
        found, score = [], {}
        while len(found) < 150:
            y, x = np.unravel_index(like.argmax(), like.shape)
            if like[y, x] < 0.7:
                break
            found.append(Slot(x / shrink, y / shrink, 18 * scale))
            score[found[-1].x, found[-1].y] = like[y, x]
            like[max(0, y - 16):y + 17, max(0, x - 16):x + 17] = 0
        for group in blocks_of(found):
            if len(group) >= 7:
                total = sum(score[s.x, s.y] for s in group)
                if total > best[0]:
                    best = (total, scale, group)
    group = best[2]
    if not group:
        return []
    size = group[0].size
    across = np.array([round((s.x - group[0].x) / size) for s in group])
    down = np.array([round((s.y - group[0].y) / size) for s in group])
    across, down = across - across.min(), down - down.min()
    if across.max() != 8 or len(set(across.tolist())) < 7:
        return []
    # Every slot helps work out exactly where the grid is, then any that were missed get filled in
    step, x0 = np.polyfit(across, [s.x for s in group], 1)
    if down.max():
        step_down, y0 = np.polyfit(down, [s.y for s in group], 1)
    else:
        step_down, y0 = step, float(np.mean([s.y for s in group]))
    lean = 0.18 * step / 18  # it comes out this far right and down, measured on 40 chests
    return [Slot(x0 + c * step - lean, y0 + r * step_down - lean, (step + step_down) / 2) for r in range(down.max() + 1) for c in range(9)]


def game_brightness(image, background):
    """Videos are often brighter than the game. Uses the grey behind the items to put that right."""
    return np.clip(image * (GREY / np.maximum(np.float32(background), 40)), 0, 255).astype(np.uint8)


def blocks_of(slots):
    """Groups slots that touch, so a chest, your inventory and the hotbar are separate blocks."""
    left, groups = list(slots), []
    while left:
        group, todo = [], [left.pop()]
        while todo:
            a = todo.pop()
            group.append(a)
            for b in left[:]:
                dx, dy, near = abs(a.x - b.x), abs(a.y - b.y), a.size * 0.15
                if (abs(dx - a.size) < near and dy < near) or (abs(dy - a.size) < near and dx < near):
                    left.remove(b)
                    todo.append(b)
        groups.append(sorted(group, key=lambda s: (round(s.y / s.size), s.x)))
    return sorted(groups, key=lambda g: (g[0].y, g[0].x))


def storage_only(slots):
    """Chests and inventories are 9 wide. Leaves out armour, crafting and the recipe book."""
    wide = [g for g in blocks_of(slots) if len({round(s.x / s.size * 4) for s in g}) == 9]
    return [s for g in wide for s in g] if wide else list(slots)


def tidy(slots):
    """Are these full rows of 9 at one of the game's own sizes?"""
    if not slots or len(slots) % 9:
        return False
    scale = slots[0].size / 18
    return abs(scale - round(scale)) < 0.02 and any(len({round(s.x / s.size * 4) for s in g}) == 9 for g in blocks_of(slots))


def grid_from_box(x0, y0, x1, y1, columns, rows):
    """Slots for a box drawn by hand, for when they can't be found automatically."""
    w, h = (x1 - x0) / columns, (y1 - y0) / rows
    return [Slot(x0 + c * w, y0 + r * h, (w + h) / 2) for r in range(rows) for c in range(columns)]


def crop(image, slot, size, margin=0.0):
    """The slot's inside (16x16 game pixels), resized. margin is in game pixels."""
    unit = slot.size / 18
    x0, y0 = slot.x + (1 - margin) * unit, slot.y + (1 - margin) * unit
    side = (16 + 2 * margin) * unit
    m = np.float32([[side / size, 0, x0 + side / size / 2 - 0.5], [0, side / size, y0 + side / size / 2 - 0.5]])
    if side > size:  # shrink properly rather than skipping pixels
        a, b, c, d = round(x0), round(y0), round(x0 + side), round(y0 + side)
        part = image[max(0, b):max(0, d), max(0, a):max(0, c)]
        if part.size:
            h, w = image.shape[:2]
            if a < 0 or b < 0 or c > w or d > h:  # a tight snip can cut through the edge of a slot
                part = cv2.copyMakeBorder(part, max(0, -b), max(0, d - h), max(0, -a), max(0, c - w), cv2.BORDER_REPLICATE)
            return cv2.resize(part, (size, size), interpolation=cv2.INTER_AREA)
    return cv2.warpAffine(image, m, (size, size), flags=cv2.INTER_NEAREST | cv2.WARP_INVERSE_MAP,
                          borderMode=cv2.BORDER_REPLICATE)


def smooth_crop(image, slot, size, margin=0.0):
    """Like crop, but exact to a fraction of a pixel. Videos have no sharp edges to keep."""
    unit, big = slot.size / 18, size * 4
    step, start = (16 + 2 * margin) * unit / big, (1 - margin) * unit
    m = np.float32([[step, 0, slot.x + start + step / 2 - 0.5], [0, step, slot.y + start + step / 2 - 0.5]])
    part = cv2.warpAffine(image, m, (big, big), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
    return cv2.resize(part, (size, size), interpolation=cv2.INTER_AREA)


def is_empty(image, slot):
    inside = crop(image, slot, 16)[1:-1, 1:-1].astype(int)
    common = np.median(inside.reshape(-1, 3), axis=0)
    return (np.abs(inside - common).max(-1) > 12).mean() < 0.02


# ---------- reading the number ----------

_digits = None


def digit_shapes():
    global _digits
    if _digits is None:
        sheet = np.array(Image.open(ICONS / "digits.png").convert("RGBA"))[..., 3] > 127
        _digits = [sheet[:, d * 5:d * 5 + 5] for d in range(10)]
    return _digits


def number_in_video(image, slot, where=None):
    """(digits, top, right) for a slot in a video. where is the (top, right) other slots have theirs at."""
    unit, views = slot.size / 18, []
    for dx in (-0.3, 0, 0.3, 0.6, 0.9) if where else (-0.3, 0, 0.3):
        for dy in (-0.3, 0, 0.3):
            views.append(smooth_crop(image, Slot(slot.x + dx * unit, slot.y + dy * unit, slot.size), 22, margin=3).astype(float))
    if not where:
        return max((search(v, *limits, 0.72, ranked=True) for v in views for limits in ((190, 110), (165, 140))), key=lambda r: r[0])[1:]

    # Videos can stretch each digit by a different amount, so they line up separately
    top, right = where
    parts = [contrast(v, *limits) for v in views for limits in ((190, 110), (165, 140))]

    def best(x, digits):
        return max((digit_score(white, dark, digit_shapes()[d], x, top), d) for white, dark in parts for d in digits)
    score, last = best(right - 5, range(10))
    if score < 0.6:
        return "", 0, 0
    score, first = best(right - 11, range(1, 7))
    # Stacks of one have no number, so a 0 or 1 at the end always has another digit before it
    if score > (0.5 if last < 2 else 0.75) and first * 10 + last <= 64:
        return f"{first}{last}", top, right
    return (str(last), top, right) if last > 1 else ("", 0, 0)


def number_place(image, slots):
    """Numbers sit in the same place in every slot, so where most of them are rules out the false ones."""
    found = [number_in_video(image, s) for s in slots if not is_empty(image, s)]
    places = Counter((top, right) for text, top, right in found if len(text) == 2) or Counter((top, right) for text, top, right in found if text)
    return places.most_common(1)[0][0] if places else None


def read_count(image, slot, video=False, where=None):
    """Returns (count, what you can see). No number on a slot means there's one item.

    What you can see is 16x16, one per game pixel: False where the number or its shadow is."""
    if video:
        text, top, right = number_in_video(image, slot, where)
        return int(text or 1), around(text, top - 3, right - 3)
    m, n = 3, 22  # one value per game pixel, with 3 spare around the edge as the number hangs over it
    pixels = crop(image, slot, n, margin=m).astype(float)
    scale = slot.size / 18
    sharp = abs(scale - round(scale)) < 0.02
    # Sharp screenshots have pure white digits with a dark shadow. Resized ones are blurred, so allow more
    result = search(pixels, 215, 105, 0.88)
    if len(result[0]) < 2:
        looser = search(pixels, 180, 125, 0.86) if sharp else search(pixels, 150, 135, 0.72)
        if len(looser[0]) > len(result[0]):
            result = looser
    text, top, right = result
    return int(text or 1), around(text, top - m, right - m)


def hide_bar(image, slot, seen):
    """Tools that have been used have a durability bar. It isn't part of the item, so ignore it."""
    inside = crop(image, slot, 16).astype(int)
    bar, under = inside[13, 2:15], inside[14, 2:15]
    coloured = (bar[:, 2] < 40) & (bar.max(-1) > 100)  # green, yellow or red
    if coloured[0] and (coloured | (bar.max(-1) < 70)).all() and np.median(under.max(-1)) < 90:
        seen = seen.copy()
        seen[13:15, 2:15] = False
    return seen


def around(text, top=9, right=16):
    """The part of a slot a number leaves uncovered. The defaults are where Java puts it."""
    seen = np.ones((24, 24), bool)  # with 4 spare around the edge
    for i, d in enumerate(reversed(text)):
        shape = digit_shapes()[int(d)]
        x, y = right - 5 - 6 * i + 4, top + 4
        for shift in (0, 1):  # the digit, then its shadow
            part = seen[y + shift:y + shift + 7, x + shift:x + shift + 5]
            part &= ~shape[:part.shape[0], :part.shape[1]]
    return seen[4:20, 4:20]


def contrast(pixels, white_from, dark_to):
    """How white and how dark each game pixel is, from 0 to 1."""
    return np.clip((pixels.min(-1) - white_from + 30) / 30, 0, 1), np.clip((dark_to + 30 - pixels.max(-1)) / 30, 0, 1)


def search(pixels, white_from, dark_to, enough, ranked=False):
    white, dark = contrast(pixels, white_from, dark_to)
    best, m = (0.0, "", 0, 0), 3
    for top in range(m + 7, m + 12):
        for right in range(m + 14, m + 18):  # column just after the last digit
            total, text, x = [], "", right
            while x - 5 >= 0 and len(text) < 2:
                score, digit = max((digit_score(white, dark, shape, x - 5, top), d)
                                   for d, shape in enumerate(digit_shapes()))
                if score < enough:
                    break
                total.append(score)
                text = str(digit) + text
                x -= 6
            if text and text[0] != "0" and 1 < int(text) <= 64:
                rank = np.mean(total) + 0.1 * len(text)
                if rank > best[0]:
                    best = (rank, text, top, right)
    return best if ranked else best[1:]


def digit_score(white, dark, shape, x, y):
    """How well a digit fits here: white where it is, dark in its shadow, and no extra white."""
    h, w = shape.shape
    if y + h + 1 > white.shape[0] or x + w + 1 > white.shape[1]:
        return 0
    digit = np.zeros((h + 1, w + 1), bool)
    digit[:h, :w] = shape
    shadow = np.zeros_like(digit)
    shadow[1:, 1:] = shape
    shadow &= ~digit
    here_white, here_dark = white[y:y + h + 1, x:x + w + 1], dark[y:y + h + 1, x:x + w + 1]
    return min(here_white[digit].mean(), 0.06 + here_dark[shadow].mean()) - 0.15 * here_white[~digit].mean()
