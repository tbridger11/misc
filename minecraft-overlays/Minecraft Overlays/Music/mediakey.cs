// Source for mediakey.exe. Presses one media key, like the ones on a keyboard, then exits.
// Use: mediakey.exe play | next | prev
using System;
using System.Runtime.InteropServices;

static class MediaKey
{
    [DllImport("user32.dll")]
    static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);

    static void Main(string[] args)
    {
        byte key;
        switch (args.Length > 0 ? args[0] : "")
        {
            case "play": key = 0xB3; break;
            case "next": key = 0xB0; break;
            case "prev": key = 0xB1; break;
            default: return;
        }
        keybd_event(key, 0, 1, UIntPtr.Zero);      // press
        keybd_event(key, 0, 1 | 2, UIntPtr.Zero);  // release
    }
}
