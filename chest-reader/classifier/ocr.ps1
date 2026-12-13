# Reads the text in every picture in a folder with Windows' own text reader. Nothing is sent online.
param([Parameter(Mandatory)][string]$Folder)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$asTask = [WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' } | Select-Object -First 1
function Wait-For($operation, $type) { $task = $asTask.MakeGenericMethod($type).Invoke($null, @($operation)); $task.Wait(); $task.Result }

$reader = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if (-not $reader) { exit 3 }    # no text reader installed for any of your languages
foreach ($picture in Get-ChildItem -LiteralPath $Folder -Filter *.png | Sort-Object Name) {
    $file = Wait-For ([Windows.Storage.StorageFile]::GetFileFromPathAsync($picture.FullName)) ([Windows.Storage.StorageFile])
    $stream = Wait-For ($file.OpenAsync('Read')) ([Windows.Storage.Streams.IRandomAccessStream])
    $decoder = Wait-For ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $bitmap = Wait-For ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $result = Wait-For ($reader.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])
    $angle = if ($null -eq $result.TextAngle) { 0 } else { $result.TextAngle }    # it straightens tilted writing before measuring it
    [string]::Format([cultureinfo]::InvariantCulture, "picture`t{0}`t{1}", $picture.BaseName, $angle)
    foreach ($line in $result.Lines) { foreach ($word in $line.Words) { $b = $word.BoundingRect; "$([int]$b.X)`t$([int]$b.Y)`t$([int]$b.Width)`t$([int]$b.Height)`t$($word.Text)" } }
    $stream.Dispose()
}
