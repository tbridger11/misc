-- Reads and writes the settings at the top of Watch.ini, and tells Watch straight away if it's loaded

local FIRST = { 15, 30, 45, 60, 90, 120, 150, 180, 240, 300, 360, 480 }      -- minutes of play before the first visit

function Initialize()
    watch = SKIN:GetVariable('Watch')
    path = SKIN:GetVariable('SKINSPATH') .. watch .. '\\Watch.ini'
    level = 0
end

local function lines(file)
    local f = io.open(file, 'rb')
    if not f then return function() end end
    local text = f:read('*a'):gsub('%z', '')      -- Rainmeter.ini is UTF-16, so drop the empty halves
    f:close()
    return text:gmatch('[^\r\n]+')
end

local function read(key, default)
    for line in lines(path) do
        local value = line:match('^' .. key .. '=(.*)$')
        if value then return value end
    end
    return default
end

local function loaded(config)
    local section
    for line in lines(SKIN:GetVariable('SETTINGSPATH') .. 'Rainmeter.ini') do
        section = line:match('^%[(.+)%]') or section
        if section and section:lower() == config:lower() and line:match('^Active=[1-9]') then return true end
    end
    return false
end

local function save(key, value)
    SKIN:Bang('!WriteKeyValue', 'Variables', key, value, path)
    if loaded(watch) then SKIN:Bang('!SetVariable', key, value, watch)
    else SKIN:Bang('!ActivateConfig', watch, 'Watch.ini') end
end

local function time(minutes)
    local h, m = math.floor(minutes / 60), math.floor(minutes % 60)
    return (h > 0 and h .. 'h' or '') .. ((m > 0 or h == 0) and m .. (h > 0 and '' or 'm') or '')
end

local function render()
    local function set(key, text) SKIN:Bang('!SetOption', 'Value' .. key, 'Text', text) end
    for _, key in ipairs({ 'Visits', 'Breaks', 'Recap', 'Apps' }) do set(key, read(key, '1') == '1' and 'on' or 'off') end
    set('First', time(tonumber(read('FirstVisit')) or 120))
    set('Every', time(tonumber(read('BreakEvery')) or 120))
    local screen = read('VisitorScreen', '')
    set('Screen', screen == '' and 'auto' or screen)
    set('Side', read('Side', 'right'))
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Toggle(key)
    save(key, read(key, '1') == '1' and '0' or '1')
    render()
end

-- To the next time up or down, even if the one in the file isn't in the list
function First(change)
    local now = tonumber(read('FirstVisit')) or 120
    for i = 1, #FIRST do
        local n = FIRST[change > 0 and i or #FIRST + 1 - i]
        if (n - now) * change > 0 then save('FirstVisit', tostring(n)) break end
    end
    render()
end

function Break(change)
    local now = tonumber(read('BreakEvery')) or 120
    save('BreakEvery', tostring(math.max(30, math.min(240, math.floor(now / 30 + 0.5) * 30 + change * 30))))
    render()
end

-- One he isn't on the game's, then each monitor in turn
function Screen()
    local nextOne = (tonumber(read('VisitorScreen', '')) or 0) + 1
    local function corner(n) return SKIN:ReplaceVariables('#SCREENAREAX@' .. n .. '#,#SCREENAREAY@' .. n .. '#') end
    if nextOne > 1 and corner(nextOne) == corner(1) then nextOne = '' end      -- Rainmeter gives monitor 1 for any that don't exist
    save('VisitorScreen', tostring(nextOne))
    render()
end

function Side()
    save('Side', read('Side', 'right') == 'right' and 'left' or 'right')
    render()
end

local function show(order)
    local config, skin = read('Visitor'):match('^(.-)|(.+)$')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Order', table.concat(order, '|'), SKIN:GetVariable('SKINSPATH') .. config .. '\\' .. skin)
    SKIN:Bang('!ActivateConfig', config, skin)
    return config
end

local function screenNow()
    local screen = read('VisitorScreen', '')
    return screen ~= '' and screen or 'auto:'
end

-- Each click is the next visit, from shy to bold
function Preview()
    level = level % 5 + 1
    local heat, side = string.format('%.2f', (level + 3) / 8), read('Side', 'right')
    local config = read('Visitor'):match('^(.-)|')
    if loaded(config) then
        SKIN:Bang('!CommandMeasure', 'MeasureSimmerby', string.format("Again(%d,%s,'%s','%s')", level, heat, screenNow(), side), config)
    else
        show({ level, heat, os.time(), '', screenNow(), side })
    end
end

-- Shows the break reminder now
function Remind()
    if not loaded(read('Visitor'):match('^(.-)|')) then show({ 6, '0.60', os.time(), '', '1', read('Side', 'right'), 'this is a preview' }) end
end

function Recap()
    local config, skin = read('Weekly'):match('^(.-)|(.+)$')
    SKIN:Bang('!ActivateConfig', config, skin)
end

function Update()
    render()
    return 0
end
