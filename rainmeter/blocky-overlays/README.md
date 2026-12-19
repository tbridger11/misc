# Blocky Overlays

> **Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.**

A timer and stopwatch, a farm shopping list and Spotify controls that sit on top of Minecraft in a blocky pixel style, plus a play time counter for any game, with a newt in a kettle who drops in if you play for a long time. Made for [Rainmeter](https://www.rainmeter.net) on Windows.

<p align="center"><img src="images/demo.gif" alt="Snipping a written materials list from an iron farm video, which fills in the farm list. The cog then changes the colour, and snipping an inventory ticks off what you've already got" width="720"></p>

<p align="center"><sub>The blocky world, inventory and item pictures are custom-made for this demo, so it doesn't use any of Mojang's artwork. The overlays are real. The video, text reader and classifier panels are drawn to show what's happening, as Chest Reader normally runs without a window.</sub></p>

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Blocky-Overlays.rmskin](Blocky-Overlays.rmskin).
3. Open it, leave **Load included skins** ticked and click **Install**.
4. Run Minecraft windowed or maximised. Fullscreen can hide the overlays.

In game, press Esc or open chat to free your mouse, then click the overlays.

To update, install the new version over the old one. Your farm lists, timers and settings are kept.

## Move them around

Drag an overlay to move it. Whatever it runs into moves out of its way, and an overlay that gets taller pushes the others down. They won't cover each other, as long as there's room on the screen.

<p align="center"><img src="images/push.gif" alt="Dragging the timer pushes the farm list out of the way, then dragging the farm list pushes the timer" width="600"></p>

<p align="center"><sub>Custom-made background, not Mojang's artwork.</sub></p>

## Settings

<img src="images/settings.png" alt="The settings panel, with tick boxes, a background slider and six colours" width="291">

Click the cog on any overlay to open the settings. Changes apply to all of them straight away.

| Setting | What it does |
| :-- | :-- |
| timer, farm list, music | Turns each overlay on or off. One has to stay on |
| background | Makes the background more or less see-through |
| colour | Changes the main colour |
| alarm sound | Plays a sound when the countdown ends |
| lock in place | Stops you dragging the overlays by accident |
| only in game | Shows the overlays only while Minecraft is open |
| hide for discord | Fades them out while Discord's in-game overlay is showing something. Needs **only in game** |
| java edition | Looks for Java Edition instead of Bedrock. Needs **only in game** |
| mr simmerby | Turns [his visits](#mr-simmerby) on or off. **preview** shows him now, and each click shows the next visit |
| first visit | How long you play before he turns up, from 15 minutes to 8 hours |
| monitor | Where he shows. **auto** picks one the game isn't on |
| reset places | Moves the overlays back to the top left |
| defaults | Puts back the colour, background, alarm, lock and Discord settings |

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

**Play time**

A small timer that shows while any game is open and says how long it has been open. Clicks go straight through it.

<img src="images/play-time.png" alt="The play time timer in the top left corner of the screen, showing 1 hour, 23 minutes and 47 seconds" width="320">

- It's separate from the others, so turn it on yourself: in Rainmeter's **Manage** window, choose **Blocky Overlays > Play Time > PlayTime.ini** and click **Load**. After that it opens with Rainmeter.
- It finds games from Steam, Epic, Xbox, Riot, GOG, EA and Ubisoft, games that Windows' Game Bar knows, and Minecraft. If it misses one, add its `.exe` name to `Games` in `PlayTime.ini`. To leave a program out, add it to `Ignore`.
- `Monitor`, `Side` and `Down` in the same file choose where it sits. It copies its colour and background from the timer.
- True full-screen games cover overlays. Use borderless, or put it on your second monitor.
- If it disappears when a game starts, untick full-screen games in **Manage > Game mode**.

## Mr Simmerby

<p align="center"><img src="images/simmerby.gif" alt="A copper kettle rises out of some grass. A teal newt climbs out wearing the lid, gets bigger, boils over, loses the lid, gets it back and waves" width="310"></p>

A newt who lives in a kettle. He works with the play time timer, so turn that on first. Once you've been in a game for 2 hours, his kettle turns up in the corner. He comes back every 30 minutes, a bit bolder each time, and leaves by himself after about 20 seconds.

<p align="center"><img src="images/simmerby-visits.png" alt="His five visits, from two eyes under the lid to boiling over" width="780"></p>

- **Send him away:** press **Ctrl+Alt+Shift+S**. He remembers, and is one step shyer next time.
- **Turn him off:** untick **mr simmerby** in the settings.
- **The gauge** on his kettle shows how long you've been playing, from blue to red.
- **After 11pm** he wears a nightcap and yawns.
- Clicks go straight through him, he never takes focus from your game, and he leaves if the game closes.
- With two monitors he uses the one your game isn't on. He takes the left or right corner to match the timer.
- `Every` in `Play Time/PlayTime.ini` changes the time between visits. `Key`, `Size` and `Nightcap` are in `Simmerby/Simmerby.ini`.
- On a 12-thread PC he used about 0.02% of the CPU while waiting and 1% to 2.5% while on the screen.

<sub>Original character and artwork, drawn in code for this project.</sub>

## Only show them with Minecraft

This is optional and off to begin with. Click the cog on any overlay and tick **only in game**. The overlays then show when Minecraft opens and hide when it closes. Running timers keep counting while hidden.

It also fades the overlays out while Discord's in-game overlay is showing something, such as a message, then fades them back in. If Discord stays on screen, they come back after 15 seconds. Untick **hide for discord** to turn this off.

To switch overlays on and off without menus, try [Overlay Hub](../overlay-hub).

It looks for Bedrock Edition. For Java Edition, tick **java edition**. Other Java apps can set that off too.

## Change how it looks

The cog covers the main colour and background. To use your own colours, right-click an overlay and choose **Edit skin**. They're under `[Variables]`. Save, then right-click and choose **Refresh skin**.

## Files

- `Blocky-Overlays.rmskin`: the installer
- `Blocky Overlays/`: the source, as Rainmeter `.ini` files and Lua scripts
- `.exe` files: five small helpers for things Rainmeter can't do by itself. `mediakey.exe` presses a media key, `nowplaying.exe` asks Windows for the current Spotify song, and `discordwatch.exe` checks whether Discord's overlay window is visible. It can't see your messages. `gamewatch.exe` checks which programs with a window are installed where games go, when they were started and which monitor the game is on. It asks Windows for the lowest level of access and never reads a game's memory. `shoo.exe` only runs while Mr Simmerby is on the screen. It listens for the one shortcut that sends him away, and makes sure clicks go through him. No overlay can promise how every anti-cheat will treat it. None of them go online. Their full source is in the `.cs` files next to them. They aren't signed, so Windows or your antivirus may warn you.
- `Blocky Overlays/Simmerby/Art/`: Mr Simmerby's parts, original to this project
- `Blocky Overlays/@Resources/Fonts/`: the original pixel fonts made for this project

## Licence

[MIT](LICENSE)

Made by [tbridger11](https://github.com/tbridger11). For problems or questions, [open an issue](https://github.com/tbridger11/misc/issues). It isn't approved by or associated with Mojang, Microsoft, Spotify, Discord or C418 either.