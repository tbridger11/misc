"""The window you paste screenshots into. It shows each item it found, with its best guess, for you to
confirm or correct, then shows how well it does on the screenshots kept back for testing."""
import hashlib
import tkinter as tk
from pathlib import Path
from tkinter import messagebox, simpledialog

from PIL import Image, ImageGrab, ImageTk

from . import vision
from .gamefiles import ICONS
from .model import SHOTS, UNSURE, background, look, report, save_labels, too_close

PICTURES = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}

BACK, PANEL, TEXT, DIM, BLUE = "#202124", "#303134", "#e8eaed", "#9aa0a6", "#8ab4f8"
FONT = ("Segoe UI", 11)


class Labeller:
    def __init__(self, model, labels):
        self.model, self.labels = model, labels
        self.icons = {p.stem: p for p in ICONS.glob("*/*.png")}
        self.stopped = False
        self.active = False  # is there an item waiting for an answer?
        self.todo, self.message = [], ""
        self.root = tk.Tk()
        self.root.title("Minecraft inventory classifier")
        self.root.configure(bg=BACK)
        self.root.geometry("1180x800")
        self.root.protocol("WM_DELETE_WINDOW", self.stop)

        side = tk.Frame(self.root, bg=PANEL, width=330)
        side.pack(side="right", fill="y")
        side.pack_propagate(False)
        self.canvas = tk.Canvas(self.root, bg=BACK, highlightthickness=0)
        self.canvas.pack(side="left", fill="both", expand=True)

        self.button(side, "Paste a screenshot  (Ctrl + V)", self.paste)
        self.where = tk.Label(side, bg=PANEL, fg=DIM, font=("Segoe UI", 10), wraplength=300, justify="left")
        self.where.pack(anchor="w", padx=16, pady=(14, 6))
        self.big = tk.Label(side, bg=PANEL)
        self.big.pack(pady=4)
        tk.Label(side, text="What is it? (click a guess or type)", bg=PANEL, fg=TEXT, font=FONT).pack(anchor="w", padx=16, pady=(8, 2))
        self.item = tk.StringVar()
        self.entry = tk.Entry(side, textvariable=self.item, font=("Segoe UI", 13), bg=BACK, fg=TEXT, insertbackground=TEXT, relief="flat")
        self.entry.pack(fill="x", padx=16, ipady=5)
        self.list = tk.Listbox(side, height=5, font=FONT, bg=BACK, fg=TEXT, selectbackground=BLUE, selectforeground=BACK,
                               relief="flat", highlightthickness=0, activestyle="none", exportselection=False)
        self.list.pack(fill="x", padx=16, pady=(4, 8))
        row = tk.Frame(side, bg=PANEL)
        row.pack(anchor="w", padx=16)
        tk.Label(row, text="How many?", bg=PANEL, fg=TEXT, font=FONT).pack(side="left")
        self.count = tk.StringVar()
        self.count_box = tk.Entry(row, textvariable=self.count, width=5, font=("Segoe UI", 13), bg=BACK, fg=TEXT,
                                  insertbackground=TEXT, relief="flat", justify="center")
        self.count_box.pack(side="left", padx=10, ipady=3)
        self.note = tk.Label(side, bg=PANEL, fg="#fdd663", font=("Segoe UI", 10), wraplength=300, justify="left")
        self.note.pack(anchor="w", padx=16, pady=6)
        self.alike = tk.Frame(side, bg=PANEL)
        self.alike.pack(anchor="w", padx=14)
        self.button(side, "Correct, next  (Enter)", self.confirm, BLUE, BACK)
        self.button(side, "Not an item, skip  (Esc)", self.skip)
        self.button(side, "Go back  (Page Up)", self.back)
        self.testing = tk.BooleanVar()
        tk.Checkbutton(side, text="Keep this screenshot for testing", variable=self.testing, command=self.set_use, bg=PANEL, fg=TEXT,
                       selectcolor=BACK, activebackground=PANEL, activeforeground=TEXT, font=("Segoe UI", 10)).pack(side="bottom", anchor="w", padx=12, pady=(2, 6), before=side.winfo_children()[0])

        self.root.bind("<Return>", lambda e: self.confirm())
        self.root.bind("<Escape>", lambda e: self.skip())
        self.root.bind("<Prior>", lambda e: self.back())
        self.root.bind("<Down>", lambda e: self.move(1))
        self.root.bind("<Up>", lambda e: self.move(-1))
        self.root.bind("<Control-v>", self.paste)
        self.root.bind("<Control-V>", self.paste)
        self.entry.bind("<KeyRelease>", self.typed)
        self.list.bind("<<ListboxSelect>>", self.picked)
        self.canvas.bind("<Configure>", lambda e: self.draw())
        self.image = None

    def button(self, parent, text, command, bg="#3c4043", fg=TEXT):
        tk.Button(parent, text=text, command=command, bg=bg, fg=fg, font=FONT, relief="flat", cursor="hand2",
                  activebackground=bg, activeforeground=fg).pack(fill="x", padx=16, pady=3, ipady=3)

    # ---------- the main loop ----------

    def run(self, todo):
        """Labels each screenshot, then waits for more to be pasted until the window is closed."""
        self.todo = list(todo)
        while not self.stopped:
            if self.todo:
                self.label(self.todo.pop(0))
                continue
            self.image, self.slots = None, []
            self.where.config(text="")
            self.big.config(image="")
            self.item.set("")
            self.count.set("")
            self.fill([])
            self.say("")
            self.compare([])
            self.message = "Testing..."
            self.draw()
            self.root.update()
            if self.stopped:
                break
            self.message = report(self.labels)
            self.draw()
            self.wake = tk.BooleanVar()
            if not self.todo:
                self.root.wait_variable(self.wake)

    def paste(self, event=None):
        """Adds the copied picture, or copied picture files, to the screenshots folder and the queue."""
        found = ImageGrab.grabclipboard()
        if isinstance(found, list):
            found = [Image.open(f) for f in found if Path(f).suffix.lower() in PICTURES]
        elif found is not None:
            found = [found]
        if not found:
            if event and event.widget is self.entry:
                return  # just text being pasted into the name box
            return self.say("There's no picture copied. Press Win + Shift + S to snip one.")
        added = 0
        for picture in found:
            picture = picture.convert("RGB")
            name = f"pasted-{hashlib.md5(picture.tobytes()).hexdigest()[:10]}.png"
            if (SHOTS / name).exists():  # the same picture always gets the same name
                continue
            picture.save(SHOTS / name)
            self.todo.append(name)
            added += 1
        if not added:
            return self.say("You've already added that one.")
        self.say(f"Added. {len(self.todo)} waiting." if self.active else "")
        if hasattr(self, "wake"):
            self.wake.set(True)

    # ---------- one screenshot ----------

    def label(self, name):
        """Returns False if the window was closed part way. What you've done so far is kept."""
        self.name = name
        self.image = vision.load(SHOTS / name)
        entry = self.labels.get(name)
        if not entry:
            slots = vision.storage_only(vision.find_slots(self.image)) or self.draw_grid()
            if self.stopped:
                return False
            slots = [s for s in slots if not vision.is_empty(self.image, s)]
            # Every fourth screenshot is kept back, so it's tested on ones it hasn't learned from
            use = "test" if len(self.labels) % 4 == 3 else "train"
            entry = self.labels[name] = {"use": use, "done": False, "slots": [vars(s).copy() for s in slots]}
        self.info = entry
        self.slots = [vision.Slot(s["x"], s["y"], s["size"]) for s in entry["slots"]]
        self.backdrop = background(self.image, self.slots)
        self.testing.set(entry["use"] == "test")
        self.at = next((i for i, s in enumerate(entry["slots"]) if "item" not in s), 0)
        if self.slots:
            self.finished = tk.BooleanVar()
            self.active = True
            self.show()
            self.root.wait_variable(self.finished)
            self.active = False
        if self.stopped:
            return False
        entry["done"] = True
        save_labels(self.labels)
        return True

    def show(self):
        slot, done = self.slots[self.at], self.info["slots"][self.at]
        self.picture, read, self.seen = look(self.image, slot)
        self.guesses = self.model.guess(self.picture, self.seen, self.backdrop, top=6)
        self.where.config(text=f"{self.name}\nItem {self.at + 1} of {len(self.slots)}")
        zoom = Image.fromarray(vision.crop(self.image, slot, 160, margin=1))
        self.big.image = ImageTk.PhotoImage(zoom)
        self.big.config(image=self.big.image)
        self.item.set(done.get("item") or self.guesses[0][0])
        self.count.set(str(done.get("count") or read))
        self.fill([g[0] for g in self.guesses])
        alike = [] if done.get("item") else too_close(self.guesses)
        self.say("Not sure about this one, so check it." if self.guesses[0][1] > UNSURE else
                 "These look nearly the same, so check which it is:" if alike else "")
        self.compare([self.guesses[0][0], *alike][:4] if alike else [])
        self.sure_about = None
        self.draw()
        self.entry.focus_set()
        self.entry.select_range(0, "end")

    def compare(self, names):
        """Pictures of look-alikes side by side. Click one to choose it."""
        for old in self.alike.winfo_children():
            old.destroy()
        for name in names:
            picture = self.model.picture_of(name).resize((62, 62), Image.NEAREST)
            b = tk.Button(self.alike, text=name, compound="top", wraplength=68, bg=BACK, fg=TEXT, font=("Segoe UI", 8), relief="flat",
                          cursor="hand2", width=70, command=lambda n=name: self.item.set(n))
            b.image = ImageTk.PhotoImage(picture)
            b.config(image=b.image)
            b.pack(side="left", padx=2, anchor="n")

    def draw(self):
        c = self.canvas
        c.delete("all")
        if c.winfo_width() < 10:
            return
        if self.image is None:
            middle = c.winfo_width() / 2
            c.create_text(middle, 120, text="Press Ctrl + V to add a screenshot", fill=TEXT, font=("Segoe UI", 20))
            c.create_text(middle, 160, text="Snip a chest or inventory with Win + Shift + S first", fill=DIM, font=FONT)
            c.create_text(middle, 220, text=self.message, fill=TEXT, font=FONT, anchor="n", width=c.winfo_width() - 80)
            return
        h, w = self.image.shape[:2]
        self.zoom = min((c.winfo_width() - 20) / w, (c.winfo_height() - 20) / h, 3)
        size = (max(1, int(w * self.zoom)), max(1, int(h * self.zoom)))
        c.image = ImageTk.PhotoImage(Image.fromarray(self.image).resize(size))
        c.create_image(10, 10, anchor="nw", image=c.image)
        for i, s in enumerate(getattr(self, "slots", [])):
            state = self.info["slots"][i]
            colour = BLUE if i == self.at else "#81c995" if state.get("item") else "#5f6368" if "item" in state else ""
            if colour:
                x, y, n = 10 + s.x * self.zoom, 10 + s.y * self.zoom, s.size * self.zoom
                c.create_rectangle(x, y, x + n, y + n, outline=colour, width=4 if i == self.at else 2)

    # ---------- answering ----------

    def say(self, text):
        self.note.config(text=text)

    def fill(self, names):
        self.list.delete(0, "end")
        for n in names:
            self.list.insert("end", n)

    def known(self):
        return sorted(set(self.icons) | set(self.model.names))

    def typed(self, event):
        if not self.active or event.keysym in ("Up", "Down", "Return", "Escape", "Prior", "Tab"):
            return
        text = self.item.get().lower().strip()
        if not text:
            return self.fill([g[0] for g in self.guesses])
        hits = [n for n in self.known() if all(w in n.lower() for w in text.split())]
        self.fill(sorted(hits, key=lambda n: (n.lower() != text, not n.lower().startswith(text), len(n)))[:60])

    def picked(self, event=None):
        if self.list.curselection():
            self.item.set(self.list.get(self.list.curselection()[0]))

    def move(self, by):
        now = self.list.curselection()
        to = max(0, min(self.list.size() - 1, now[0] + by if now else 0))
        self.list.selection_clear(0, "end")
        self.list.selection_set(to)
        self.list.see(to)
        self.picked()

    def confirm(self):
        if not self.active:
            return
        text = self.item.get().strip()
        match = {n.lower(): n for n in self.known()}.get(text.lower())
        if not text:
            return self.say("Type a name, or press Esc to skip it.")
        if not self.count.get().strip().isdigit() or int(self.count.get()) < 1:
            return self.say("How many should be a number, like 1 or 64.")
        if not match and self.sure_about != text:
            self.sure_about = text
            return self.say(f'"{text}" isn\'t in the list. Press Enter again to add it, or pick one from the list.')
        name = match or text
        self.info["slots"][self.at].update(item=name, count=int(self.count.get()))
        if self.info["use"] == "train":
            self.model.learn([(self.picture, self.seen, name)])  # so it knows the next one straight away
        self.next()

    def skip(self):
        if not self.active:
            return
        self.info["slots"][self.at].update(item=None, count=None)
        self.next()

    def next(self):
        save_labels(self.labels)
        self.at += 1
        if self.at < len(self.slots):
            self.show()
        else:
            self.at = len(self.slots) - 1
            self.finished.set(True)

    def back(self):
        if self.active and self.at:
            self.at -= 1
            self.show()

    def set_use(self):
        if not self.active:
            return
        self.info["use"] = "test" if self.testing.get() else "train"
        save_labels(self.labels)

    def stop(self):
        self.stopped = True
        for name in ("finished", "drawn", "wake"):
            if hasattr(self, name):
                getattr(self, name).set(True)

    # ---------- drawing the grid by hand ----------

    def draw_grid(self):
        self.slots, self.drawn = [], tk.BooleanVar()
        self.where.config(text=self.name)
        self.draw()
        self.root.update()
        messagebox.showinfo("Couldn't find the slots", "I couldn't find the slots in this one.\n\nDrag a box around all the slots, "
                            "from the corner of the first one to the corner of the last one.", parent=self.root)
        start = {}

        def down(e):
            start.update(x=e.x, y=e.y)

        def drag(e):
            self.canvas.delete("box")
            self.canvas.create_rectangle(start["x"], start["y"], e.x, e.y, outline=BLUE, width=3, tags="box")

        def up(e):
            xs, ys = sorted((start["x"], e.x)), sorted((start["y"], e.y))
            if xs[1] - xs[0] < 20 or ys[1] - ys[0] < 20:
                return
            columns = simpledialog.askinteger("Slots across", "How many slots across?", initialvalue=9, minvalue=1, maxvalue=30, parent=self.root)
            rows = columns and simpledialog.askinteger("Slots down", "How many slots down?", initialvalue=3, minvalue=1, maxvalue=30, parent=self.root)
            if rows:
                box = [(v - 10) / self.zoom for v in (xs[0], ys[0], xs[1], ys[1])]
                self.slots = vision.grid_from_box(*box, columns, rows)
                self.drawn.set(True)

        for event, do in (("<ButtonPress-1>", down), ("<B1-Motion>", drag), ("<ButtonRelease-1>", up)):
            self.canvas.bind(event, do)
        self.root.wait_variable(self.drawn)
        for event in ("<ButtonPress-1>", "<B1-Motion>", "<ButtonRelease-1>"):
            self.canvas.unbind(event)
        return self.slots

    def close(self):
        self.root.destroy()
