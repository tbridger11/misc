// Source for hubkey.exe. Listens for one keyboard shortcut and tells Overlay Hub to open or hide.
// It asks Windows for that shortcut only, so it can't see anything else you type, and never goes online.
// It closes itself when Rainmeter closes.
// Use: hubkey.exe "Ctrl+Alt+Shift+H" <hub config>
using System;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Windows.Forms;

static class HubKey
{
    [StructLayout(LayoutKind.Sequential)]
    struct CopyData { public IntPtr Kind; public int Size; public IntPtr Text; }
    [StructLayout(LayoutKind.Sequential)]
    struct Message { public IntPtr Window; public uint Id; public IntPtr W; public IntPtr L; public uint Time; public int X; public int Y; }
    [StructLayout(LayoutKind.Sequential)]
    struct Box { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct Spot { public int X, Y; }
    delegate bool EachWindow(IntPtr window, IntPtr extra);

    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr window, int id);
    [DllImport("user32.dll")] static extern bool PeekMessage(out Message message, IntPtr window, uint first, uint last, uint remove);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string windowClass, string title);
    [DllImport("user32.dll")] static extern bool EnumWindows(EachWindow each, IntPtr extra);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr window, StringBuilder text, int size);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, StringBuilder text, int size);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Box box);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Spot spot);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, ref CopyData data, uint flags, uint timeout, out IntPtr result);

    // Rainmeter's documented way for other programs to send it commands
    static void Send(string command)
    {
        IntPtr rainmeter = FindWindow("DummyRainWClass", null), result;
        if (rainmeter == IntPtr.Zero) return;
        var data = new CopyData { Kind = (IntPtr)1, Size = (command.Length + 1) * 2, Text = Marshal.StringToHGlobalUni(command) };
        SendMessageTimeout(rainmeter, 0x4A, IntPtr.Zero, ref data, 2, 1000, out result);
        Marshal.FreeHGlobal(data.Text);
    }

    static IntPtr FindHub(string config)
    {
        IntPtr hub = IntPtr.Zero;
        EnumWindows((window, extra) =>
        {
            var text = new StringBuilder(600);
            GetClassName(window, text, 600);
            if (text.ToString() != "RainmeterMeterWindow") return true;
            GetWindowText(window, text, 600);
            if (text.ToString().IndexOf("\\" + config + "\\", StringComparison.OrdinalIgnoreCase) < 0) return true;
            hub = window;
            return false;
        }, IntPtr.Zero);
        return hub;
    }

    // Can you actually see it, or is it hidden or behind another window?
    static bool InView(IntPtr hub)
    {
        Box b;
        if (!IsWindowVisible(hub) || !GetWindowRect(hub, out b)) return false;
        int middle = (b.Left + b.Right) / 2;
        foreach (var spot in new[] { new Spot { X = b.Left + 30, Y = b.Top + 20 }, new Spot { X = middle, Y = b.Top + 25 }, new Spot { X = middle, Y = (b.Top + b.Bottom) / 2 }, new Spot { X = middle, Y = b.Bottom - 20 } })
            if (WindowFromPoint(spot) != hub) return false;
        return true;
    }

    static bool Read(string shortcut, out uint modifiers, out uint key)
    {
        modifiers = 0x4000;   // don't repeat while held
        key = 0;
        foreach (var part in shortcut.Split('+'))
        {
            string name = part.Trim();
            if (name.Equals("Alt", StringComparison.OrdinalIgnoreCase)) modifiers |= 1;
            else if (name.Equals("Ctrl", StringComparison.OrdinalIgnoreCase)) modifiers |= 2;
            else if (name.Equals("Shift", StringComparison.OrdinalIgnoreCase)) modifiers |= 4;
            else if (name.Equals("Win", StringComparison.OrdinalIgnoreCase)) modifiers |= 8;
            else
            {
                Keys k;
                if (name.Length == 1 && char.IsDigit(name[0])) name = "D" + name;
                if (!Enum.TryParse(name, true, out k)) return false;
                key = (uint)k;
            }
        }
        return key != 0;
    }

    static void Main(string[] args)
    {
        if (args.Length < 2) return;
        SetProcessDPIAware();
        string command = "!CommandMeasure MeasureHub \"{0}\" \"" + args[1] + "\"";
        using (var replace = new EventWaitHandle(false, EventResetMode.AutoReset, "OverlayHubKey-Replace"))
        using (var only = new Mutex(false, "OverlayHubKey"))
        {
            // Take over from an older copy, so a changed shortcut works after a refresh
            bool mine = false;
            for (int i = 0; i < 20 && !mine; i++)
            {
                try { mine = only.WaitOne(i == 0 ? 0 : 150); } catch (AbandonedMutexException) { mine = true; }
                if (!mine) replace.Set();
            }
            if (!mine) return;
            replace.Reset();

            uint modifiers, key;
            if (args[0].Trim() == "") { only.ReleaseMutex(); return; }
            if (!Read(args[0], out modifiers, out key) || !RegisterHotKey(IntPtr.Zero, 1, modifiers, key))
            {
                Send(string.Format(command, "ShortcutFailed()"));
                only.ReleaseMutex();
                return;
            }
            for (int i = 1; !replace.WaitOne(30); i++)
            {
                if (i % 60 == 0 && FindWindow("DummyRainWClass", null) == IntPtr.Zero) break;
                Message m;
                while (PeekMessage(out m, IntPtr.Zero, 0x312, 0x312, 1))
                {
                    IntPtr hub = FindHub(args[1]);
                    if (hub == IntPtr.Zero) Send("!ActivateConfig \"" + args[1] + "\" \"OverlayHub.ini\"");
                    else Send(string.Format(command, "Shortcut(" + (InView(hub) ? "true" : "false") + ")"));
                }
            }
            UnregisterHotKey(IntPtr.Zero, 1);
            only.ReleaseMutex();
        }
    }
}
