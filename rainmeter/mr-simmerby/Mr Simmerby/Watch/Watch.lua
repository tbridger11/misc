-- gamewatch.exe calls Playing() every 2 seconds while a game is open. The value is how many seconds it has been open

local QUIET = 7      -- seconds without a call before the game counts as closed

function Initialize()
    started, heard, gameName, gameX, gameY, beat, told = nil, 0, nil, nil, nil, 0, nil
end

-- For Mr Simmerby: the time, and whether a game is open
local function tell(open)
    local now = os.time()
    if open == told and now - beat < 2 then return end
    local f = io.open(SKIN:GetVariable('SETTINGSPATH') .. 'MrSimmerby-game.txt', 'w')
    if not f then return end
    f:write(now, '\t', open and 1 or 0)
    f:close()
    told, beat = open, now
end

-- "since" is when the game was opened, in seconds since 1970. x and y are the corner of the monitor it's on
function Playing(since, isMinecraft, x, y, name)
    started, heard = since, os.time()
    tell(true)
    if name and name ~= gameName then
        gameName = name
        SKIN:Bang('!SetVariable', 'GameName', name)
    end
    if x and (x ~= gameX or y ~= gameY) then
        gameX, gameY = x, y
        SKIN:Bang('!SetVariable', 'GameScreen', x .. ',' .. y)
    end
    SKIN:Bang('!UpdateMeasure', 'MeasurePlay')
end

function Update()
    local now = os.time()
    if started and now - heard > QUIET then started = nil end
    tell(started ~= nil)
    return started and math.max(1, now - started) or 0
end
