// Source for gamewatch.exe. Tells Mr Simmerby when a game is open and when it was started.
// It looks at which programs have a window, where they are installed, which monitor the game is on and
// whether a game launcher's window is open, and which AI apps and code editors are open. It never opens a game's memory,
// reads your screen or keys, or goes online. All it sends to Rainmeter is a time, true or false,
// the corner of that monitor and the game's name (its install folder) and names from the fixed lists below, for the weekly summary. A browser's
// window title is only compared with those names, to spot an AI site, and is never kept or sent.
// It closes itself when the Watch skin or Rainmeter closes.
// Use: gamewatch.exe <skin file> <skin config> [extra games] [programs to ignore]
// Build: csc /target:winexe /optimize gamewatch.cs
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Microsoft.Win32;

static class GameWatch
{
    [StructLayout(LayoutKind.Sequential)]
    struct CopyData { public IntPtr Kind; public int Size; public IntPtr Text; }
    [StructLayout(LayoutKind.Sequential)]
    struct Box { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct Monitor { public int Size; public Box All, Work; public uint Flags; }
    delegate bool EachWindow(IntPtr window, IntPtr extra);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr FindWindow(string windowClass, string title);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string windowClass, string title);
    [DllImport("user32.dll")]
    static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")]
    static extern bool IsIconic(IntPtr window);
    [DllImport("user32.dll")]
    static extern bool GetWindowRect(IntPtr window, out Box box);
    [DllImport("user32.dll")]
    static extern bool EnumWindows(EachWindow each, IntPtr extra);
    [DllImport("user32.dll")]
    static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int GetWindowText(IntPtr window, StringBuilder text, int size);
    [DllImport("user32.dll")]
    static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, ref CopyData data, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll")]
    static extern IntPtr MonitorFromWindow(IntPtr window, uint otherwise);
    [DllImport("user32.dll")]
    static extern bool GetMonitorInfo(IntPtr monitor, ref Monitor info);
    [DllImport("user32.dll")]
    static extern bool SetProcessDPIAware();
    [DllImport("kernel32.dll")]
    static extern IntPtr OpenProcess(uint access, bool inherit, uint process);
    [DllImport("kernel32.dll")]
    static extern bool CloseHandle(IntPtr handle);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern bool QueryFullProcessImageName(IntPtr process, uint flags, StringBuilder path, ref int size);
    [DllImport("kernel32.dll")]
    static extern bool GetProcessTimes(IntPtr process, out long created, out long ended, out long kernel, out long user);

    const uint LimitedInformation = 0x1000;    // the least access Windows offers: a program's path and times

