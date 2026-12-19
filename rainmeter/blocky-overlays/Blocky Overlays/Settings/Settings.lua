-- Changes every overlay at once. Each setting is saved in the overlays' own files, so they can still be edited by hand.

local GREEN = '110,230,90'
local COLOURS = { GREEN, '80,225,210', '95,185,255', '200,145,255', '255,130,190', '235,235,235' }
local STEPS = 10        -- how many steps the background goes from see-through to solid in
local GAP = 2           -- pixels between overlays after "reset places"

function Initialize()
    skins, folder = SKIN:GetVariable('SKINSPATH'), SKIN:GetVariable('SETTINGSPATH')
    overlays = {}
    for _, name in ipairs({ 'Timer', 'List', 'Music' }) do overlays[name] = place(name) end
    watcher = place('Watcher')
    sureUntil, drawn = 0, nil
end

-- "folder|file" from the variables, such as Blocky Overlays\Timer|GameTimer.ini
function place(name)
    local config, file = SKIN:GetVariable(name):match('^(.-)|(.+)$')
    return { name = name, config = config, file = file, path = skins .. config .. '\\' .. file }
end

-- ---------- reading and saving ----------

local function lines(path)
    local f = io.open(path, 'rb')
    if not f then return function() end end
    local text = f:read('*a'):gsub('%z', '')      -- Rainmeter.ini is UTF-16, so drop the empty halves
    f:close()
    return text:gmatch('[^\r\n]+')
end

local function read(overlay, key, default)
    for line in lines(overlay.path) do
        local value = line:match('^' .. key .. '=(.*)$')
        if value then return value end
    end
    return default
end

-- What's turned on, and what can be dragged, from Rainmeter's own settings
local function readRainmeter()
    local section, found = nil, {}
    for line in lines(folder .. 'Rainmeter.ini') do
        local name = line:match('^%[(.+)%]')
        if name then
            section = {}
            found[name:lower()] = section
        elseif section then
            local key, value = line:match('^(%w+)=(.*)$')
            if key then section[key] = value end
        end
    end
    local function get(o) return found[o.config:lower()] or {} end
    for _, o in pairs(overlays) do
        o.on, o.locked = (get(o).Active or '0') ~= '0', get(o).Draggable == '0'
    end
    watcher.on = (get(watcher).Active or '0') ~= '0'
end

local function load()
    readRainmeter()
    local timer = overlays.Timer
    colour = read(timer, 'Green', GREEN)
    solid = math.max(0, math.min(255, tonumber(read(timer, 'Solid')) or 235))
    sound = read(timer, 'Beep', '1') ~= '0'
    locked = SKIN:GetVariable('Locked') == '1'
    discord = read(watcher, 'HideForDiscord', '1') == '1'
    java = read(watcher, 'Game', ''):lower():match('^java') ~= nil
end

local function save(overlay, key, value)
    SKIN:Bang('!WriteKeyValue', 'Variables', key, value, overlay.path)
    if overlay.on then SKIN:Bang('!SetVariable', key, value, overlay.config) end
end

-- Draws an overlay again with its new colours
local function redraw(o)
    if not o.on then return end
    if o.name == 'Timer' then
        for _, measure in ipairs({ 'MeasureTimer', 'MeasureStopwatch', 'MeasureMode' }) do SKIN:Bang('!UpdateMeasure', measure, o.config) end
    elseif o.name == 'List' then
        SKIN:Bang('!CommandMeasure', 'MeasureList', 'render()', o.config)
    end
    SKIN:Bang('!UpdateMeter', '*', o.config)
    SKIN:Bang('!Redraw', o.config)
end

local function saveAll(key, value)
    for _, o in pairs(overlays) do
        save(o, key, value)
        redraw(o)
    end
    SKIN:Bang('!WriteKeyValue', 'Variables', key, value)
    SKIN:Bang('!SetVariable', key, value)
end

-- ---------- what the rows do ----------

local function lock(on)
    locked = on
    SKIN:Bang('!WriteKeyValue', 'Variables', 'Locked', on and '1' or '0')
    SKIN:Bang('!SetVariable', 'Locked', on and '1' or '0')
    for _, o in pairs(overlays) do
        if o.on then SKIN:Bang('!Draggable', on and '0' or '1', o.config) end
    end
end

local function setDiscord(on)
    save(watcher, 'HideForDiscord', on and '1' or '0')
    if watcher.on then SKIN:Bang('!CommandMeasure', 'MeasureWatcher', 'DiscordChanged()', watcher.config) end
end

local function count()
    local n = 0
    for _, o in pairs(overlays) do if o.on then n = n + 1 end end
    return n
end

local function showOverlay(o)
    if o.on then
        if count() == 1 then return say('keep one on') end      -- or there'd be no cog left to click
        SKIN:Bang('!DeactivateConfig', o.config)
        return
    end
    SKIN:Bang('!ActivateConfig', o.config, o.file)
    SKIN:Bang('!Draggable', locked and '0' or '1', o.config)
    if watcher.on then SKIN:Bang('!CommandMeasure', 'MeasureWatcher', 'Again()', watcher.config) end
end

