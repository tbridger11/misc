-- Keeps the overlays from covering each other. Every overlay runs its own copy of this.
--
-- The one being dragged or resized pushes the others out of its way. The positions are shared through
-- a small file next to Rainmeter.ini, with one line per overlay: where it is, how big it is, and its
-- "home", which is where it goes back to when nothing is in the way.

local SETTLE = 1.2    -- seconds without moving before a drag counts as finished

function Initialize()
    config = SKIN:GetVariable('CURRENTCONFIG')
    me = config:lower()
    settings = SKIN:GetVariable('SETTINGSPATH')
    file = settings .. 'BlockyOverlays.txt'
    ticks, arrived, hovering = 0, false, false
    movedAt, cause = nil, nil      -- set while this overlay is being dragged ('move') or resized ('size')
end

-- ---------- what's where ----------

local function readPlaces()
    local places, f = {}, io.open(file, 'r')
    if not f then return places end
    for line in f:lines() do
        local name, x, y, w, h, hx, hy = line:match('^(.-)\t(%-?%d+)\t(%-?%d+)\t(%d+)\t(%d+)\t(%-?%d+)\t(%-?%d+)$')
        if name then
            places[name:lower()] = { config = name, x = tonumber(x), y = tonumber(y), w = tonumber(w), h = tonumber(h),
                homeX = tonumber(hx), homeY = tonumber(hy) }
        end
    end
    f:close()
    return places
end

local function savePlaces(places)
    local f = io.open(file, 'w')
    if not f then return end
    for _, p in pairs(places) do
        f:write(table.concat({ p.config, p.x, p.y, p.w, p.h, p.homeX, p.homeY }, '\t'), '\n')
    end
    f:close()
end

-- Which overlays are loaded, from Rainmeter's own settings
local function readLoaded()
    local loaded, f = {}, io.open(settings .. 'Rainmeter.ini', 'rb')
    if not f then return loaded end
    local section
    for line in f:read('*a'):gsub('%z', ''):gmatch('[^\r\n]+') do    -- it's UTF-16, so drop the empty halves
        section = line:match('^%[(.+)%]') or section
        local active = line:match('^Active=(%d+)')
        if active and section then loaded[section:lower()] = active ~= '0' end
    end
    f:close()
    return loaded
end