    // Where the game shops install things
    static readonly string[] Folders = { @"\steamapps\common\", @"\epic games\", @"\xboxgames\", @"\riot games\",
        @"\gog galaxy\games\", @"\gog games\", @"\ea games\", @"\ubisoft game launcher\games\" };
    // Things in those folders that aren't games
    static readonly string[] NotGames = { @"\steamapps\common\wallpaper_engine\", @"\steamapps\common\steamworks shared\",
        @"\steamapps\common\steamvr\", @"\epic games\launcher\", @"\epic games\epic online services\",
        @"\riot games\riot client\", "crashhandler", "crashreport", "crashpad", "launcher", "easyanticheat" };

    sealed class Game { public uint Process; public long Started; public bool Minecraft; public IntPtr Window; public string Name; }

    // The windows of game launchers, for the Sunday summary
    static readonly string[] Launchers = { "epicgameslauncher.exe", "steamwebhelper.exe", "riotclientux.exe", "riot client.exe",
        "galaxyclient.exe", "eadesktop.exe", "upc.exe", "ubisoftconnect.exe", "battle.net.exe", "xboxpcapp.exe" };
    static bool launcher;

    // AI apps and code editors, counted for the weekly summary. Only these names are ever sent
    static readonly Dictionary<string, string> Apps = new Dictionary<string, string> {
        { "claude.exe", "Claude" }, { "chatgpt.exe", "ChatGPT" }, { "copilot.exe", "Copilot" }, { "mscopilot.exe", "Copilot" }, { "gemini.exe", "Gemini" },
        { "code.exe", "VS Code" }, { "code - insiders.exe", "VS Code" }, { "devenv.exe", "Visual Studio" }, { "cursor.exe", "Cursor" },
        { "windsurf.exe", "Windsurf" }, { "zed.exe", "Zed" }, { "idea64.exe", "IntelliJ" }, { "pycharm64.exe", "PyCharm" },
        { "webstorm64.exe", "WebStorm" }, { "clion64.exe", "CLion" }, { "rider64.exe", "Rider" }, { "studio64.exe", "Android Studio" },
        { "eclipse.exe", "Eclipse" }, { "sublime_text.exe", "Sublime Text" }, { "notepad++.exe", "Notepad++" } };
    static readonly string[] Browsers = { "chrome.exe", "msedge.exe", "firefox.exe", "brave.exe", "opera.exe", "vivaldi.exe" };
    static HashSet<string> open = new HashSet<string>();

    // Gemini has no Windows app, so an AI site counts while its tab is the one showing in a browser window
    static void NoteApp(string file, string title)
    {
        string name;
        if (Apps.TryGetValue(file, out name)) { open.Add(name); return; }
        if (!Browsers.Contains(file)) return;
        foreach (string site in new[] { "Google Gemini", "Gemini", "Claude", "ChatGPT", "Microsoft Copilot" })
        {
            // the tab's title, not just a page that mentions it: "Gemini - Google Chrome" or "A chat - Claude - ..."
            if (title.StartsWith(site + " - ") || title == site || title.Contains(" - " + site + " - "))
                open.Add(site.Replace("Google ", "").Replace("Microsoft ", ""));
        }
    }

    // "...\steamapps\common\Hades II\x.exe" is Hades II. Only letters, numbers, spaces and hyphens are kept,
    // so a folder's name can never be read as part of a command
    static string NameOf(string path, bool minecraft)
    {
        if (minecraft) return "Minecraft";
        string lower = path.ToLowerInvariant(), name = Path.GetFileNameWithoutExtension(path);
        foreach (string folder in Folders)
        {
            int at = lower.IndexOf(folder);
            if (at < 0) continue;
            string[] rest = path.Substring(at + folder.Length).Split('\\');
            if (rest.Length > 1) name = rest[0];
            break;
        }
        var clean = new string(name.Replace('_', ' ').Where(c => char.IsLetterOrDigit(c) && c < 128 || c == ' ' || c == '-').ToArray()).Trim();
        return clean.Length == 0 ? "A game" : clean.Substring(0, Math.Min(24, clean.Length));
    }

    static string[] extra, ignore;
    static HashSet<string> known = new HashSet<string>();

    static string[] Names(string list)
    {
        return list.ToLowerInvariant().Split(new[] { '|' }, StringSplitOptions.RemoveEmptyEntries).Select(n => n.Trim()).ToArray();
    }

    // Programs that Windows' own Game Bar has recognised as games
    static void ReadKnown()
    {
        var found = new HashSet<string>();
        try
        {
            using (var store = Registry.CurrentUser.OpenSubKey(@"System\GameConfigStore\Children"))
            {
                if (store == null) return;
                foreach (string name in store.GetSubKeyNames())
                    using (var key = store.OpenSubKey(name))
                    {
                        var path = key == null ? null : key.GetValue("MatchedExeFullPath") as string;
                        if (path != null) found.Add(path.ToLowerInvariant());
                    }
            }
            known = found;
        }
        catch (Exception) { }    // carry on with the folders
    }

    static bool IsGame(string path, string title, out bool minecraft)
    {
        string file = path.Substring(path.LastIndexOf('\\') + 1);
        minecraft = file == "minecraft.windows.exe" || file == "javaw.exe" && title.StartsWith("Minecraft") && !title.Contains("Launcher");
        if (ignore.Contains(file)) return false;
        if (minecraft || extra.Contains(file)) return true;
        foreach (string no in NotGames)
            if (no[0] == '\\' ? path.Contains(no) : file.Contains(no)) return false;
        return known.Contains(path) || Folders.Any(path.Contains);
    }

    static Game Look(uint process, string title, IntPtr window)
    {
        IntPtr handle = OpenProcess(LimitedInformation, false, process);
        if (handle == IntPtr.Zero) return null;
        try
        {
            var path = new StringBuilder(1024);
            int size = path.Capacity;
            long created, ended, kernel, user;
            bool minecraft;
            if (!QueryFullProcessImageName(handle, 0, path, ref size)) return null;
            string lower = path.ToString().ToLowerInvariant();
            NoteApp(lower.Substring(lower.LastIndexOf('\\') + 1), title);
            Box box;
            if (Launchers.Contains(lower.Substring(lower.LastIndexOf('\\') + 1)) && !IsIconic(window) && GetWindowRect(window, out box)
                && box.Right - box.Left >= 400 && box.Bottom - box.Top >= 300) launcher = true;
            if (!IsGame(lower, title, out minecraft)) return null;
            if (!GetProcessTimes(handle, out created, out ended, out kernel, out user)) return null;
            return new Game { Process = process, Started = created / 10000000 - 11644473600, Minecraft = minecraft, Name = NameOf(path.ToString(), minecraft) };
        }
        finally { CloseHandle(handle); }
    }

    // The game that has been open longest
    static Game Find()
    {
        Game found = null;
        launcher = false;
        open.Clear();
        EnumWindows((window, unused) =>
        {
            if (!IsWindowVisible(window)) return true;
            var title = new StringBuilder(200);
            if (GetWindowText(window, title, title.Capacity) == 0) return true;
            uint process;
            GetWindowThreadProcessId(window, out process);
            var game = Look(process, title.ToString(), window);
            if (game != null && (found == null || game.Started < found.Started)) { found = game; game.Window = window; }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    // The Rainmeter that has the overlay open, or zero if none does
    static IntPtr FindRainmeter(string skinFile)
    {
        IntPtr skin = FindWindow("RainmeterMeterWindow", skinFile), rainmeter = IntPtr.Zero;
        if (skin == IntPtr.Zero) return skin;
        uint owner, process;
        GetWindowThreadProcessId(skin, out owner);
        while ((rainmeter = FindWindowEx(IntPtr.Zero, rainmeter, "DummyRainWClass", null)) != IntPtr.Zero)
        {
            GetWindowThreadProcessId(rainmeter, out process);
            if (process == owner) break;
        }
        return rainmeter;
    }

    // The corner of the monitor the game is on, as "x,y"
    static string Corner(IntPtr window)
    {
        var info = new Monitor { Size = Marshal.SizeOf(typeof(Monitor)) };
        GetMonitorInfo(MonitorFromWindow(window, 1), ref info);    // 1 = the main one if it isn't on any
        return info.All.Left + "," + info.All.Top;
    }

    // Rainmeter's documented way for other programs to send it commands
    static void Send(IntPtr rainmeter, string command)
    {
        var data = new CopyData { Kind = (IntPtr)1, Size = (command.Length + 1) * 2, Text = Marshal.StringToHGlobalUni(command) };
        IntPtr result;
        SendMessageTimeout(rainmeter, 0x4A, IntPtr.Zero, ref data, 2, 1000, out result);
        Marshal.FreeHGlobal(data.Text);
    }

    static void Main(string[] args)
    {
        if (args.Length < 2) return;
        SetProcessDPIAware();    // so monitor corners match Rainmeter's
        extra = Names(args.Length > 2 ? args[2] : "");
        ignore = Names(args.Length > 3 ? args[3] : "");
        bool first;
        using (new Mutex(true, "MrSimmerbyGameWatch-" + args[0].ToLowerInvariant().Replace('\\', '-'), out first))
        {
            if (!first) return;    // already watching
            int missing = 0;
            for (int i = 0; missing < 3 && FindWindow("DummyRainWClass", null) != IntPtr.Zero; i++)
            {
                IntPtr rainmeter = FindRainmeter(args[0]);
                bool loaded = rainmeter != IntPtr.Zero;
                missing = loaded ? 0 : missing + 1;
                if (i % 15 == 0) ReadKnown();
                var game = loaded ? Find() : null;
                if (game != null)
                    Send(rainmeter, "!CommandMeasure MeasurePlay \"Playing(" + game.Started + "," + (game.Minecraft ? "true" : "false") + "," + Corner(game.Window) + ",'" + game.Name + "')\" \"" + args[1] + "\"");
                if (loaded && open.Count > 0)
                    Send(rainmeter, "!CommandMeasure MeasureDay \"Apps('" + string.Join("|", open.ToArray()) + "')\" \"" + args[1] + "\"");
                if (loaded && launcher)
                    Send(rainmeter, "!CommandMeasure MeasureDay \"Launcher()\" \"" + args[1] + "\"");
                Thread.Sleep(2000);
            }
        }
    }
}
