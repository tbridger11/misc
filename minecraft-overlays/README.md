# Minecraft Overlays

A countdown timer, a stopwatch and a farm shopping list that sit on top of your game in a blocky pixel style. Made for [Rainmeter](https://www.rainmeter.net) on Windows.

<img src="images/screenshot.png" alt="The timer, stopwatch and farm list overlays" width="288">

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Minecraft-Overlays.rmskin](Minecraft-Overlays.rmskin).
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

## Change how it looks

Right-click an overlay and choose **Edit skin**. The colours and the background (`Solid`, from 0 to 255) are under `[Variables]`. Save, then right-click and choose **Refresh skin**. Refreshing resets a running timer.

## Files

- `Minecraft-Overlays.rmskin`: the installer
- `Minecraft Overlays/`: the source, as Rainmeter `.ini` files and Lua scripts
- `Minecraft Overlays/@Resources/Fonts/`: the original pixel fonts made for this project

## Licence

[MIT](LICENSE)

This is an unofficial fan project. It is not approved by or associated with Mojang or Microsoft.