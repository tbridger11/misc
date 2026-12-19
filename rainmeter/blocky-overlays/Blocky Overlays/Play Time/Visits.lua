-- Decides when Mr Simmerby drops in. Reads how long the game has been open from the timer, once a second.
-- He comes when FirstVisit is reached, then again after every Every minutes, a bit bolder each time.

local BOLDEST = 5

function Initialize()
    file = SKIN:GetVariable('SETTINGSPATH') .. 'BlockyOverlays-visits.txt'
    game, visiting = nil, nil
end

local function number(name, default) return math.max(0, tonumber(SKIN:GetVariable(name)) or default) end

-- Remembers this game's visits, so a Rainmeter restart doesn't start them all over again
local function save()
    local f = io.open(file, 'w')
    if not f then return end
    f:write(table.concat({ game.started, game.last or '-', game.shoos }, '\t'), '\n')
    f:close()
end

local function open(started)
    game = { started = started, shoos = 0 }
    local f = io.open(file, 'r')
    if not f then return end
    local was, last, shoos = (f:read('*l') or ''):match('^(%d+)\t([%d-]+)\t(%d+)$')
    f:close()
    if was and math.abs(tonumber(was) - started) <= 5 then game.last, game.shoos = tonumber(last), tonumber(shoos) end
end

local function where() return SKIN:GetVariable('Visitor', ''):match('^(.-)|(.+)$') end

local function loaded(config)
    local f, section = io.open(SKIN:GetVariable('SETTINGSPATH') .. 'Rainmeter.ini', 'rb'), nil
    if not f then return false end
    local text = f:read('*a'):gsub('%z', '')      -- it's UTF-16, so drop the empty halves
    f:close()
    for line in text:gmatch('[^\r\n]+') do
        section = line:match('^%[(.+)%]') or section
        if section and section:lower() == config:lower() and line:match('^Active=[1-9]') then return true end
    end
    return false
end

local function visit(played, first, every)
    local config, skin = where()
    if not config or loaded(config) then return end      -- he's already here, for a preview
    local level = 1 + math.floor((played - first) / every) - game.shoos
    local screen, side = SKIN:GetVariable('VisitorScreen', ''), SKIN:GetVariable('Side')
    if screen == '' then screen = 'auto:' .. SKIN:GetVariable('GameScreen', '') end
    local order = table.concat({ math.max(1, math.min(BOLDEST, level)), string.format('%.2f', math.min(1, played / (first + 4 * every))), os.time(),
        SKIN:GetVariable('CURRENTCONFIG'), screen, side }, '|')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Order', order, SKIN:GetVariable('SKINSPATH') .. config .. '\\' .. skin)
    SKIN:Bang('!ActivateConfig', config, skin)
    visiting, game.last = os.time(), played
    save()
end

-- He calls this as he goes. Sending him away makes him one step shyer next time
function Gone(shooed)
    visiting = nil
    if shooed and game then
        game.shoos = math.min(BOLDEST, game.shoos + 1)
        save()
    end
end

local function leave()
    if visiting and os.time() - visiting < 60 then SKIN:Bang('!CommandMeasure', 'MeasureSimmerby', 'Leave()', (where())) end
    visiting = nil
end

function Update()
    local played = SKIN:GetMeasure('MeasurePlay'):GetValue()
    local on = SKIN:GetVariable('Visits') == '1'
    if played <= 0 then
        if game then leave() end
        game = nil
        return 0
    end
    local started = os.time() - played
    if not game or math.abs(game.started - started) > 5 then open(started) end
    if not on then
        leave()
        return 0
    end
    if visiting and os.time() - visiting > 60 then visiting = nil end
    local first, every = number('FirstVisit', 120) * 60, math.max(20, number('Every', 30) * 60)
    local due = math.max(first, game.last and game.last + every or 0)
    if not visiting and played >= due then visit(played, first, every) end
    return 0
end
