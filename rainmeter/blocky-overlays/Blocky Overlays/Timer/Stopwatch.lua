-- Counts up using the system clock, so it can't drift.

function Initialize()
    elapsed = 0        -- seconds banked before the current run
    startedAt = nil    -- set while running
    file = SKIN:GetVariable('SETTINGSPATH') .. 'BlockyOverlays-stopwatch.txt'
    local f = io.open(file, 'r')
    if not f then return end
    local banked, started = (f:read('*l') or ''):match('^(%d+) (%d+)$')
    f:close()
    if banked then elapsed, startedAt = tonumber(banked), started ~= '0' and tonumber(started) or nil end
end

-- Saved after every change, so it carries on after a refresh, a restart or an update
local function save()
    local f = io.open(file, 'w')
    if f then f:write(elapsed, ' ', startedAt or 0, '\n') f:close() end
end

local function seconds()
    return elapsed + (startedAt and os.time() - startedAt or 0)
end

local function refresh()
    save()
    SKIN:Bang('!UpdateMeasure', 'MeasureStopwatch')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Toggle()
    if startedAt then
        elapsed = seconds()
        startedAt = nil
    else
        startedAt = os.time()
    end
    refresh()
end

function Reset()
    elapsed = 0
    startedAt = nil
    refresh()
end

-- Drop shadow: the same colour at a quarter of the brightness
local function shade(rgb)
    return (rgb:gsub('%d+', function(n) return math.floor(n / 4) end)) .. ',255'
end

function Update()
    local t = seconds()
    local h, m, s = math.floor(t / 3600), math.floor(t % 3600 / 60), t % 60
    local text = h > 0 and string.format('%d:%02d:%02d', h, m, s) or string.format('%02d:%02d', m, s)

    local label, colour = 'click to start', SKIN:GetVariable('Green')
    if startedAt then
        label = 'click to pause'
    elseif t > 0 then
        label, colour = 'paused', SKIN:GetVariable('Amber')
    end

    SKIN:Bang('!SetOption', 'UpTime', 'Text', text)
    SKIN:Bang('!SetOption', 'UpTime', 'FontColor', colour .. ',255')
    SKIN:Bang('!SetOption', 'UpTime', 'InlineSetting', 'Shadow | 4 | 4 | 0 | ' .. shade(colour))
    SKIN:Bang('!SetOption', 'UpStatus', 'Text', label)
    return t
end