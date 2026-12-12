-- Runs once a second. MeasureGame is 1 while the game is running and -1 when it isn't.

local LONGEST = 15   -- seconds to stay out of Discord's way before coming back anyway

function Initialize()
    wasOpen = nil
    ticks = 0
    hiddenUntil = nil   -- set while making room for a Discord pop-up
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

local function startDiscordWatch()
    if SKIN:GetVariable('HideForDiscord') ~= '1' then return end
    SKIN:Bang('["' .. SKIN:MakePathAbsolute('discordwatch.exe') .. '" "' .. SKIN:GetVariable('Game') .. '" "' .. SKIN:GetVariable('CURRENTCONFIG') .. '"]')
end

-- discordwatch.exe calls this when Discord's in-game overlay appears and disappears
function Discord(showing)
    if not wasOpen then return end
    if showing then
        hiddenUntil = os.time() + LONGEST
        all('!HideFade')
    elseif hiddenUntil then
        hiddenUntil = nil
        all('!ShowFade')
    end
end

function Update()
    local open = SKIN:GetMeasure('MeasureGame'):GetValue() == 1
    ticks = ticks + 1
    if open and not wasOpen then startDiscordWatch() end
    if wasOpen ~= nil and open ~= wasOpen then
        hiddenUntil = nil
        all(open and '!ShowFade' or '!HideFade')
        checkSongs(open)
    elseif ticks <= 5 and not hiddenUntil then
        -- Repeat for the first few seconds, as other overlays may still be loading
        all(open and '!Show' or '!Hide')
        checkSongs(open)
    end
    if hiddenUntil and os.time() >= hiddenUntil then
        hiddenUntil = nil
        if open then all('!ShowFade') end
    end
    wasOpen = open
    return open and 1 or 0
end
