-- Runs once a second. MeasureGame is 1 while the game is running and -1 when it isn't.

function Initialize()
    wasOpen = nil
    ticks = 0
end

local function all(bang)
    for name in SKIN:GetVariable('Overlays'):gmatch('[^|]+') do
        SKIN:Bang(bang, name)
    end
end

-- The music overlay only checks for songs while it's showing
local function checkSongs(open)
    SKIN:Bang(open and '!EnableMeasure' or '!DisableMeasure', 'MeasureTick', SKIN:GetVariable('Music'))
end

function Update()
    local open = SKIN:GetMeasure('MeasureGame'):GetValue() == 1
    ticks = ticks + 1
    if wasOpen ~= nil and open ~= wasOpen then
        all(open and '!ShowFade' or '!HideFade')
        checkSongs(open)
    elseif ticks <= 5 then
        -- Repeat for the first few seconds, as other overlays may still be loading
        all(open and '!Show' or '!Hide')
        checkSongs(open)
    end
    wasOpen = open
    return open and 1 or 0
end
