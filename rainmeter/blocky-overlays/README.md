# Blocky Overlays

> **Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.**

A timer and stopwatch, a farm shopping list and Spotify controls that sit on top of Minecraft in a blocky pixel style. Made for [Rainmeter](https://www.rainmeter.net) on Windows.

<p align="center"><img src="images/demo.gif" alt="Snipping a chest from a farm tutorial video. The classifier names each item and fills in the farm list, then items are counted and ticked off" width="720"></p>

<p align="center"><sub>The blocky world, chest and item pictures are custom-made for this demo, so it doesn't use any of Mojang's artwork. The overlays are real. The video and classifier panel are drawn to show what's happening, as the classifier normally runs without a window.</sub></p>

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Blocky-Overlays.rmskin](Blocky-Overlays.rmskin).
3. Open it, leave **Load included skins** ticked and click **Install**.
4. Run Minecraft windowed or maximised. Fullscreen can hide the overlays.

In game, press Esc or open chat to free your mouse, then click the overlays.

To update, install the new version over the old one. Your farm lists, timers and most settings are kept. If you changed the Watcher's settings, set those again.

## Move them around

Drag an overlay to move it. Whatever it runs into moves out of its way, and an overlay that gets taller pushes the others down. They won't cover each other, as long as there's room on the screen.

<p align="center"><img src="images/push.gif" alt="Dragging the timer pushes the farm list out of the way, then dragging the farm list pushes the timer" width="600"></p>

<p align="center"><sub>Custom-made background, not Mojang's artwork.</sub></p>

## How to use

**Timer and stopwatch**

- Pick a tab: **down** for a countdown, **up** for a stopwatch, or **both** to see the two together. They run separately, and whichever is hidden keeps going.
- Click one to start or pause it.
- Drag the slider to set the countdown, from 1 minute to 8 hours. The steps get bigger as you slide right. Scroll to add or take off 1 minute.
- The countdown flashes and plays a sound when time is up.
- Both carry on after a restart. If the countdown runs out while your PC is off, it shows "time's up!" when you're back.

**Farm list**

- Click **reset**, type a farm name, then add items like `hopper 4`. Use `glass 2s` for 2 stacks.
- Scroll over an item's number to count what you have gathered, or click the number to type it. `+16` and `-16` work too.
- Drag the bottom edge to make the list shorter or taller. If it doesn't all fit, scroll over the names to move through it.
- Long names use two or three lines.
- Click an item to tick it off. Right-click to delete it, then **undo** appears for 10 seconds.
- Click **-** to fold the list. It saves itself and holds up to 60 items.
- Click the arrow next to the name to switch farms or add a new one, up to 8. Right-click a farm twice to delete it.
- With [Chest Reader](../../chest-reader) set up, a green arrow appears. Snip a chest, such as one in a YouTube farm tutorial, then click it. A machine learning classifier works out every item and amount and fills in the list. It can also read a list written on screen in the video, or copied text, and can scan your own chest to fill in what you've got.
- It also adds a **+** to things you can craft, which shows the total ingredients for however many you still need.

<img src="images/crafting.png" alt="A redstone comparator opened up to show its ingredients, and the farm picker showing two farms" width="480">

**Music**

<img src="images/music.png" alt="The music overlay, showing a song name with previous, play and skip buttons" width="320">

- Needs the Spotify desktop app.
- Click the top to open C418's *Minecraft - Volume Alpha*. To open something else, change `Album` in `Music/Music.ini`.
- It shows the artist and song playing in Spotify, checked every 3 seconds.
- The buttons go back, play or pause, and skip. The middle one shows pause while Spotify is playing. They press your keyboard's media keys, so they control whatever app Windows is currently using for media.

## Only show them with Minecraft

This is optional and off to begin with. Open Rainmeter's **Manage** window, choose **Blocky Overlays > Watcher > GameWatcher.ini** and click **Load**. The overlays then show when Minecraft opens and hide when it closes. Running timers keep counting while hidden.

It also fades the overlays out while Discord's in-game overlay is showing something, such as a message, then fades them back in. If Discord stays on screen, they come back after 15 seconds. Set `HideForDiscord` to 0 in that file to turn this off.

To switch overlays on and off without menus, try [Overlay Hub](../overlay-hub).

It looks for Bedrock Edition. For Java Edition, change `Game` to `javaw.exe` in that file, then refresh it. Other Java apps can set that off too.

## Change how it looks

Right-click an overlay and choose **Edit skin**. The colours and the background (`Solid`, from 0 to 255) are under `[Variables]`. Save, then right-click and choose **Refresh skin**.

## Files

- `Blocky-Overlays.rmskin`: the installer
- `Blocky Overlays/`: the source, as Rainmeter `.ini` files and Lua scripts
- `.exe` files: three small helpers for things Rainmeter can't do by itself. `mediakey.exe` presses a media key, `nowplaying.exe` asks Windows for the current Spotify song, and `discordwatch.exe` checks whether Discord's overlay window is visible. It can't see your messages. None of them go online. Their full source is in the `.cs` files next to them. They aren't signed, so Windows or your antivirus may warn you.
- `Blocky Overlays/@Resources/Fonts/`: the original pixel fonts made for this project

## Licence

[MIT](LICENSE)

Made by [tbridger11](https://github.com/tbridger11). For problems or questions, [open an issue](https://github.com/tbridger11/misc/issues). It isn't approved by or associated with Mojang, Microsoft, Spotify, Discord or C418 either.