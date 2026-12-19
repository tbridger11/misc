-- Adds up the last seven days from MrSimmerby-days.txt and draws them. Closes itself after a while

local STAYS = 40      -- seconds

local function length(seconds)
    local h, m = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
    return h > 0 and h .. 'h ' .. m .. 'm' or m .. 'm'
end

local function set(meter, option, value) SKIN:Bang('!SetOption', meter, option, value) end

function Initialize()
    ticks = 0
    local shift = tonumber(SKIN:GetVariable('ClockShift', '')) or 0
    local match = SKIN:GetVariable('Match', '')
    local f = match ~= '' and io.open(SKIN:GetVariable('SKINSPATH') .. match, 'r')
    if f then      -- the same colour as the overlay named in Match
        for line in f:lines() do
            local key, value = line:match('^(%a+)=([%d,]+)%s*$')
            if key == 'Green' or key == 'Solid' then SKIN:Bang('!SetVariable', key, value) set('Title', 'FontColor', key == 'Green' and value .. ',255' or '#Green#,255') end
            if key == 'Green' then colour = value end
        end
        f:close()
    end
    local week, before, games, apps, dates = {}, 0, {}, {}, {}
    for back = 0, 13 do dates[os.date('%Y-%m-%d', os.time() + shift - back * 86400)] = back end
    f = io.open(SKIN:GetVariable('SETTINGSPATH') .. 'MrSimmerby-days.txt', 'r')
    if f then
        for line in f:lines() do
            local on, app, open = line:match('^A\t([%d-]+)\t([^\t]+)\t(%d+)$')
            if on and dates[on] and dates[on] < 7 then apps[app] = (apps[app] or 0) + tonumber(open) end
            local date, name, seconds = line:match('^G\t([%d-]+)\t([^\t]+)\t(%d+)$')
            local back = date and dates[date]
            if back and back < 7 then
                week[back] = (week[back] or 0) + tonumber(seconds)
                games[name] = (games[name] or 0) + tonumber(seconds)
            elseif back then before = before + tonumber(seconds) end
        end
        f:close()
    end
    local total, most, list = 0, 1, {}
    for back = 0, 6 do total, most = total + (week[back] or 0), math.max(most, week[back] or 0) end
    for name, seconds in pairs(games) do list[#list + 1] = { name, seconds } end
    table.sort(list, function(a, b) return a[2] > b[2] end)
    local text = length(total) .. ' of games'
    if before > 0 then
        local change = total - before
        text = text .. ', ' .. length(math.abs(change)) .. (change >= 0 and ' more' or ' less') .. ' than last week'
    end
    set('Total', 'Text', total > 0 and text or 'No games counted this week')
    for i = 1, 7 do
        local back = 7 - i
        local h = math.max(2, math.floor((week[back] or 0) / most * 82))
        set('Bar' .. i, 'Y', tostring(150 - h))
        set('Bar' .. i, 'H', tostring(h))
        set('Bar' .. i, 'SolidColor', colour or '110,230,90')
        set('Underline', 'SolidColor', colour or '110,230,90')
        set('Day' .. i, 'Text', os.date('%a', os.time() + shift - back * 86400))
    end
    for i = 1, 3 do
        set('Game' .. i, 'Text', list[i] and list[i][1] or '')
        set('Time' .. i, 'Text', list[i] and length(list[i][2]) or '')
    end

    -- AI apps in one column and code editors in the other, longest open first
    local AI = { Claude = true, ChatGPT = true, Copilot = true, Gemini = true }
    local ai, code = {}, {}
    for name, seconds in pairs(apps) do
        local column = AI[name] and ai or code
        column[#column + 1] = { name, seconds }
    end
    for kind, column in pairs({ Ai = ai, Code = code }) do
        table.sort(column, function(a, b) return a[2] > b[2] end)
        for i = 1, 3 do
            set(kind .. i, 'Text', column[i] and column[i][1] or (i == 1 and 'nothing yet' or ''))
            set(kind .. 'Time' .. i, 'Text', column[i] and length(column[i][2]) or '')
        end
    end
end

-- The two small tabs
function Tab(which)
    ticks = math.min(ticks, 1)      -- looking at it gives you more time
    for _, group in ipairs({ 'Games', 'Apps' }) do SKIN:Bang(group == which and '!ShowMeterGroup' or '!HideMeterGroup', group) end
    set('Underline', 'X', which == 'Games' and '174' or '222')
    set('Underline', 'W', which == 'Games' and '36' or '52')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

local function place()
    local function edge(name) return tonumber((SKIN:ReplaceVariables('#' .. name .. '@1#'))) or 0 end
    SKIN:Bang('!Move', tostring(edge('WORKAREAX') + edge('WORKAREAWIDTH') - SKIN:GetW() - 16), tostring(edge('WORKAREAY') + edge('WORKAREAHEIGHT') - SKIN:GetH() - 16))
end

function Update()
    ticks = ticks + 1
    if ticks == 1 then place() SKIN:Bang('!UpdateMeter', '*') SKIN:Bang('!Redraw') end
    if ticks > STAYS then SKIN:Bang('!DeactivateConfig') end
    return ticks
end
