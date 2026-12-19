# Mr Simmerby

A newt who lives in a kettle. He sits on top of your games and drops in when you've been playing for a while, a bit bolder each time. Made for [Rainmeter](https://www.rainmeter.net) on Windows.

<p align="center"><img src="images/simmerby.gif" alt="A copper kettle rises out of some grass. A teal newt climbs out wearing the lid, gets bigger, boils over, loses the lid, gets it back and waves" width="310"></p>

## Install

1. Install the latest version of [Rainmeter](https://www.rainmeter.net).
2. Download [Mr-Simmerby.rmskin](Mr-Simmerby.rmskin).
3. Open it, leave **Load included skins** ticked and click **Install**.

That loads **Watch**, which is invisible and keeps time. Run games borderless or windowed, as true full screen covers him.

## Visits

Once you've been in a game for 2 hours, his kettle turns up in a bottom corner. He comes back every 30 minutes and leaves by himself after about 20 seconds.

<p align="center"><img src="images/simmerby-visits.png" alt="His five visits, from two eyes under the lid to boiling over" width="780"></p>

- **Send him away:** press **Ctrl+Alt+Shift+S**. He remembers, and is one step shyer next time.
- **Play with him** while no game is open: wriggle the mouse on him to tickle him, click or drag his lid, pick him up and drop him, or flick him to throw him. Set `Touch=0` in `Him/Simmerby.ini` to stop this.
- During a game, clicks go straight through him, he never takes focus from your game, and he leaves if the game closes.
- With two monitors he uses the one your game isn't on.
- The gauge on his kettle shows how long you've been playing. After 11pm he wears a nightcap.
- He finds games from Steam, Epic, Xbox, Riot, GOG, EA and Ubisoft, games that Windows' Game Bar knows, and Minecraft. If he misses one, add its `.exe` name to `Games` in `Watch/Watch.ini`.

## Settings

In Rainmeter's **Manage** window, choose **Mr Simmerby > Settings > Settings.ini** and click **Load**.

<img src="images/settings.png" alt="Mr Simmerby's settings panel" width="375">

You can turn visits on or off, set the first visit time, choose the monitor and corner, and set break reminders and the Sunday recap. **preview** and **try** show things straight away.

## Break reminders

After your PC has been on for 2 hours in a day, he brings a mug and asks if you'd like a break, then again every 2 hours. It counts time the PC is on and awake, gaming or not.

## Sunday recap

After 5pm on a Sunday, the first time you open a game launcher (such as Steam or Epic) shows your week: time per day, your top three games and how it compares with last week. A second small tab, **AI + code**, shows how long AI apps (Claude, ChatGPT, Copilot, Gemini) and code editors (VS Code, Visual Studio, Cursor, JetBrains and more) were open. Open isn't the same as in use. On a website, an AI only counts while its tab is the one showing. Close the recap with **x**, or turn the counting off with **count AI and code** in the settings.

<img src="images/weekly.png" alt="The weekly recap with a bar for each day and the top three games, using made-up data" width="480">

## Outfits

<img src="images/simmerby-outfits.png" alt="Mr Simmerby in eighteen outfits, from a Santa hat to a flower crown, lanterns, bunny ears and a dreidel" width="780">

| When | Outfit |
| :-- | :-- |
| December to February, March to May, June to August, September to November | winter, spring, summer, autumn |
| 1 to 26 December | christmas |
| 31 December and 1 January | newyear |
| Lunar New Year, Holi, Eid al-Fitr and Eid al-Adha, Diwali, Hanukkah | lunar, holi, eid, diwali, hanukkah |
| 13 and 14 February, 17 March | valentine, stpatrick |
| Good Friday to Easter Monday | easter |
| 3 and 4 July | july4 |
| 18 to 31 October, 5 November | halloween, bonfire |
| Fourth Thursday of November and the day after | thanksgiving |

If two holidays fall together, he picks either one. The dates that move are listed to the end of 2030, and some can be a day out, as they depend on the moon. To choose an outfit yourself, set `Season` in `Him/Simmerby.ini` to a name from the table, or `off`.

## What it looks at, and what it keeps

- `gamewatch.exe` checks which programs with a window are installed where games go, when they were started, which monitor the game is on, the game's folder name whether a launcher window is open, and which AI apps and code editors are open. It compares a browser's window title with the AI names, then throws the title away. It asks Windows for the lowest level of access and never reads a game's memory, your screen or your keys.
- `shoo.exe` only runs while he's on the screen. It listens for the one shortcut that sends him away, and makes sure clicks go through him during games. While no game is open it also tells him where the mouse pointer is over him, so you can play with him. It never reads mouse buttons or keys.
- Game and app names and times are saved only on your PC, in `MrSimmerby-days.txt` in Rainmeter's settings folder, for about two weeks.
- Nothing goes online. The source of both helpers is in the `.cs` files next to them. They aren't signed, so Windows or your antivirus may warn you. No overlay can promise how every anti-cheat will treat it.
- While he's waiting he used under 0.05% of the CPU on a 12-thread PC, and about 2 to 4% while on the screen.

## Licence

[MIT](LICENSE). The character and artwork are original, drawn in code for this project.

Made by [tbridger11](https://github.com/tbridger11). For problems or questions, [open an issue](https://github.com/tbridger11/misc/issues).