local function onlyInGame(on)
    if on then
        SKIN:Bang('!ActivateConfig', watcher.config, watcher.file)
        return
    end
    SKIN:Bang('!DeactivateConfig', watcher.config)
    for _, o in pairs(overlays) do
        if o.on then SKIN:Bang('!ShowFade', o.config) end
    end
    if overlays.Music.on then SKIN:Bang('!EnableMeasure', 'MeasureTick', overlays.Music.config) end
end

function Click(row)
    load()
    if overlays[row] then showOverlay(overlays[row])
    elseif row == 'Sound' then save(overlays.Timer, 'Beep', sound and '0' or '1')
    elseif row == 'Lock' then lock(not locked)
    elseif row == 'Game' then onlyInGame(not watcher.on)
    elseif row == 'Discord' then setDiscord(not discord)
    elseif row == 'Java' then
        save(watcher, 'Game', java and 'Minecraft.Windows.exe' or 'javaw.exe')
        if watcher.on then SKIN:Bang('!Refresh', watcher.config) end
    end
    render()
end

function Solid(change)
    load()
    local step = math.max(0, math.min(STEPS, math.floor(solid / 255 * STEPS + 0.5) + change))
    saveAll('Solid', tostring(math.floor(step / STEPS * 255 + 0.5)))
    render()
end

function Colour(n)
    saveAll('Green', COLOURS[n])
    render()
end

-- Back to the corner: the timer, with the music beside it and the list underneath
function Places()
    readRainmeter()
    local file, rows, at = folder .. 'BlockyOverlays.txt', {}, {}
    for line in lines(file) do
        local name, w, h = line:match('^(.-)\t%-?%d+\t%-?%d+\t(%d+)\t(%d+)\t')
        if name then rows[#rows + 1] = { config = name, line = line, w = tonumber(w), h = tonumber(h) } end
    end
    local x, y, right, under = tonumber(SKIN:GetVariable('WORKAREAX')) or 0, tonumber(SKIN:GetVariable('WORKAREAY')) or 0, 0, 0
    local function size(o)
        for _, row in ipairs(rows) do if row.config:lower() == o.config:lower() then return row.w, row.h end end
        return 152, 193
    end
    for _, name in ipairs({ 'Timer', 'Music', 'List' }) do
        local o = overlays[name]
        if o.on then
            local w, h = size(o)
            if name == 'List' then
                at[o.config:lower()] = { x, y + under }
                right = math.max(right, w + GAP)
            else
                at[o.config:lower()] = { x + right, y }
                if right == 0 then under = h + GAP end
                right = right + w + GAP
            end
        end
    end
    at[SKIN:GetVariable('CURRENTCONFIG'):lower()] = { x + right, y }
    -- Write them down first, so the overlays don't think they're being dragged and push each other
    local f = io.open(file, 'w')
    if f then
        for _, row in ipairs(rows) do
            local spot = at[row.config:lower()]
            f:write(spot and table.concat({ row.config, spot[1], spot[2], row.w, row.h, spot[1], spot[2] }, '\t') or row.line, '\n')
        end
        f:close()
    end
    for config, spot in pairs(at) do SKIN:Bang('!Move', tostring(spot[1]), tostring(spot[2]), config) end
    say('moved')
    render()
end

function Defaults()
    if os.time() >= sureUntil then
        sureUntil = os.time() + 4
        return render()
    end
    sureUntil = 0
    load()
    saveAll('Green', GREEN)
    saveAll('Solid', '235')
    save(overlays.Timer, 'Beep', '1')
    lock(false)
    setDiscord(true)
    say('done')
    render()
end

-- ---------- drawing ----------

function say(text) note, noteUntil = text, os.time() + 2 end

function render()
    load()
    local ticked = { Timer = overlays.Timer.on, List = overlays.List.on, Music = overlays.Music.on, Sound = sound, Lock = locked,
        Game = watcher.on, Discord = discord, Java = java }
    for row, on in pairs(ticked) do
        local unused = (row == 'Discord' or row == 'Java') and not watcher.on      -- these only matter with "only in game" on
        SKIN:Bang('!SetOption', 'Box' .. row, 'Shape2', 'Rectangle 3,3,6,6 | StrokeWidth 0 | Fill Color ' .. colour .. (on and (unused and ',110' or ',255') or ',0'))
        SKIN:Bang('!SetOption', 'Name' .. row, 'FontColor', unused and '255,255,255,110' or '255,255,255,225')
    end
    for i, c in ipairs(COLOURS) do
        SKIN:Bang('!SetOption', 'Colour' .. i, 'Shape', 'Rectangle 1,1,12,12 | Fill Color ' .. c .. ' | StrokeWidth 2 | Stroke Color 255,255,255,' .. (c == colour and 255 or 0))
    end
    SKIN:Bang('!SetOption', 'SolidBar', 'W', tostring(math.floor(44 * solid / 255 + 0.5)))
    SKIN:Bang('!SetOption', 'Title', 'Text', note or 'settings')
    local sure = os.time() < sureUntil
    SKIN:Bang('!SetOption', 'Defaults', 'Text', sure and 'sure?' or 'defaults')
    SKIN:Bang('!SetOption', 'Defaults', 'FontColor', sure and '255,85,75,255' or '255,255,255,225')
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    local now = os.time()
    if note and now >= noteUntil then note = nil end
    if sureUntil > 0 and now >= sureUntil then sureUntil = 0 end
    if now ~= drawn then       -- once a second, in case something was changed somewhere else
        drawn = now
        render()
    end
    return 0
end
