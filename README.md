
<p align="center">
  <img src="images/banner.svg" alt="Toby's side quests: random projects and small builds" width="100%">
</p>

<h3 align="center">The home for everything that isn't a main quest.</h3>

<p align="center">
  Hi, I'm Toby. This is where I keep random projects, small tools and ideas I built because I wanted them to exist.
</p>

<p align="center">
  <a href="#quest-log">Quest log</a> ·
  <a href="#featured-quest">Featured quest</a> ·
  <a href="#how-this-repo-works">How it works</a>
</p>

---

## Quest log

| Quest | What it is | Built with | Status |
| :-- | :-- | :-- | :-- |
| **[Blocky Overlays](rainmeter/blocky-overlays)** | Timer and stopwatch, farm shopping list and Spotify controls that sit on top of Minecraft, plus a play time timer for any game | Rainmeter, Lua, C# | ✅ Complete |
| **[Mr Simmerby](rainmeter/mr-simmerby)** | A desktop creature who visits during long game sessions, with break reminders and a weekly recap | Rainmeter, Lua, C# | ✅ Complete |
| **[Overlay Hub](rainmeter/overlay-hub)** | Control panel for turning Rainmeter overlays on and off, with profiles | Rainmeter, Lua, PowerShell | ✅ Complete |
| **[Chest Reader](chest-reader)** | Machine learning classifier that names every item in a Minecraft chest screenshot and fills in the farm list | Python, OpenCV | 🚧 In progress |
| **Year in Orbit** | A 3D, mathematically-accurate solar system visualizer that scrubs through time like a timeline — doubles as a personal "year wrapped," pulling from GitHub, calendar and other sources, with a small local LLM writing day-by-day summaries (all running locally for privacy) | Three.js, local LLM | 💡 Idea |
| **Year in Orbit** | 3D solar system that doubles as a personal year wrapped: scrub through 2026 on Earth's real orbit, with your days as bars around it | JavaScript, Kepler orbit maths | 🚧 Work in progress (private for now) |
| *Next quest* | Not decided yet | | 🔒 Locked |

## Featured quest

<p align="center">
  <a href="rainmeter/blocky-overlays"><img src="rainmeter/blocky-overlays/images/demo.gif" alt="Snipping a written materials list from an iron farm video, which fills in the farm list. The cog then changes the colour, and snipping an inventory ticks off what you've already got" width="720"></a>
</p>

<p align="center"><sub>The blocky world, inventory and item pictures are custom-made for this demo, so it doesn't use any of Mojang's artwork.</sub></p>

<h3><a href="rainmeter/blocky-overlays">Blocky Overlays</a></h3>
<p>I wanted to see how long I'd been playing and what I still needed for my iron farm without leaving the game.</p>
<ul>
  <li>Countdown timer with a slider, from 1 minute to 8 hours, and a stopwatch. Show either or both</li>
  <li>Overlays push each other out of the way when you move or resize them</li>
  <li>Farm lists that track what you've gathered, stacks included</li>
  <li>Snip a chest or written list from a YouTube tutorial and a <a href="chest-reader">machine learning classifier</a> fills in the list</li>
  <li>Spotify controls that show the current song</li>
  <li><b>New:</b> a play time timer that appears when you open any game and shows how long it's been open</li>
  <li>Can show and hide itself when Minecraft opens and closes</li>
  <li>A settings cog for the colour, background, lock and more</li>
  <li>An original pixel font</li>
</ul>
<p><a href="rainmeter/blocky-overlays#install"><b>Install it</b></a> (Windows only)</p>

<a href="rainmeter/mr-simmerby"><img align="right" src="rainmeter/mr-simmerby/images/simmerby-small.gif" alt="A copper kettle rises out of some grass, then a teal newt climbs out wearing the lid and waves" width="186"></a>

<h3><a href="rainmeter/mr-simmerby">Mr Simmerby</a></h3>
<p>A newt in a kettle who drops in when you've been playing for a while.</p>
<ul>
  <li>Gets bolder the longer you play, and never takes your clicks</li>
  <li>Reminds you to take a break, and sums up your week on Sunday</li>
  <li>Dresses for the season and holidays</li>
</ul>
<p><a href="rainmeter/mr-simmerby#install"><b>Install him</b></a> (Windows only)</p>
<br clear="right">

## In the works

<p align="center">
  <img src="images/year-in-orbit.jpg" alt="Year in Orbit prototype: the view from behind Earth looking at the Sun, with a card beside Earth showing the date, moon phase, daylight and a space history fact" width="520">
</p>

<p align="center"><sub>🚧 Work in progress. An early prototype of Year in Orbit.</sub></p>

<p><b>Year in Orbit</b> is a 3D solar system and a personal "year wrapped" in one.</p>
<ul>
  <li>Planets placed from NASA JPL orbit data, with the real 2026 equinoxes and solstices</li>
  <li>Sun, Earth and Moon at true sizes relative to each other, lit from the Sun's real direction</li>
  <li>One thin bar per day around the orbit, taller on busier days, filled from a calendar file</li>
  <li>A daily fact card: space history from the same date and facts worked out from the orbit</li>
</ul>
<p>Coming next: GitHub activity, narration from a local AI model, and a move to Three.js.</p>

## How this repo works

- Each folder is its own project with its own README. [rainmeter](rainmeter) holds all my Rainmeter overlays.
- If a folder has its own licence, that one applies. Otherwise it's the [main licence](LICENSE).
- The Minecraft projects are unofficial. They are not approved by or associated with Mojang or Microsoft.
- Some quests are finished, some are experiments, and some may never get a sequel.

<p align="center"><sub>Looking for the main quests? They're pinned on my profile.</sub></p>