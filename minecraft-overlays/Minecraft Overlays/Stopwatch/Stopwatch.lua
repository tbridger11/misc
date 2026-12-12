-- Counts up using the system clock, so it can't drift.

function Initialize()
    elapsed = 0        -- seconds banked before the current run
    startedAt = nil    -- set while running
end

local function seconds()
    return elapsed + (startedAt and os.time() - startedAt or 0)
end

local function refresh()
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

    SKIN:Bang('!SetOption', 'MeterTime', 'Text', text)
    SKIN:Bang('!SetOption', 'MeterTime', 'FontColor', colour .. ',255')
    SKIN:Bang('!SetOption', 'MeterTime', 'InlineSetting', 'Shadow | 4 | 4 | 0 | ' .. shade(colour))
    SKIN:Bang('!SetOption', 'MeterStatus', 'Text', label)
    return t
end