-- The other overlays that are loaded, always in the same order
local function othersIn(places)
    local list = {}
    for name, p in pairs(places) do
        if name ~= me and loaded[name] then list[#list + 1] = p end
    end
    table.sort(list, function(a, b) return a.config < b.config end)
    return list
end

local function readScreens()
    screens = {}
    for n = 1, 8 do
        local function value(name) return tonumber((SKIN:ReplaceVariables('#' .. name .. '@' .. n .. '#'))) end
        local x, y, w, h = value('WORKAREAX'), value('WORKAREAY'), value('WORKAREAWIDTH'), value('WORKAREAHEIGHT')
        if x and y and w and h and w > 0 and h > 0 then screens[#screens + 1] = { x = x, y = y, w = w, h = h } end
    end
end

local function screenOf(r)
    local x, y = r.x + r.w / 2, r.y + r.h / 2
    for _, s in ipairs(screens) do
        if x >= s.x and x < s.x + s.w and y >= s.y and y < s.y + s.h then return s end
    end
    return screens[1] or { x = -1e6, y = -1e6, w = 2e6, h = 2e6 }
end

-- ---------- making room ----------

local function overlap(a, b)
    return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- Slides r just past the edge of "by", pushing along anything behind it. Returns how far everything
-- moved, or nil if it would go off the screen. "at" holds the new positions.
local function slide(r, by, way, at, all, mover, depth)
    local s, from = screenOf(r), at[r]
    local to = { x = from.x, y = from.y, w = r.w, h = r.h }
    if way == 'down' then to.y = by.y + by.h elseif way == 'up' then to.y = by.y - r.h
    elseif way == 'right' then to.x = by.x + by.w else to.x = by.x - r.w end
    if depth > 8 or way == 'down' and to.y + r.h > s.y + s.h or way == 'up' and to.y < s.y
        or way == 'right' and to.x + r.w > s.x + s.w or way == 'left' and to.x < s.x then return nil end
    if overlap(to, mover) then return nil end
    at[r] = to
    local far = math.abs(to.x - from.x) + math.abs(to.y - from.y)
    for _, o in ipairs(all) do
        if o ~= r and overlap(at[o], to) then
            local more = slide(o, to, way, at, all, mover, depth + 1)
            if not more then return nil end
            far = far + more
        end
    end
    return far
end

-- The closest empty space on the same screen, or nil if there isn't any
local function nearest(r, taken)
    local s, xs, ys, best, bestFar = screenOf(r), {}, {}, nil, nil
    local function try(list, v, low, high) if v >= low and v <= high then list[#list + 1] = v end end
    local right, bottom = s.x + s.w - r.w, s.y + s.h - r.h
    for _, v in ipairs({ r.x, s.x, right }) do try(xs, v, s.x, right) end
    for _, v in ipairs({ r.y, s.y, bottom }) do try(ys, v, s.y, bottom) end
    for _, o in ipairs(taken) do
        try(xs, o.x + o.w, s.x, right) try(xs, o.x - r.w, s.x, right)
        try(ys, o.y + o.h, s.y, bottom) try(ys, o.y - r.h, s.y, bottom)
    end
    for _, x in ipairs(xs) do
        for _, y in ipairs(ys) do
            local spot, free = { x = x, y = y, w = r.w, h = r.h }, true
            for _, o in ipairs(taken) do if overlap(spot, o) then free = false break end end
            local far = (x - r.x) ^ 2 + (y - r.y) ^ 2
            if free and (not best or far < bestFar) then best, bestFar = spot, far end
        end
    end
    return best
end

-- Works out where everything goes. Starts from their homes each time, so they go back when there's room
local function arrange(mover, all)
    local at = {}
    for _, o in ipairs(all) do at[o] = { x = o.homeX, y = o.homeY, w = o.w, h = o.h } end
    for _, o in ipairs(all) do
        if overlap(at[o], mover) then
            local best, bestFar
            for _, way in ipairs({ 'down', 'right', 'left', 'up' }) do
                local copy = {}
                for k, v in pairs(at) do copy[k] = v end
                local far = slide(o, mover, way, copy, all, mover, 1)
                if far and (not best or far < bestFar) then best, bestFar = copy, far end
                if far and way == 'down' and cause == 'size' then break end    -- a list getting longer pushes down
            end
            at = best or at
        end
    end
    -- Anything that couldn't be pushed takes the closest space instead
    for i, o in ipairs(all) do
        local taken, stuck = { mover }, overlap(at[o], mover)
        for j, other in ipairs(all) do
            if other ~= o then
                taken[#taken + 1] = at[other]
                if j < i and overlap(at[o], at[other]) then stuck = true end
            end
        end
        if stuck then at[o] = nearest(at[o], taken) or at[o] end
    end
    return at
end

-- ---------- every tick ----------

local function current()
    -- The farm list's window is bigger than it looks while you're resizing it, so it says its own size
    return { x = SKIN:GetX(), y = SKIN:GetY(), w = tonumber(SKIN:GetVariable('PanelW')) or SKIN:GetW(),
        h = tonumber(SKIN:GetVariable('PanelH')) or SKIN:GetH() }
end

-- Just opened, so fit in around the others rather than pushing them
local function arrive(now, places)
    arrived, loaded = true, readLoaded()
    readScreens()
    local was, others = places[me], othersIn(places)
    local clear = true
    for _, o in ipairs(others) do if overlap(now, o) then clear = false end end
    local spot = not clear and nearest(now, others)
    if spot then
        SKIN:Bang('!Move', tostring(spot.x), tostring(spot.y), config)
        now.x, now.y = spot.x, spot.y
    end
    local same = was and was.x == now.x and was.y == now.y
    now.config, now.homeX, now.homeY = config, same and was.homeX or now.x, same and was.homeY or now.y
    places[me] = now
    savePlaces(places)
end

function Step()
    local now = current()
    if now.w < 2 or now.h < 2 then return end
    if not arrived then
        if ticks >= 3 then arrive(now, readPlaces()) end
        return
    end
    local places = readPlaces()
    local was = places[me]
    if not was then return arrive(now, places) end
    local moved, resized = now.x ~= was.x or now.y ~= was.y, now.w ~= was.w or now.h ~= was.h
    if not moved and not resized then
        if movedAt and os.clock() - movedAt > SETTLE then
            if cause == 'move' then      -- let go, so this is where everything lives now
                for _, o in ipairs(othersIn(places)) do o.homeX, o.homeY = o.x, o.y end
                savePlaces(places)
            end
            movedAt, cause = nil, nil
        end
        return
    end
    if not movedAt then
        loaded = readLoaded()
        readScreens()
    end
    movedAt, cause = os.clock(), moved and 'move' or cause or 'size'
    now.config, now.homeX, now.homeY = config, moved and now.x or was.homeX, moved and now.y or was.homeY
    places[me] = now
    local others = othersIn(places)
    for o, spot in pairs(arrange(now, others)) do
        if spot.x ~= o.x or spot.y ~= o.y then
            o.x, o.y = spot.x, spot.y
            SKIN:Bang('!Move', tostring(o.x), tostring(o.y), o.config)
        end
    end
    savePlaces(places)
end

-- Checks much more often while the mouse is over this overlay or it's moving, so pushing looks smooth
local function hurry()
    if hurried and os.clock() - hurried < 2.2 then return end    -- still going from last time
    hurried = os.clock()
    SKIN:Bang('!CommandMeasure', 'MeasurePushTimer', 'Execute 1')
end
function Wake() hovering = true hurry() end
function Rest() hovering = false end

function Update()
    ticks = ticks + 1
    Step()
    if hovering or movedAt then hurry() end
    return 0
end
