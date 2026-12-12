// Source for discordwatch.exe. Tells the watcher when Discord's in-game overlay is showing something,
// so the overlays can fade out of the way. It only checks whether Discord's overlay window is visible:
// it never reads messages, and never goes online. It closes itself when the game or Rainmeter closes.
// Use: discordwatch.exe <game process name> <watcher config> [window title]
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;

static class DiscordWatch
{
    [StructLayout(LayoutKind.Sequential)]
    struct CopyData { public IntPtr Kind; public int Size; public IntPtr Text; }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr FindWindow(string windowClass, string title);
    [DllImport("user32.dll")]
    static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")]
    static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, ref CopyData data, uint flags, uint timeout, out IntPtr result);

    // Rainmeter's documented way for other programs to send it commands
    static void Send(IntPtr rainmeter, string command)
    {
        var data = new CopyData { Kind = (IntPtr)1, Size = (command.Length + 1) * 2, Text = Marshal.StringToHGlobalUni(command) };
        IntPtr result;
        SendMessageTimeout(rainmeter, 0x4A, IntPtr.Zero, ref data, 2, 1000, out result);
        Marshal.FreeHGlobal(data.Text);
    }

    static bool Running(string process)
    {
        var found = Process.GetProcessesByName(process);
        foreach (var p in found) p.Dispose();
        return found.Length > 0;
    }

    static void Main(string[] args)
    {
        if (args.Length < 2) return;
        string game = args[0].EndsWith(".exe", StringComparison.OrdinalIgnoreCase) ? args[0].Substring(0, args[0].Length - 4) : args[0];
        string title = args.Length > 2 ? args[2] : "Discord Overlay";
        bool first;
        using (new Mutex(true, "MinecraftOverlaysDiscordWatch-" + title, out first))
        {
            if (!first) return;   // already watching
            bool shown = false;
            for (int i = 0; ; i++)
            {
                IntPtr rainmeter = FindWindow("DummyRainWClass", null);
                if (rainmeter == IntPtr.Zero || (i % 20 == 0 && !Running(game))) return;
                IntPtr overlay = FindWindow(null, title);
                bool now = overlay != IntPtr.Zero && IsWindowVisible(overlay);
                if (now != shown)
                {
                    shown = now;
                    Send(rainmeter, "!CommandMeasure MeasureWatcher \"Discord(" + (now ? "true" : "false") + ")\" \"" + args[1] + "\"");
                }
                Thread.Sleep(100);
            }
        }
    }
}
