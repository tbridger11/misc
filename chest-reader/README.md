# Chest Reader

A machine learning inventory classifier for Minecraft.

> **Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.**

Reads a Minecraft (Bedrock) inventory or chest screenshot, or a written list of materials, and works out what's in it, then sends the list to the [Farm List overlay](https://github.com/tbridger11/misc/tree/main/rainmeter/blocky-overlays).

<p align="center"><img src="https://raw.githubusercontent.com/tbridger11/misc/main/rainmeter/blocky-overlays/images/demo.gif" alt="Snipping a written materials list from an iron farm video, which fills in the farm list. The cog then changes the colour, and snipping an inventory ticks off what you've already got" width="720"></p>

<p align="center"><sub>The blocky world, inventory and item pictures are custom-made for this demo, so it doesn't use any of Mojang's artwork. The video, text reader and classifier panels are drawn to show what's happening, as it normally runs without a window.</sub></p>

## How it works

1. **Finds the slots.** It looks for the inventory grid in your screenshot and cuts out each slot.
2. **Reads the numbers.** It reads each stack count, then ignores those pixels so they don't confuse the next step.
3. **Classifies the item.** A nearest-neighbour classifier compares the slot with every example it has learned and picks the closest match. If two items are nearly tied, it adds a **?** instead of pretending to be sure.

