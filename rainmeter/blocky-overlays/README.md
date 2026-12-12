# Blocky Overlays

> **Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.**

A countdown timer, a stopwatch, a farm shopping list and Spotify controls that sit on top of Minecraft in a blocky pixel style. Made for [Rainmeter](https://www.rainmeter.net) on Windows.

<img src="images/screenshot.png" alt="The timer, stopwatch and farm list overlays" width="288">
<img src="images/music.png" alt="The music overlay, showing a song name with previous, play and skip buttons" width="288">

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Blocky-Overlays.rmskin](Blocky-Overlays.rmskin).
3. Open it, leave **Load included skins** ticked and click **Install**.
4. Run Minecraft windowed or maximised. Fullscreen can hide the overlays.

In game, press Esc or open chat to free your mouse, then click the overlays.

## How to use

**Timer**

- Drag the slider to set a time from 1 minute to 8 hours. The steps get bigger as you slide right.
- Scroll to add or take off 1 minute.
- Click to start or pause. It flashes and plays a sound when time is up.

**Stopwatch**

- Click to start or pause.

**Farm list**

- Click **reset**, type a farm name, then add items like `hopper 4`. Use `glass 2s` for 2 stacks.
- Scroll over an item to count what you have gathered, or click the count to type it. `+16` and `-16` work too.
- Click an item to tick it off. Right-click to delete it, then **undo** appears for 10 seconds.
- Click **-** to fold the list. It saves itself and holds up to 20 items.
- Click the arrow next to the name to switch farms or add a new one, up to 8. Right-click a farm twice to delete it.
- It can also fill in the list from a screenshot of a chest. Set up [Chest Reader](../../chest-reader) first, then a green arrow appears.

<img src="images/farms.png" alt="The farm list with a green upload arrow, and the farm picker showing two farms" width="330">

**Music**

- Needs the Spotify desktop app.
- Click the top to open C418's *Minecraft - Volume Alpha*. To open something else, change `Album` in `Music/MinecraftMusic.ini`.
- It shows the artist and song playing in Spotify, checked every 3 seconds.
- The buttons go back, play or pause, and skip. The middle one shows pause while Spotify is playing. They press your keyboard's media keys, so they control whatever app Windows is currently using for media.

## Only show them with Minecraft

This is optional and off to begin with. Open Rainmeter's **Manage** window, choose **Blocky Overlays > Watcher > MinecraftWatcher.ini** and click **Load**. The overlays then show when Minecraft opens and hide when it closes. Running timers keep counting while hidden.

It also fades the overlays out while Discord's in-game overlay is showing something, such as a message, then fades them back in. If Discord stays on screen, they come back after 15 seconds. Set `HideForDiscord` to 0 in that file to turn this off.

To switch overlays on and off without menus, try [Overlay Hub](../overlay-hub).

It looks for Bedrock Edition. For Java Edition, change `Game` to `javaw.exe` in that file, then refresh it. Other Java apps can set that off too.

## Change how it looks

Right-click an overlay and choose **Edit skin**. The colours and the background (`Solid`, from 0 to 255) are under `[Variables]`. Save, then right-click and choose **Refresh skin**. Refreshing resets a running timer.

## Files

- `Blocky-Overlays.rmskin`: the installer
- `Blocky Overlays/`: the source, as Rainmeter `.ini` files and Lua scripts
- `.exe` files: three small helpers for things Rainmeter can't do by itself. `mediakey.exe` presses a media key, `nowplaying.exe` asks Windows for the current Spotify song, and `discordwatch.exe` checks whether Discord's overlay window is visible. It can't see your messages. None of them go online. Their full source is in the `.cs` files next to them. They aren't signed, so Windows or your antivirus may warn you.
- `Blocky Overlays/@Resources/Fonts/`: the original pixel fonts made for this project

## Licence

[MIT](LICENSE)

Made by [tbridger11](https://github.com/tbridger11). For problems or questions, [open an issue](https://github.com/tbridger11/misc/issues). It isn't approved by or associated with Mojang, Microsoft, Spotify, Discord or C418 either.