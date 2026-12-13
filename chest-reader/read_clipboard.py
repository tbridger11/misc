"""Reads the inventory screenshot or written list you just copied, and sends it to the Farm List overlay.

The overlay's upload button runs this. Run it yourself with no options to just print the list.
    --skin <folder>   (the overlay fills this in, then waits for scan.txt to appear there)
"""
import argparse
import os
import subprocess
from pathlib import Path


class Problem(Exception):
    """Something to tell the user, short enough to fit on the overlay."""


def from_clipboard():
    from PIL import Image, ImageGrab
    found = ImageGrab.grabclipboard()
    if isinstance(found, list):  # a file was copied rather than a picture
        found = next((Image.open(f) for f in found if Path(f).suffix.lower() in {".png", ".jpg", ".jpeg", ".webp", ".bmp"}), None)
    return found


def copied_text():
    import tkinter
    window = tkinter.Tk()
    window.withdraw()
    try:
        return window.clipboard_get()
    except tkinter.TclError:  # nothing copied, or not text
        return ""
    finally:
        window.destroy()


def read_copied():
    picture = from_clipboard()
    if picture is not None:
        return read(picture)
    text = copied_text()
    if not text.strip():
        raise Problem("copy it first")
    from classifier import textlist
    found = textlist.read(text)
    if not found:
        raise Problem("no items")
    return found


def written(image):
    """A list written in the picture, such as "20 Beds" on screen in a video."""
    from classifier import textpicture
    try:
        return textpicture.read(image)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError):  # this PC has no text reader
        return {}


def read(picture):
    """Returns {item: count} with the same item in several slots added together."""
    from classifier import gamefiles, model, vision
    if not (gamefiles.ICONS / "digits.png").exists():
        raise Problem("run it first")  # run.py copies the item pictures
    image = vision.load(picture)
    slots, video = vision.storage_only(vision.find_slots(image)), False
    if not vision.tidy(slots):  # not straight from the game, so it might be a paused video
        found = vision.find_video_slots(image)
        if found and len(found) >= len(slots):
            slots, video = found, True
            image = vision.game_brightness(image, model.background(image, slots))
    if not slots:
        found = written(image)
        if not found:
            raise Problem("no items")
        return found
    brain, back, totals, unsure = model.trained(), model.background(image, slots), {}, set()
    if video:
        slots = model.line_up(brain, image, slots, back)
        where = vision.number_place(image, slots)
    for slot in slots:
        if vision.is_empty(image, slot):
            continue
        if video:
            picture, count, seen = model.look(image, slot, True, where)
            guesses = model.guess_in_video(brain, image, slot, seen, back)
        else:
            picture, count, seen = model.look(image, slot)
            guesses = brain.guess(picture, seen, back)
        name, difference = guesses[0]
        if difference > (model.VIDEO_UNSURE if video else model.UNSURE) or model.too_close(guesses):
            unsure.add(name)
        totals[name] = totals.get(name, 0) + count
    if len(unsure) * 2 >= len(totals):  # nothing, or mostly guesses, so those may not be slots at all
        found = written(image)
        if found:
            return found
    if not totals:
        raise Problem("it's empty")
    if len(unsure) == len(totals) and max(map(len, vision.blocks_of(slots))) < 3:
        raise Problem("no items")  # a few things that look a bit like slots, but aren't
    return {name + "?" * (name in unsure): count for name, count in sorted(totals.items(), key=lambda kv: -kv[1])}


def main():
    ask = argparse.ArgumentParser()
    ask.add_argument("--skin")
    args = ask.parse_args()
    try:
        lines = ["ok"] + [f"{count}\t{name}" for name, count in read_copied().items()]
    except Problem as e:
        lines = [str(e)]
    except Exception as e:
        if not args.skin:
            raise
        log = Path(__file__).with_name("data") / "last-error.txt"
        log.parent.mkdir(exist_ok=True)
        log.write_text(repr(e), "utf-8")
        lines = ["read error"]

    if not args.skin:
        print("\n".join(lines))
        return
    # Written under another name first, so the overlay never sees half a list
    part = Path(args.skin, "scan.part")
    part.write_text("\n".join(lines) + "\n", "cp1252", errors="replace")
    os.replace(part, Path(args.skin, "scan.txt"))


if __name__ == "__main__":
    main()
