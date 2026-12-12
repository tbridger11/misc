-- Shows the countdown, the stopwatch or both. Whichever is hidden keeps running.

local TABS = 18      -- room for the tabs at the top
local DOWN, UP = 92, 82   -- how tall each part is

function Initialize()
    mode = SKIN:GetVariable('Mode')
    if mode ~= 'down' and mode ~= 'up' then mode = 'both' end
end

local function arrange()
    local green = SKIN:GetVariable('Green')
    for tab, name in pairs({ TabDown = 'down', TabUp = 'up', TabBoth = 'both' }) do
        SKIN:Bang('!SetOption', tab, 'FontColor', name == mode and green or '255,255,255,130')
    end
    SKIN:Bang('!SetVariable', 'Mode', mode)
    SKIN:Bang(mode == 'up' and '!HideMeterGroup' or '!ShowMeterGroup', 'Down')
    SKIN:Bang(mode == 'down' and '!HideMeterGroup' or '!ShowMeterGroup', 'Up')
    SKIN:Bang(mode == 'both' and '!ShowMeter' or '!HideMeter', 'UpLine')
    local top = TABS + (mode == 'both' and DOWN or 0)
    if mode == 'down' then top = 0 end      -- out of the way, so the window isn't taller than it looks
    for meter, y in pairs({ UpLine = 2, HitUp = 4, UpTime = 8, UpStatus = 41, UpReset = 72 }) do
        SKIN:Bang('!SetOption', meter, 'Y', tostring(top + y))
    end
    SKIN:Bang('!SetVariable', 'PanelH', tostring(TABS + (mode ~= 'up' and DOWN or 0) + (mode ~= 'down' and UP or 0) + 1))
    SKIN:Bang('!UpdateMeasure', 'MeasureTimer')     -- it decides when the slider shows
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Choose(name)
    if name == mode then return end
    mode = name
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Mode', mode)
    arrange()
end

function Update()
    arrange()
    return 0
end
