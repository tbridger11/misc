# Overlay Hub

A small control panel for [Rainmeter](https://www.rainmeter.net) on Windows. Tick the overlays you want, save them as profiles, and pick one to load when you log in.

<img src="images/screenshot.png" alt="Overlay Hub, with a list of profiles above a list of overlays with tickboxes" width="310">

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Overlay-Hub.rmskin](Overlay-Hub.rmskin).
3. Open it, leave **Load included skins** ticked and click **Install**.

It finds every overlay in your Skins folder by itself, and opens whenever Rainmeter starts.

## How to use

**Overlays**

- Click one to turn it on or off. Turning an overlay off and on again resets any timer in it.
- If an overlay has several versions, the hub uses the first one, or whichever was on last.

**Profiles**

- The first time it runs, it saves what you already have on as **Everyday**, plus an **All off** profile.
- Click a profile to switch to it. Overlays that are in both profiles keep running.
- Click **New profile from what's on**, type a name and press Enter.
- If you change what's on, click **Save changes** to keep it. Otherwise it only lasts until Rainmeter next starts or you pick a profile.
- Click the star to load a profile at startup. Click the cross twice to delete one.

**Keyboard shortcut**

- Press **Ctrl + Alt + Shift + H** to bring the hub to the front, even over a game. Press it again to hide it.
- To change it, edit `Shortcut` in `OverlayHub.ini`, then refresh the hub. Leave it empty for no shortcut.

**Moving it**

- Click the arrow to fold it away, and drag it anywhere. It sits behind your other windows unless you open it with the shortcut.
- Scroll if the list is too long to fit.

## With Blocky Overlays

If you have [Blocky Overlays](../blocky-overlays) installed, they get their own section with a switch for **Only show with Minecraft**. Ticked overlays then wait until the game opens.

## Change how it looks

Right-click it and choose **Edit skin**. The colours, font and background (`Solid`, from 0 to 255) are under `[Variables]`. Save, then right-click and choose **Refresh skin**.

## How it works

- `OverlayHub.ini`: the layout
- `Hub.lua`: the ticks, profiles and saving
- `scan.ps1`: a short PowerShell script that lists your overlays when the hub loads. It only reads, and never goes online.
- `hubkey.exe`: a small helper that listens for the shortcut, because Rainmeter can't. It only asks Windows for that one shortcut, so it can't see anything else you type, and it never goes online. The full source is in `hubkey.cs`. It isn't signed, so Windows or your antivirus may warn you.
- `profiles.txt`: your profiles, created the first time it runs

## Licence

[MIT](LICENSE)

Not an official Minecraft product. Not approved by or associated with Mojang or Microsoft.