The examples are pictures from your own copy of the game, real chest screenshots from an optional online dataset, and any slots you label yourself. It can learn an item from a single example, with no graphics card needed. In tests on ordinary Java Edition chests it had never seen, it named [99.8% of items correctly](#how-good-is-it) with the dataset added.

It can also read a list written on screen, using the text reader that's built into Windows.

Your screenshots stay on your computer.

## Why use it?

Minecraft farm tutorials on YouTube often show everything you need laid out in a chest. Normally you'd keep pausing the video to copy it all down, then try to remember what you've already got.

With Chest Reader:

1. Pause the video when it shows the chest, and snip it.
2. Click the green arrow on the Farm List overlay. Every item and amount becomes a list.
3. Tick things off or count them up as you collect them, without leaving the game. Or snip your own chest and it fills in what you've got.

If the video shows a written list instead, such as "20 Beds, 2 Chests", snip that. If it's in the description, copy the text. Then click the same arrow. Click **+** on an item to see what you need to craft it.

You can keep a separate list for each farm, up to 8. It works on chests in your own game too.

**For videos:**

- Any size of video works, but full screen at the highest quality gives the best results. Look-alike blocks are the most likely to come out wrong.
- Move the mouse away so the video controls don't cover anything. It can't read a line it can't see.
- Written lists can have more than one column. Each line needs an amount, such as `20 Beds`, `x5 Hoppers` or `2 Stacks of Glass`. Very fancy lettering might not work.
- Vague lines like "2 stacks of any of these" are left out, so add those yourself.
- Videos that use a texture pack don't work.
- Check the list against the video before you start collecting, especially anything with a **?**.

## Set it up

You need Windows, Minecraft Bedrock Edition and [Python 3.13](https://www.python.org/downloads/). Download this folder, open a terminal in it and run these one at a time:

```powershell
python -m venv .venv
.venv\Scripts\pip install -r requirements.txt
.venv\Scripts\python run.py
```

The first run copies the item pictures from your Minecraft install. After that, use the last command again, or open the folder in VS Code and press **F5**.

**Optional, but much more accurate on blocks:** run `.venv\Scripts\python -m classifier.datasets`. It downloads 665 MB of labelled Java chest screenshots from [Minecraft Inventory Capture](https://huggingface.co/datasets/MinhLe999/minecraft-inventory-capture) and picks examples from them.

## Train it

1. Run it, as above. A window opens.
2. Snip a chest or inventory with **Win + Shift + S**, then press **Ctrl + V** in the window. You can paste more at any time.
3. For each item, check the guess and press **Enter**, or type the right name first.

When you've done them all, it trains on your labels and shows its score. Every fourth screenshot is kept back for testing, and you can change that with the tick box in the window. Pasted screenshots are saved in the `screenshots` folder. Keep them there, as it trains from them each time.

You can close the window part way through. Your labels are saved, and Run carries on from there.

| Key | What it does |
| :-- | :-- |
| Ctrl + V | Add the copied screenshot |
| Enter | Save and go to the next item |
| Up / Down | Choose from the list |
| Esc | Skip, not an item |
| Page Up | Go back one |

## Use it with the overlay

1. The first time, right-click the Farm List, choose **Edit skin** and set `Reader=` to this folder's full path. Save, then right-click and choose **Refresh skin**.
2. Open the chest or inventory, press **Win + Shift + S** and snip it.
3. Click the green arrow on the Farm List overlay.

You can also copy text, such as `64 hoppers, 2 stacks of glass`. It skips lines it doesn't recognise, so check nothing's missing.

If the farm already has a list, it asks what to do:

| Choice | What it does |
| :-- | :-- |
| i have these | Sets how many you've got of each thing on your list |
| i have more | Adds to how many you've got, such as from a second chest |
| add to list | Adds these to what you need |
| replace list | Swaps your list for these |

Change your mind with **undo**, which shows for a few seconds afterwards. A **?** after a name means it wasn't sure, or another item looks nearly the same.

## How good is it?

Tested on real Java Edition chests from the online dataset that it never learned from:

| | Ordinary chests | Chests full of look-alike blocks |
| :-- | :-- | :-- |
| Item pictures from the game only | 82% | 84% |
| With real examples as well | 99.8% | 99.3% |

Finding the slots and reading the numbers was right every time across 140 screenshots.

Videos are harder. I took 40 more test chests, mostly look-alike blocks, then resized, brightened and compressed them like a video. It found all 40 chests, read 99.4% of the numbers and named 81% of the items correctly. It adds a **?** to most of the ones it gets wrong, but not all of them.

On the first real Bedrock screenshot it got all 20 items right, but it was fixed using that same screenshot, so label a few more to get a fair score.

## Good screenshots

- Use full-size screenshots when you can. Shrunk, zoomed and video ones work, but aren't as accurate.
- Use Minecraft's normal textures and the Classic UI.
- Keep the mouse off the items, as the name box covers them.
- In a chest, your own inventory is counted too. Snip just the chest if you don't want that, especially for a list of what you need.

## What's in here

| File | What it does |
| :-- | :-- |
| `run.py` | Opens the window to paste, label, train and test |
| `read_clipboard.py` | Reads the copied screenshot or text for the overlay |
| `classifier/textlist.py` | Reads written lists |
| `classifier/textpicture.py` | Finds written lists in a picture, such as one on screen in a video |
| `classifier/ocr.ps1` | Gets the words out of a picture with the text reader built into Windows |
| `classifier/recipes.py` | Gets the crafting recipes from your Minecraft install |
| `classifier/gamefiles.py` | Gets the item pictures from your Minecraft install |
| `classifier/vision.py` | Finds the slots and reads the numbers |
| `classifier/datasets.py` | Downloads part of an online dataset of Java chest screenshots and picks examples from it |
| `classifier/model.py` | Works out which item it is |
| `classifier/labeller.py` | The labelling window |
| `minecraft-icons/` | The item pictures. These belong to Mojang, so don't upload them |
| `datasets/` | The online dataset. Its licence isn't clear, so don't upload it |
| `minecraft-raw/` | Every texture from the game, unchanged. Also Mojang's |
| `data/labels.json` | Your labels |

The last four aren't in this repo. They're made on your computer, and Git ignores them.

After a Minecraft update, run `.venv\Scripts\python -m classifier.gamefiles` to pick up new items and recipes. If you use the online dataset, run `.venv\Scripts\python -m classifier.datasets` after it.

## Licence and credits

The code is under the [MIT licence](https://github.com/tbridger11/misc/blob/main/LICENSE). That doesn't cover Minecraft's pictures, which belong to Mojang, or the online dataset, which is by [MinhLe999](https://huggingface.co/datasets/MinhLe999/minecraft-inventory-capture). Neither is included here, so don't share the ones it puts on your computer.

Made by [tbridger11](https://github.com/tbridger11), not Mojang. For problems or questions, [open an issue](https://github.com/tbridger11/misc/issues).
