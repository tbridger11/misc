// Source for shoo.exe. Runs only while Mr Simmerby is on the screen, and does two things:
// - listens for the one shortcut that sends him away. It asks Windows for that shortcut alone, so it can't see
//   anything else you type
// - marks his own window so every click goes through it and it can't take focus. Rainmeter does this too, but only
//   after the mouse has moved over him, which could lose a click
// It doesn't look at games or go online.
// It closes itself when he leaves or Rainmeter closes.
// Use: shoo.exe <skin file> <skin config> "Ctrl+Alt+Shift+S"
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

    static void LetClicksThrough(IntPtr skin)
    {
        int style = GetWindowLong(skin, ExtendedStyle), wanted = style | ClicksGoThrough | NeverTakesFocus;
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
        bool first;
        using (new Mutex(true, "BlockyOverlaysShoo-" + args[0].ToLowerInvariant().Replace('\\', '-'), out first))
        {
            if (!first) return;
            IntPtr him = FindWindow("RainmeterMeterWindow", args[0]);
            if (him == IntPtr.Zero) return;
            Send(him, "!ClickThrough 0 \"" + args[1] + "\"");    // or Rainmeter keeps taking the mark off again. Simmerby.lua turns this on next time
            LetClicksThrough(him);
            bool listening = Read(args[2], out modifiers, out key) && RegisterHotKey(IntPtr.Zero, 1, modifiers, key);
            SetTimer(IntPtr.Zero, IntPtr.Zero, 100, IntPtr.Zero);
            Message message;
            while (GetMessage(out message, IntPtr.Zero, 0, 0) > 0)
            {
                IntPtr skin = FindWindow("RainmeterMeterWindow", args[0]);
                if (skin == IntPtr.Zero) break;
                LetClicksThrough(skin);
                if (message.Id == 0x312) Send(skin, "!CommandMeasure MeasureSimmerby \"Shoo()\" \"" + args[1] + "\"");
            }
            if (listening) UnregisterHotKey(IntPtr.Zero, 1);
        }
    }
}
