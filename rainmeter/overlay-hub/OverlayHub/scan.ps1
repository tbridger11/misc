# Lists the overlays in your Skins folder for Overlay Hub. Only reads files, changes nothing.
param([string]$Skins, [string]$Me)
[Console]::OutputEncoding = New-Object Text.UTF8Encoding $false
$Skins = [IO.Path]::GetFullPath($Skins + '\')

# Identifies this run of Rainmeter, so the hub can tell a fresh start from a refresh
$parent = (Get-CimInstance Win32_Process -Filter "ProcessId=$PID").ParentProcessId
$start = (Get-Process -Id $parent -ErrorAction SilentlyContinue).StartTime
"session`t$parent-$(if ($start) { $start.Ticks })"

$files = Get-ChildItem $Skins -Recurse -File -Filter *.ini -ErrorAction SilentlyContinue | Where-Object { $_.FullName.Substring($Skins.Length) -notmatch '(^|\\)@' -and $_.DirectoryName.Length -gt $Skins.Length }
foreach ($group in $files | Group-Object DirectoryName | Sort-Object Name) {
    $config = $group.Name.Substring($Skins.Length)
    if ($config -eq $Me -or $config -match '(^|\\)Load All$|^Blocky( Overlays\\)?Settings$') { continue }
    $names = @($group.Group | Sort-Object Name | ForEach-Object Name)
    $watcher = $names | Where-Object { $_ -in 'GameWatcher.ini', 'MinecraftWatcher.ini' } | Select-Object -First 1    # the second is its old name
    if ($watcher) {
        $list = Select-String -LiteralPath "$($group.Name)\$watcher" -Pattern '^Overlays=(.+)$' | Select-Object -First 1
        "watcher`t$config`t$($list.Matches[0].Groups[1].Value.Trim())`t$watcher"
    }
    else { "overlay`t$config`t$($names -join '|')" }
}
