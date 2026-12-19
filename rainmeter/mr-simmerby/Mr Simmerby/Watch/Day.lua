-- Keeps count of how long the PC has been on today and how long each game has been played and
-- each AI app and code editor has been open, both only on this PC
-- in MrSimmerby-days.txt. Asks Mr Simmerby for a break reminder, and shows the Sunday evening summary.

local KEEP = 15        -- days of history
local ASLEEP = 60      -- a gap longer than this means the PC was asleep or off, so it isn't counted
local EVENING = 17     -- the summary can show from this hour on Sundays

local function today(back) return os.date('%Y-%m-%d', os.time() - (back or 0) * 86400 + shift) end

local function number(name, default) return tonumber(SKIN:GetVariable(name)) or default end

function Initialize()
    shift = number('ClockShift', 0)      -- only the tests set this, to pretend it's Sunday
    file = SKIN:GetVariable('SETTINGSPATH') .. 'MrSimmerby-days.txt'
    days, shown, last, saved, launched = {}, '', os.time(), os.time(), 0
    open, openAt = {}, 0
    local f = io.open(file, 'r')
    if not f then return end
    for line in f:lines() do
        local kind, date, a, b = line:match('^(%a)\t([%d-]+)\t?([^\t]*)\t?([^\t]*)$')
        if kind == 'U' then days[date] = days[date] or { games = {} } days[date].up, days[date].break_at = tonumber(a) or 0, tonumber(b) or 0
        elseif kind == 'A' then days[date] = days[date] or { games = {} } days[date].apps = days[date].apps or {} days[date].apps[a] = tonumber(b) or 0
        elseif kind == 'G' then days[date] = days[date] or { games = {} } days[date].games[a] = tonumber(b) or 0
        elseif kind == 'S' then shown = date end
    end
    f:close()
end

local function save()
    local f = io.open(file, 'w')
    if not f then return end
    local oldest = today(KEEP)
    for date, d in pairs(days) do
        if date >= oldest then
            f:write(table.concat({ 'U', date, math.floor(d.up or 0), math.floor(d.break_at or 0) }, '\t'), '\n')
            for name, seconds in pairs(d.apps or {}) do f:write(table.concat({ 'A', date, name, math.floor(seconds) }, '\t'), '\n') end
            for name, seconds in pairs(d.games) do f:write(table.concat({ 'G', date, name, math.floor(seconds) }, '\t'), '\n') end
        end
    end
    if shown ~= '' then f:write('S\t', shown, '\n') end
    f:close()
    saved = os.time()
end

local function loaded(config)
    local f, section = io.open(SKIN:GetVariable('SETTINGSPATH') .. 'Rainmeter.ini', 'rb'), nil
    if not f then return false end
    local text = f:read('*a'):gsub('%z', '')
    f:close()
    for line in text:gmatch('[^\r\n]+') do
        section = line:match('^%[(.+)%]') or section
        if section and section:lower() == config:lower() and line:match('^Active=[1-9]') then return true end
    end
    return false
end

local function length(seconds)
    local h, m = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
    return h > 0 and h .. 'h ' .. m .. 'm' or m .. 'm'
end

-- Mr Simmerby brings a mug. Returns false if he's already on the screen
local function remind(up)
    local config, skin = SKIN:GetVariable('Visitor', ''):match('^(.-)|(.+)$')
    if not config or loaded(config) then return false end
    local screen = SKIN:GetVariable('VisitorScreen', '')
    if screen == '' then
        screen = SKIN:GetMeasure('MeasurePlay'):GetValue() > 0 and 'auto:' .. SKIN:GetVariable('GameScreen', '') or '1'
    end
    local order = table.concat({ 6, '0.60', os.time(), '', screen, SKIN:GetVariable('Side'), length(up) .. ' on today' }, '|')
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Order', order, SKIN:GetVariable('SKINSPATH') .. config .. '\\' .. skin)
    SKIN:Bang('!ActivateConfig', config, skin)
    return true
end

-- gamewatch.exe calls this every 2 seconds while AI apps or code editors are open, with their names
function Apps(list)
    open, openAt = {}, os.time()
    for name in list:gmatch('[^|]+') do open[#open + 1] = name end
end

-- gamewatch.exe calls this every 2 seconds while a launcher's window is open
function Launcher()
    local now = os.time()
    local opened = now - launched > 10
    launched = now
    local clock = os.date('*t', now + shift)
    if not opened or SKIN:GetVariable('Recap') ~= '1' or clock.wday ~= 1 or clock.hour < EVENING or shown == today() then return end
    if SKIN:GetMeasure('MeasurePlay'):GetValue() > 0 then return end      -- never over a game
    local config, skin = SKIN:GetVariable('Weekly', ''):match('^(.-)|(.+)$')
    if not config then return end
    shown = today()
    save()
    SKIN:Bang('!ActivateConfig', config, skin)
end

function Update()
    local now = os.time()
    local step = now - last
    last = now
    if step <= 0 or step > ASLEEP then return 0 end
    local date = today()
    days[date] = days[date] or { games = {} }
    local d = days[date]
    d.up = (d.up or 0) + step
    if SKIN:GetMeasure('MeasurePlay'):GetValue() > 0 then
        local name = SKIN:GetVariable('GameName', 'A game')
        d.games[name] = (d.games[name] or 0) + step
    end
    if now - openAt <= 6 and SKIN:GetVariable('Apps', '1') == '1' then
        d.apps = d.apps or {}
        for _, name in ipairs(open) do d.apps[name] = (d.apps[name] or 0) + step end
    end
    local every = number('BreakEvery', 120) * 60
    if SKIN:GetVariable('Breaks') == '1' and every >= 20 and d.up >= (d.break_at or 0) + every then
        if remind(d.up) then d.break_at = d.up save() end
    end
    if now - saved >= 30 then save() end
    return d.up
end
