-- gamewatch.exe calls Playing() every 2 seconds while a game is open. When the calls stop, the game has closed.

local QUIET = 7    -- seconds without a call before hiding
local GAP = 2      -- pixels between this and another overlay

function Initialize()
    started, heard, minecraft = nil, 0, false
    ticks, spotX, spotY = 0, nil, nil
end

local function lines(path)
    local f = io.open(path, 'rb')
    if not f then return function() end end
    local text = f:read('*a'):gsub('%z', '')      -- Rainmeter.ini is UTF-16, so drop the empty halves
    f:close()
    return text:gmatch('[^\r\n]+')
end

-- Copies the look of the main timer, so a colour picked in the settings panel works here too
local function copyLook()
    for line in lines(SKIN:GetVariable('SKINSPATH') .. SKIN:GetVariable('Match')) do
        local key, value = line:match('^(%a+)=([%d,]+)%s*$')
        if key == 'Green' or key == 'Solid' then SKIN:Bang('!SetVariable', key, value) end
    end
end

-- The other overlays that are showing, as boxes to stay clear of
local function inTheWay()
    local settings, section, loaded, boxes = SKIN:GetVariable('SETTINGSPATH'), nil, {}, {}
    for line in lines(settings .. 'Rainmeter.ini') do
        section = line:match('^%[(.+)%]') or section
        local active = line:match('^Active=(%d+)')
        if active and section then loaded[section:lower()] = active ~= '0' end
    end
    -- In other games the watcher has hidden them, so the corner is free
    if not minecraft and loaded[SKIN:GetVariable('Watcher'):lower()] then return boxes end
    for line in lines(settings .. 'BlockyOverlays.txt') do
        local name, x, y, w, h = line:match('^(.-)\t(%-?%d+)\t(%-?%d+)\t(%d+)\t(%d+)\t')
        if name and loaded[name:lower()] then
            boxes[#boxes + 1] = { x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h) }
        end
    end
    table.sort(boxes, function(a, b) return a.x < b.x end)
    return boxes
end

-- The chosen top corner, or the first space beside whatever is already there
local function place()
    local function corner(name)
        local screen = '@' .. SKIN:GetVariable('Monitor')
        return tonumber((SKIN:ReplaceVariables('#' .. name .. screen .. '#'))) or tonumber(SKIN:GetVariable(name)) or 0
    end
    local left, y = corner('WORKAREAX'), corner('WORKAREAY')
    local w, h, right = SKIN:GetW(), SKIN:GetH(), SKIN:GetVariable('Side') == 'right'
    local x = right and left + corner('WORKAREAWIDTH') - w or left
    y, width = y + (tonumber(SKIN:GetVariable('Down')) or 0), w
    local boxes = inTheWay()
    for n = 1, #boxes do
        local b = boxes[right and #boxes + 1 - n or n]
        if x < b.x + b.w and b.x < x + w and y < b.y + b.h and b.y < y + h then x = right and b.x - w - GAP or b.x + b.w + GAP end
    end
    if x ~= spotX or y ~= spotY then
        spotX, spotY = x, y
        SKIN:Bang('!Move', tostring(x), tostring(y))
    end
end

-- "since" is when the game was opened, in seconds since 1970. x and y are the corner of the monitor it's on
function Playing(since, isMinecraft, x, y)
    if x and (x ~= gameX or y ~= gameY) then
        gameX, gameY = x, y
        SKIN:Bang('!SetVariable', 'GameScreen', x .. ',' .. y)      -- Visits.lua uses this
    end
    local new = not started
    started, heard, minecraft = since, os.time(), isMinecraft
    if new then
        ticks = 0
        copyLook()
        SKIN:Bang('!UpdateMeasure', 'MeasurePlay')
        SKIN:Bang('!UpdateMeter', '*')
        SKIN:Bang('!Redraw')
        SKIN:Bang('!ShowFade')
    end
end

function Update()
    local now = os.time()
    if started and now - heard > QUIET then
        started = nil
        SKIN:Bang('!HideFade')
    end
    if not started then return 0 end
    local t = math.max(0, now - started)
    local h, m, s = math.floor(t / 3600), math.floor(t % 3600 / 60), t % 60
    SKIN:Bang('!SetOption', 'MeterTime', 'Text', h > 0 and string.format('%d:%02d:%02d', h, m, s) or string.format('%02d:%02d', m, s))
    if ticks % 5 == 0 then copyLook() end
    if ticks % 5 == 0 or SKIN:GetW() ~= width then place() end
    ticks = ticks + 1
    return t
end
