// Source for shoo.exe. Runs only while Mr Simmerby is on the screen, and does two things:
// - listens for the one shortcut that sends him away. It asks Windows for that shortcut alone, so it can't see
//   anything else you type
// - marks his own window so it can't take focus, and so every click goes through it while a game is open. Rainmeter
//   does this too, but only after the mouse has moved over him, which could lose a click
// While no game is open and nothing is full screen, he can be played with: then it also tells him where the mouse
// pointer is while it's over his window. It never reads the buttons or the keyboard, and keeps nothing
// It doesn't look at games or go online.
// It closes itself when he leaves or Rainmeter closes.
// Use: shoo.exe <skin file> <skin config> "Ctrl+Alt+Shift+S" <file that exists while he can be touched>
// Build: csc /target:winexe /optimize shoo.cs
using System;
using System.Runtime.InteropServices;
using System.Threading;

static class Shoo
{
    [StructLayout(LayoutKind.Sequential)]
    struct CopyData { public IntPtr Kind; public int Size; public IntPtr Text; }
    [StructLayout(LayoutKind.Sequential)]
    struct Message { public IntPtr Window; public uint Id; public IntPtr W; public IntPtr L; public uint Time; public int X; public int Y; }

    [StructLayout(LayoutKind.Sequential)]
    struct Box { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct Spot { public int X, Y; }
    [StructLayout(LayoutKind.Sequential)]
    struct Monitor { public int Size; public Box All, Work; public uint Flags; }

    [DllImport("user32.dll")] static extern bool GetCursorPos(out Spot spot);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Box box);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, System.Text.StringBuilder name, int size);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr window, uint otherwise);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr monitor, ref Monitor info);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr window, int id, uint modifiers, uint key);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr window, int id);
    [DllImport("user32.dll")] static extern int GetMessage(out Message message, IntPtr window, uint first, uint last);
    [DllImport("user32.dll")] static extern IntPtr SetTimer(IntPtr window, IntPtr id, uint milliseconds, IntPtr call);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindow(string windowClass, string title);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string windowClass, string title);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr w, ref CopyData data, uint flags, uint timeout, out IntPtr result);

    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr window, int index);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr window, int index, int value);

    const int ExtendedStyle = -20, ClicksGoThrough = 0x20, NeverTakesFocus = 0x8000000;

    // Whether something like a game or a film fills his monitor. The desktop itself doesn't count
    static bool FullScreenInFront(IntPtr him)
    {
        IntPtr front = GetForegroundWindow();
        var name = new System.Text.StringBuilder(64);
        GetClassName(front, name, 64);
        if (front == IntPtr.Zero || name.ToString() == "Progman" || name.ToString() == "WorkerW") return false;
        var info = new Monitor { Size = Marshal.SizeOf(typeof(Monitor)) };
        Box box;
        IntPtr monitor = MonitorFromWindow(him, 2);
        if (MonitorFromWindow(front, 2) != monitor || !GetMonitorInfo(monitor, ref info) || !GetWindowRect(front, out box)) return false;
        return box.Left <= info.All.Left && box.Top <= info.All.Top && box.Right >= info.All.Right && box.Bottom >= info.All.Bottom;
    }

    static void Mark(IntPtr skin, bool touchable)
    {
        int style = GetWindowLong(skin, ExtendedStyle), wanted = (touchable ? style & ~ClicksGoThrough : style | ClicksGoThrough) | NeverTakesFocus;
        if (style != wanted) SetWindowLong(skin, ExtendedStyle, wanted);
    }

    // Rainmeter's documented way for other programs to send it commands
    static void Send(IntPtr skin, string command)
    {
        uint owner, process;
        GetWindowThreadProcessId(skin, out owner);
        IntPtr rainmeter = IntPtr.Zero, result;
        while ((rainmeter = FindWindowEx(IntPtr.Zero, rainmeter, "DummyRainWClass", null)) != IntPtr.Zero)
        {
            GetWindowThreadProcessId(rainmeter, out process);
            if (process == owner) break;
        }
        if (rainmeter == IntPtr.Zero) return;
        var data = new CopyData { Kind = (IntPtr)1, Size = (command.Length + 1) * 2, Text = Marshal.StringToHGlobalUni(command) };
        SendMessageTimeout(rainmeter, 0x4A, IntPtr.Zero, ref data, 2, 1000, out result);
        Marshal.FreeHGlobal(data.Text);
    }

    static bool Read(string shortcut, out uint modifiers, out uint key)
    {
        modifiers = 0x4000;    // holding it down only counts once
        key = 0;
        foreach (string part in shortcut.ToUpperInvariant().Split('+'))
        {
            string name = part.Trim();
            int number;
            if (name == "ALT") modifiers |= 1;
            else if (name == "CTRL") modifiers |= 2;
            else if (name == "SHIFT") modifiers |= 4;
            else if (name.Length == 1 && (name[0] >= 'A' && name[0] <= 'Z' || name[0] >= '0' && name[0] <= '9')) key = name[0];
            else if (name.StartsWith("F") && int.TryParse(name.Substring(1), out number) && number >= 1 && number <= 24) key = (uint)(0x6F + number);
            else return false;
        }
        return key != 0 && (modifiers & 3) != 0;    // needs Ctrl or Alt, so it can't take a key you play with
    }

    static void Main(string[] args)
    {
        uint modifiers, key;
        if (args.Length < 3) return;
        SetProcessDPIAware();
        string flag = args.Length > 3 ? args[3] : null, told = null;
        bool first;
        using (new Mutex(true, "MrSimmerbyShoo-" + args[0].ToLowerInvariant().Replace('\\', '-'), out first))
        {
            if (!first) return;
            IntPtr him = FindWindow("RainmeterMeterWindow", args[0]);
            if (him == IntPtr.Zero) return;
            Send(him, "!ClickThrough 0 \"" + args[1] + "\"");    // or Rainmeter keeps taking the mark off again. Simmerby.lua turns this on next time
            Mark(him, false);
            bool listening = Read(args[2], out modifiers, out key) && RegisterHotKey(IntPtr.Zero, 1, modifiers, key);
            SetTimer(IntPtr.Zero, IntPtr.Zero, 30, IntPtr.Zero);
            Message message;
            while (GetMessage(out message, IntPtr.Zero, 0, 0) > 0)
            {
                IntPtr skin = FindWindow("RainmeterMeterWindow", args[0]);
                if (skin == IntPtr.Zero) break;
                bool touchable = flag != null && System.IO.File.Exists(flag) && !FullScreenInFront(skin);
                Mark(skin, touchable);
                Spot spot;
                Box box;
                string now = "-1,-1";
                if (touchable && GetCursorPos(out spot) && GetWindowRect(skin, out box)
                    && spot.X >= box.Left && spot.X < box.Right && spot.Y >= box.Top && spot.Y < box.Bottom)
                    now = (spot.X - box.Left) + "," + (spot.Y - box.Top);
                if (now != told && (now != "-1,-1" || told != null))
                {
                    told = now;
                    Send(skin, "!CommandMeasure MeasureSimmerby \"Mouse(" + now + ")\" \"" + args[1] + "\"");
                }
                if (message.Id == 0x312) Send(skin, "!CommandMeasure MeasureSimmerby \"Shoo()\" \"" + args[1] + "\"");
            }
            if (listening) UnregisterHotKey(IntPtr.Zero, 1);
        }
    }
}
