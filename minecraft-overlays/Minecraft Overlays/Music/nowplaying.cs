// Source for nowplaying.exe. Asks Windows what Spotify is playing and prints three lines: artist, song, then playing or paused.
// Prints nothing if Spotify has no song loaded. Other apps are ignored.
using System;
using System.IO;
using System.Text;
using System.Threading;
using Windows.Foundation;
using Windows.Media.Control;

static class NowPlaying
{
    // Wait up to 2 seconds for Windows to answer
    static T Wait<T>(IAsyncOperation<T> request)
    {
        for (int i = 0; i < 400 && request.Status == AsyncStatus.Started; i++) Thread.Sleep(5);
        return request.GetResults();
    }

    static void Main()
    {
        try
        {
            var manager = Wait(GlobalSystemMediaTransportControlsSessionManager.RequestAsync());
            foreach (var session in manager.GetSessions())
            {
                if (session.SourceAppUserModelId.IndexOf("spotify", StringComparison.OrdinalIgnoreCase) < 0) continue;
                var song = Wait(session.TryGetMediaPropertiesAsync());
                if (string.IsNullOrEmpty(song.Title)) continue;
                bool playing = session.GetPlaybackInfo().PlaybackStatus == GlobalSystemMediaTransportControlsSessionPlaybackStatus.Playing;
                using (var output = new StreamWriter(Console.OpenStandardOutput(), new UTF8Encoding(false)))
                    output.Write(song.Artist + "\n" + song.Title + "\n" + (playing ? "playing" : "paused"));
                return;
            }
        }
        catch { }   // Spotify closed while we were asking: print nothing
    }
}
