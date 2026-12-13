-- state is one of: idle, running, paused, done
-- While running, the time left comes from the system clock (endsAt), so it can't drift.

-- Slider stops in minutes. Each takes the same distance on the slider, so the
-- steps get bigger the further right you go. Must stay 44 long (one per Slot meter).
stops = {}
local function addStops(from, to, step)
    for m = from, to, step do stops[#stops + 1] = m end
end
addStops(1, 15, 1)       -- 1 minute steps up to 15 min
addStops(20, 60, 5)      -- 5 minute steps up to 1 h
addStops(70, 120, 10)    -- 10 minute steps up to 2 h
addStops(135, 180, 15)   -- 15 minute steps up to 3 h
addStops(210, 480, 30)   -- 30 minute steps up to 8 h

local MAX = 480
local TRACK_X, TRACK_W, KNOB_R = 10, 132, 3

function Initialize()
    total = (tonumber(SKIN:GetVariable('Minutes')) or 60) * 60
    remaining = total
    endsAt = 0
    state = 'idle'
    sliding = false
    file = SKIN:GetVariable('SETTINGSPATH') .. 'BlockyOverlays-timer.txt'
    restore()
end

-- Saved after every change, so a timer carries on after a refresh, a restart or an update
local function save()
    local f = io.open(file, 'w')
    if f then f:write(table.concat({ state, total, remaining, endsAt }, ' '), '\n') f:close() end
end

function restore()
    local f = io.open(file, 'r')
    if not f then return end
    local was, t, left, ends = (f:read('*l') or ''):match('^(%a+) (%d+) (%d+) (%d+)$')
    f:close()
    if was ~= 'running' and was ~= 'paused' and was ~= 'done' then return end
    state, total, remaining, endsAt = was, tonumber(t), tonumber(left), tonumber(ends)
    if state == 'running' and endsAt <= os.time() then state, remaining = 'done', 0 end    -- ran out while this was closed
end

local function refresh()
    save()
    SKIN:Bang('!UpdateMeasure', 'MeasureTimer')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

local function saveMinutes()
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Minutes', tostring(math.floor(total / 60)))
end

-- Where a number of minutes sits on the slider, from 0 to 1.
local function position(minutes)
    local i = #stops
    for n = 1, #stops do
        if stops[n] >= minutes then
            i = n
            if n > 1 then i = n - (stops[n] - minutes) / (stops[n] - stops[n - 1]) end
            break
        end
    end
    return (i - 0.5) / #stops
end

local function setTotal(minutes)
    SKIN:Bang('PlayStop')
    total = minutes * 60
    remaining = total
    state = 'idle'
    refresh()
end

function StartSlide(slot)
    if state == 'running' then return end   -- locked, so a stray click can't lose your timer
    sliding = true
    Slide(slot)
end

function Slide(slot)
    if not sliding then return end
    setTotal(stops[tonumber(slot:match('%d+'))])
end

function EndSlide()
    if not sliding then return end
    sliding = false
    saveMinutes()
    refresh()
end

function Click()
    if sliding then EndSlide() else Toggle() end
end

function ClickReset()
    if sliding then EndSlide() else Reset() end
end

function Toggle()
    if state == 'running' then
        remaining = math.max(0, endsAt - os.time())
        state = 'paused'
    elseif state == 'done' then
        Reset()
        return
    else
        endsAt = os.time() + remaining
        state = 'running'
    end
    refresh()
end

function Reset()
    setTotal(total / 60)
end

function Adjust(m)
    if state == 'idle' or state == 'done' then
        setTotal(math.min(MAX, math.max(1, total / 60 + m)))
        saveMinutes()
        return
    end
    -- Mid-timer: add or remove time from this run only, keeping the saved length.
    local left = state == 'running' and endsAt - os.time() or remaining
    local new = left + m * 60
    if new < 1 or new > MAX * 60 then return end
    remaining = new
    endsAt = os.time() + new
    refresh()
end

-- Drop shadow: the same colour at a quarter of the brightness
local function shade(rgb)
    return (rgb:gsub('%d+', function(n) return math.floor(n / 4) end)) .. ',255'
end

function Update()
    if state == 'running' then
        remaining = math.max(0, endsAt - os.time())
        if remaining == 0 then
            state = 'done'
            save()
            if SKIN:GetVariable('Beep') ~= '0' then SKIN:Bang('Play', SKIN:GetVariable('Sound')) end
        end
    end

    local h = math.floor(remaining / 3600)
    local m = math.floor(remaining % 3600 / 60)
    local s = math.floor(remaining % 60)
    local text = h > 0 and string.format('%d:%02d:%02d', h, m, s) or string.format('%02d:%02d', m, s)

    local labels = {
        idle = 'click to start',
        running = 'click to pause',
        paused = 'paused',
        done = "time's up!",
    }

    local colour = SKIN:GetVariable('Green')
    if state == 'done' or (state == 'running' and remaining <= 60) then
        colour = SKIN:GetVariable('Red')
    elseif state == 'paused' or (state == 'running' and remaining <= 300) then
        colour = SKIN:GetVariable('Amber')
    end

    -- Flash once a second when finished
    local alpha = (state == 'done' and os.time() % 2 == 0) and ',90' or ',255'

    SKIN:Bang('!SetOption', 'MeterTime', 'Text', text)
    SKIN:Bang('!SetOption', 'MeterTime', 'FontColor', colour .. alpha)
    SKIN:Bang('!SetOption', 'MeterTime', 'InlineSetting', 'Shadow | 4 | 4 | 0 | ' .. shade(colour))
    SKIN:Bang('!SetOption', 'MeterStatus', 'Text', labels[state])
    SKIN:Bang('!SetOption', 'MeterBar', 'BarColor', colour)

    -- Idle: the track is the slider. Otherwise it shows how much time is left.
    local idle = state == 'idle'
    local pos = position(total / 60)
    for _, meter in ipairs({ 'MeterKnob', 'MeterMin', 'MeterMax' }) do
        SKIN:Bang(idle and SKIN:GetVariable('Mode') ~= 'up' and '!ShowMeter' or '!HideMeter', meter)
    end
    SKIN:Bang('!SetOption', 'MeterKnob', 'X', tostring(math.floor(TRACK_X + TRACK_W * pos - KNOB_R + 0.5)))

    return idle and pos or math.min(1, remaining / total)
end