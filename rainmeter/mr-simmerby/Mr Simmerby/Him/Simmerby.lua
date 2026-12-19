-- Moves Mr Simmerby, a newt who lives in a kettle. Visits.lua in the Watch skin opens this one when a visit
-- is due and it closes itself afterwards, so it uses nothing in between.
--
-- He's a paper puppet: each picture in Art is one part, and every part gets its own matrix on every tick.
-- The visits below only set where things should end up. Springs do the moving, which gives the wobble.

local BASE = 0.31           -- how big he's drawn, compared to the pictures
local MIDDLE, GROUND = 320, 745
local FRESH = 15            -- seconds an order is good for. Anything older is left over from a restart

local PARTS = { 'steam1', 'steam2', 'steam3', 'tail', 'legl', 'legr', 'back', 'still', 'gloom', 'glow', 'gills', 'head', 'pupils', 'lids',
    'browl', 'browr', 'shut', 'mouth', 'arm', 'front', 'scarf', 'needle', 'handl', 'hands', 'mug', 'lid', 'cap', 'hat', 'grass' }

-- What each spring is: where it starts, how stiff it is and how much it wobbles (1 = not at all)
local SPRINGS = {
    grass = { 0, 60, .5 }, up = { 0, 70, .55 }, head = { 0, 60, .6 }, gap = { 0, 160, .38 }, tilt = { 0, 110, .35 }, mouth = { 0, 170, .6 },
    sleepy = { 0, 150, .9 }, lookx = { 0, 130, .8 }, looky = { 0, 130, .8 }, brow = { 0, 140, .5 }, tail = { 0, 50, .5 }, wave = { 0, 90, .55 },
    hands = { 0, 150, .5 }, mug = { 0, 120, .5 }, size = { 1, 40, .6 }, lidx = { 0, 130, .4 }, lidy = { 0, 130, .4 }, lean = { 0, 60, .45 }, squash = { 0, 240, .25 }, boil = { 0, 30, 1 }, steam = { 0, 20, 1 },
}

-- ---------- the visits, from shy to bold: { seconds, what changes } ----------

local VISITS = {
    -- 1: is that just a kettle?
    { { 0, grass = 1 }, { .7, up = 1 }, { 2.6, kick = 'rattle' }, { 3.6, gap = 1, tilt = -5 }, { 4.4, lookx = -1 }, { 5.6, lookx = 1 }, { 6.6, lookx = 0 },
      { 7, blink = true }, { 7.9, gap = 0, tilt = 0 }, { 8.1, kick = 'plonk' }, { 9.2, gap = 1, tilt = 6 }, { 10.6, blink = true }, { 11.2, gap = 0, tilt = 0 },
      { 11.4, kick = 'plonk' }, { 12.2, up = 0 }, { 12.9, grass = 0 }, { 13.7, stop = true } },
    -- 2: no, there's somebody in it
    { { 0, grass = 1 }, { .6, up = 1 }, { 2, kick = 'rattle' }, { 2.8, head = .66, sleepy = .35 }, { 4, lookx = -1 }, { 5, tail = 1 }, { 5.8, lookx = 1, sleepy = .1 },
      { 7, lookx = 0, brow = 1 }, { 7.4, blink = true }, { 8.2, yawn = true, lookx = -.8, looky = .5 }, { 10.4, lookx = 0, looky = 0, brow = -.6, sleepy = .4 },
      { 12.2, tail = 0, brow = .6, sleepy = 0 }, { 12.8, head = 0 }, { 13.3, kick = 'plonk' }, { 14, up = 0 }, { 14.7, grass = 0 }, { 15.5, stop = true } },
    -- 3: he's pleased to see you
    { { 0, grass = 1 }, { .5, up = 1 }, { 1.6, head = 1, steam = .5 }, { 2.2, hands = 1, tail = 1 }, { 3, lookx = -.8, brow = .6 }, { 4, lookx = 0, blink = true },
      { 4.6, wave = 1, mouth = .75, brow = 1 }, { 7.4, wave = 0, mouth = 0 }, { 8.2, lookx = .9, looky = -.4, brow = 0 }, { 9.2, yawn = true }, { 11.6, lookx = 0, looky = 0, lean = -5, brow = -1, sleepy = .35 },
      { 13.2, mouth = .5 }, { 14.8, lean = 0, mouth = 0, sleepy = 0, brow = .4 }, { 15.4, hands = 0, tail = 0, steam = 0 }, { 15.8, head = 0 }, { 16.3, kick = 'plonk' },
      { 17, up = 0 }, { 17.7, grass = 0 }, { 18.5, stop = true } },
    -- 4: he goes for a walk and raises his lid to you
    { { 0, outside = true, grass = 1, head = 1, up = 1, hands = 1, tail = 1, steam = .6 }, { .6, walk = 0, pace = 4.2, lookx = -1 }, { 5, lookx = 0, brow = .8 }, { 5.6, blink = true },
      { 6.2, gap = 1.5, tilt = 16, mouth = .6, wave = 1 }, { 8.4, gap = 0, tilt = 0, wave = 0, mouth = 0 }, { 8.6, kick = 'plonk' }, { 9.6, size = 1.25, lean = -6, brow = -1, sleepy = .3 },
      { 10.6, lookx = -.8, looky = .6 }, { 11.8, lookx = .4, looky = 0, mouth = 1 }, { 13.4, mouth = 0, size = 1, lean = 0, brow = .5, sleepy = 0 }, { 14, yawn = true },
      { 16.2, walk = 1, pace = 3.8, lookx = 1 }, { 19.6, grass = 0 }, { 20.6, stop = true } },
    -- 5: he boils over
    { { 0, grass = 1 }, { .4, up = 1 }, { 1.4, head = 1, hands = 1, tail = 1, steam = .6 }, { 2.6, brow = -1, sleepy = .35 }, { 4, size = 1.3, boil = .35, steam = 1 }, { 5.4, lookx = -.7, lean = -4 },
      { 6.6, lookx = .7, lean = 4, boil = .6 }, { 7.8, lookx = 0, lean = 0, boil = 1, brow = 1, sleepy = 0 }, { 9, mouth = 1, gap = 14, tilt = -30, steam = 1.5 }, { 9.1, kick = 'burst' },
      { 11.2, mouth = .4, boil = .2, looky = -1 }, { 12.4, gap = 0, tilt = 11, looky = 0 }, { 12.75, kick = 'bonk', mouth = 0, boil = 0, blink = true }, { 14, size = 1, brow = .8, lookx = -.8, steam = .5 },
      { 15.2, lookx = .8 }, { 16.2, lookx = 0, mouth = .5, wave = 1, tilt = 0 }, { 18.6, mouth = 0, wave = 0 }, { 19.2, hands = 0, tail = 0, steam = 0 }, { 19.5, head = 0 }, { 20, kick = 'plonk' },
      { 20.6, up = 0 }, { 21.3, grass = 0 }, { 22, stop = true } },
}
-- 6: a break reminder, with a mug. It comes from the day's clock rather than from a game
VISITS[6] = { { 0, grass = 1 }, { .4, up = 1 }, { 1.2, head = 1, steam = .5 }, { 1.8, hands = 1, mug = 1, tail = 1 }, { 2.4, say = true, mouth = .6, brow = 1 },
    { 3.6, mouth = 0 }, { 6, lookx = -.8 }, { 7.5, lookx = 0, blink = true }, { 9, yawn = true }, { 11.5, mouth = .5, brow = .8 }, { 13, mouth = 0 }, { 16, say = false },
    { 16.4, mug = 0, hands = 0, tail = 0, steam = 0 }, { 16.8, head = 0 }, { 17.3, kick = 'plonk' }, { 18, up = 0 }, { 18.7, grass = 0 }, { 19.6, stop = true } }

local SHOOED = { { 0, say = false, mug = 0, sleepy = 0, brow = 1, gap = .9, mouth = .5, wave = 0, hands = 0, lookx = 0, size = 1, lean = 0, boil = 0 }, { .35, head = 0, gap = 0, tilt = 0, mouth = 0, tail = 0, steam = 0 },
    { .6, kick = 'plonk' }, { .75, up = 0 }, { 1.05, grass = 0 }, { 1.6, stop = true } }

-- ---------- what he wears ----------

-- Holidays that move each year, as { first day 'month-day', how many days }. Easter and Thanksgiving are worked out instead.
-- Eid and Holi can fall a day either side of the forecast, so both days are listed. After 2030, add more years
local MOVES = {
    [2026] = { hanukkah = { '12-4', 9 } },
    [2027] = { lunar = { '2-6', 3 }, eidfitr = { '3-9', 2 }, holi = { '3-22', 2 }, eidadha = { '5-16', 2 }, diwali = { '10-29', 2 }, hanukkah = { '12-24', 9 } },
    [2028] = { lunar = { '1-26', 3 }, eidfitr = { '2-26', 2 }, holi = { '3-11', 2 }, eidadha = { '5-5', 2 }, diwali = { '10-17', 2 }, hanukkah = { '12-12', 9 } },
    [2029] = { lunar = { '2-13', 3 }, eidfitr = { '2-14', 2 }, holi = { '3-1', 2 }, eidadha = { '4-24', 2 }, diwali = { '11-5', 2 }, hanukkah = { '12-1', 9 } },
    [2030] = { lunar = { '2-3', 3 }, eidfitr = { '2-4', 2 }, holi = { '3-19', 2 }, eidadha = { '4-13', 2 }, diwali = { '10-26', 2 }, hanukkah = { '12-20', 9 } },
}
local OUTFITS = {}
for name in ('christmas winter spring summer autumn halloween newyear lunar valentine stpatrick holi eid easter july4 diwali bonfire thanksgiving hanukkah'):gmatch('%S+') do OUTFITS[name] = true end

local function dayNumber(year, month, day) return math.floor(os.time({ year = year, month = month, day = day, hour = 12 }) / 86400 + .5) end

-- Easter Sunday's month and day, by the usual church calendar sum
local function easter(year)
    local a, b, c = year % 19, math.floor(year / 100), year % 100
    local h = (19 * a + b - math.floor(b / 4) - math.floor((b - math.floor((b + 8) / 25) + 1) / 3) + 15) % 30
    local l = (32 + 2 * (b % 4) + 2 * math.floor(c / 4) - h - c % 4) % 7
    local n = h + l - 7 * math.floor((a + 11 * h + 22 * l) / 451) + 114
    return math.floor(n / 31), n % 31 + 1
end

-- What he could wear on a date. Holidays come before the time of year, and if two fall together either can be picked
function season(month, day, year)
    local today, found = dayNumber(year, month, day), {}
    local function on(name, from, to) if today >= from and today <= (to or from) then found[#found + 1] = name end end
    local function fixed(name, m, d, m2, d2) on(name, dayNumber(year, m, d), m2 and dayNumber(year, m2, d2)) end
    fixed('newyear', 1, 1)
    fixed('newyear', 12, 31)
    fixed('valentine', 2, 13, 2, 14)
    fixed('stpatrick', 3, 17)
    fixed('july4', 7, 3, 7, 4)
    fixed('halloween', 10, 18, 10, 31)
    fixed('bonfire', 11, 5)
    fixed('christmas', 12, 1, 12, 26)
    local sunday = dayNumber(year, easter(year))
    on('easter', sunday - 2, sunday + 1)
    local thursday = 1 + (5 - os.date('*t', os.time({ year = year, month = 11, day = 1, hour = 12 })).wday) % 7 + 21      -- the fourth
    fixed('thanksgiving', 11, thursday, 11, thursday + 1)
    for _, y in ipairs({ year - 1, year }) do      -- Hanukkah can run into January
        for name, when in pairs(MOVES[y] or {}) do
            local m, d = when[1]:match('(%d+)-(%d+)')
            local from = dayNumber(y, tonumber(m), tonumber(d))
            on((name:gsub('^eid%a+', 'eid')), from, from + when[2] - 1)
        end
    end
    if #found == 0 then
        found[1] = (month >= 3 and month <= 5) and 'spring' or (month >= 6 and month <= 8) and 'summer' or (month >= 9 and month <= 11) and 'autumn' or 'winter'
    end
    return found
end

-- Season= in Simmerby.ini picks one by hand. Empty goes by the date, and off means none
function dress()
    local chosen = SKIN:GetVariable('Season', '')
    if chosen == '' then
        local choices = season(tonumber(os.date('%m')), tonumber(os.date('%d')), tonumber(os.date('%Y')))
        chosen = choices[math.random(#choices)]
    end
    outfit = OUTFITS[chosen] and chosen or nil
    if outfit then SKIN:Bang('!SetOption', 'hat', 'ImageName', SKIN:GetVariable('CURRENTPATH') .. 'Art\\hat_' .. outfit .. '.png') end
end

function Say(on)
    if on then SKIN:Bang('!SetOption', 'BubbleText', 'Text', bubble) end
    SKIN:Bang(on and '!ShowMeterGroup' or '!HideMeterGroup', 'Bubble')
end

-- ---------- being played with, only while no game is open ----------

local TICKLE = 240      -- how much wriggling of the mouse it takes
local STAYS = 6         -- seconds he stays after you stop

local function gameFile() return SKIN:GetVariable('SETTINGSPATH') .. 'MrSimmerby-game.txt' end
local function flagFile() return SKIN:GetVariable('SETTINGSPATH') .. 'MrSimmerby-touch.txt' end

local function canTouch()
    if SKIN:GetVariable('Touch', '1') ~= '1' then return false end
    local f = io.open(gameFile(), 'r')
    if not f then return false end      -- no Watch, so no way to know: stay click-through
    local stamp, open = (f:read('*l') or ''):match('^(%d+)\t(%d)$')
    f:close()
    return open == '0' and math.abs(os.time() - tonumber(stamp)) <= 5
end

local function shout(text)
    if text == shouting then return end
    shouting = text
    if text then
        SKIN:Bang('!SetOption', 'BubbleText', 'Text', text)
        SKIN:Bang('!ShowMeterGroup', 'Bubble')
        SKIN:Bang('!UpdateMeter', 'BubbleText')
    else
        SKIN:Bang('!HideMeterGroup', 'Bubble')
    end
end

local function setTouch(on)
    if on == touching then return end
    touching = on
    if on then
        local f = io.open(flagFile(), 'w')
        if f then f:close() end
    else
        os.remove(flagFile())
        held, mx, fly, lidOpen, giggleUntil, grumpyUntil = nil, -1, nil, false, 0, 0
        spring.lidx.to, spring.lidy.to = 0, 0
        shout(nil)
    end
end

-- The mouse in the same units as the pictures
local function inArt(x, y)
    local scale = big * spring.size.at
    return (x - W / 2) / scale + MIDDLE, (y - H) / scale + GROUND
end

local function onHim(x, y)
    local ax, ay = inArt(x, y)
    return math.abs(ax - MIDDLE) < 230 and ay > 60 and ay < GROUND
end

-- ---------- throwing ----------

local GRAVITY, TOP_SPEED, RECENT = 2600, 3500, .12     -- pixels a second, and how far back a throw is measured

-- How fast he comes off the floor, the ceiling or a side, given how fast he hit it (never negative)
local function bounce(speed)
    return math.min(speed * .5, 1100)       -- half as fast, like a heavy kettle, and never a rocket off a hard throw
end

-- Every monitor, so he can be carried or thrown from one to the next. walls is the far left and right of them all
local function survey()
    local function get(name, n) return tonumber((SKIN:ReplaceVariables('#' .. name .. '@' .. n .. '#'))) end
    monitors = {}
    for n = 1, 8 do      -- Rainmeter repeats monitor 1 for any that don't exist, which does no harm here
        local x, y, w, h = get('SCREENAREAX', n), get('SCREENAREAY', n), get('SCREENAREAWIDTH', n), get('SCREENAREAHEIGHT', n)
        if x and y and w and h then monitors[#monitors + 1] = { x = x, y = y, w = w, h = h } end
    end
    walls = { math.huge, -math.huge }
    for _, m in ipairs(monitors) do walls = { math.min(walls[1], m.x), math.max(walls[2], m.x + m.w - W) } end
end

-- The floor and ceiling are those of the monitor his middle is over
local function under(x, y)
    local cx, cy, near = x + W / 2, y + H / 2, math.huge
    for _, m in ipairs(monitors) do
        local off = math.abs(cy - (m.y + m.h / 2))
        if cx >= m.x and cx < m.x + m.w and off < near then near, floor, ceiling = off, m.y + m.h - H, m.y end
    end
end

local function track(x, y)
    local now = os.clock()
    trail[#trail + 1] = { t = now, x = x, y = y }
    while trail[1].t < now - RECENT do table.remove(trail, 1) end
end

-- How fast you were moving him as you let go. Nothing if you'd stopped first
local function flick()
    local first, latest = trail[1], trail[#trail]
    if not latest or os.clock() - latest.t > .08 or latest.t - first.t < .02 then return 0, 0 end
    local span = latest.t - first.t
    local function cap(v) return math.max(-TOP_SPEED, math.min(TOP_SPEED, v)) end
    return cap((latest.x - first.x) / span), cap((latest.y - first.y) / span)
end

-- One tick in the air, or sliding along the floor
local function soar(now, dt)
    local vx, vy = fly.vx, fly.vy + GRAVITY * dt
    local x, y = fly.x + vx * dt, fly.y + vy * dt
    if x < walls[1] then x, vx = walls[1], bounce(-vx) elseif x > walls[2] then x, vx = walls[2], -bounce(vx) end
    under(x, y)
    if y < ceiling and vy < 0 then y, vy = ceiling, bounce(-vy) end
    if y >= floor then
        if vy > 250 then spring.squash.speed = math.min(4, vy / 300) end
        local up = bounce(vy)
        y, vy = floor, up > 120 and -up or 0       -- tiny hops would jitter for ever
        vx = vx * math.max(0, 1 - dt * 6)
    end
    fly.x, fly.y, fly.vx, fly.vy = x, y, vx, vy
    SKIN:Bang('!Move', tostring(math.floor(x + .5)), tostring(math.floor(y + .5)))
    lastTouch = now
    if y >= floor and vy == 0 and math.abs(vx) < 30 then fly, grumpyUntil = nil, now + 1.8 end
end

-- shoo.exe calls this as the mouse moves over his window. -1, -1 means it has left
function Mouse(x, y)
    if not touching then return end
    if x < 0 then
        if held then Release() end
        mx = -1
        return
    end
    local dx, dy = mx >= 0 and x - mx or 0, mx >= 0 and y - my or 0
    mx, my = x, y
    if held == 'him' then
        local nx, ny = SKIN:GetX() + x - grabX, SKIN:GetY() + y - grabY
        under(nx, ny)
        ny = math.min(floor, ny)
        SKIN:Bang('!Move', tostring(nx), tostring(ny))
        track(nx, ny)
        moved = moved + math.abs(dx) + math.abs(dy) + math.abs(x - grabX) + math.abs(y - grabY)
        lastTouch = os.clock()
    elseif held == 'lid' then
        local scale = big * spring.size.at
        local lx, ly = (x - grabX) / scale, (y - grabY) / scale
        moved = math.max(moved, math.abs(x - grabX) + math.abs(y - grabY))
        spring.lidx.at, spring.lidx.to = lx, lx
        spring.lidy.at, spring.lidy.to = ly, ly
        lastTouch = os.clock()
    elseif onHim(x, y) then
        tickle = tickle + math.abs(dx) + math.abs(dy)
        lastTouch = os.clock()
        if tickle > TICKLE then giggleUntil, tickle = os.clock() + 1.6, 0 end
    end
end

function Press()
    if not touching or mx < 0 then return end
    local ax, ay = inArt(mx, my)
    local onLid = math.abs(ax - MIDDLE) < 150 and ay > 40 + lidNow and ay < (lidOpen and 420 or 250 + lidNow) and spring.up.at > .8      -- open, the rim shuts it too
    held, grabX, grabY, moved, lastTouch, fly, trail = onLid and 'lid' or 'him', mx, my, 0, os.clock(), nil, {}
end

function Release()
    local was = held
    if not was then return end
    held, lastTouch = nil, os.clock()
    spring.lidx.to, spring.lidy.to = 0, 0
    if was == 'lid' then
        if moved < 6 then lidOpen = not lidOpen; spring.gap.speed = 5 end
    else
        local x, y = SKIN:GetX(), SKIN:GetY()
        local vx, vy = flick()
        if y < floor - 2 or math.abs(vx) + math.abs(vy) > 250 then
            fly = { x = x, y = y, vx = vx, vy = vy }
        elseif moved < 6 then
            giggleUntil = os.clock() + 1.2
        end
    end
end

-- What his face and body do about it. Returns true while the visit should wait for you
local function play(now, dt)
    over = {}
    if now >= nextCheck then
        nextCheck = now + .5
        setTouch(visit ~= SHOOED and canTouch())
    end
    if not touching then return false end
    tickle = math.max(0, tickle - dt * 260)
    if fly then soar(now, dt) end
    if lidOpen and now - lastTouch > 15 then lidOpen = false end      -- or he'd never leave
    local busy = held or fly or lidOpen or now - lastTouch < STAYS
    if not busy then shout(nil) return false end
    over.up, over.grass = 1, held == 'him' and 0 or 1
    if not lidOpen then over.head = 1 end
    if mx >= 0 then over.lookx, over.looky = math.max(-1, math.min(1, (mx - W / 2) / 70)), math.max(-1, math.min(1, (my - H * .55) / 70)) end
    if held == 'him' or fly then
        over.brow, over.mouth, over.sleepy, over.hands, over.tail, over.head = 1, fly and 1.1 or .8, 0, 1, 1, 1
        over.lean = math.sin(now * 9) * 6
        shout(not fly and 'put me down!' or math.abs(fly.vx) > 300 and 'wheee!' or 'aaaah!')
    elseif held == 'lid' then
        over.brow, over.mouth, over.sleepy, over.hands = 1, .5, 0, 1
        shout('oi! my lid!')
    elseif now < giggleUntil then
        over.sleepy, over.mouth, over.brow, over.hands, over.tail = .7, .9, .8, 1, 1
        over.lean = math.sin(now * 24) * 5
        shout('hee hee hee!')
    elseif now < grumpyUntil then
        over.brow, over.sleepy, over.mouth = -1, .45, 0
        shout('hmph.')
    elseif lidOpen then
        over.gap, over.tilt = 2.6, -22
        shout(nil)
    else
        shout(nil)
    end
    return true
end

-- ---------- starting and stopping ----------

function Initialize()
    where, shown, drawn, spring = {}, {}, {}, {}
    for name, s in pairs(SPRINGS) do spring[name] = { at = s[1], to = s[1], speed = 0, stiff = s[2], damp = 2 * s[3] * math.sqrt(s[2]) } end
    for _, part in ipairs(PARTS) do shown[part] = true end
    local size = (tonumber(SKIN:GetVariable('Size')) or 100) / 100
    W, H, big = 310 * size, 290 * size, BASE * size
    visit, last, over, touching = nil, os.clock(), {}, false
    walk = { from = 0, to = 0, start = 0, time = 1 }
    nextBlink, blinkAt, yawnAt, step = 3, -9, -9, 0
    math.randomseed(os.time())
    local order = SKIN:GetVariable('Order')
    local level, heat, stamp, caller, screen, side, note = order:match('^(%d)|([%d.]+)|(%d+)|(.-)|([%w,:-]*)|(%a*)|?([%w ]*)$')
    if level and math.abs(os.time() - tonumber(stamp)) <= FRESH then
        SKIN:Bang('!WriteKeyValue', 'Variables', 'Order', 'done ' .. order)      -- so a restart doesn't play it again
        Begin(tonumber(level), tonumber(heat), caller, screen, side, note)
    else leftover = true end
end

-- Which monitor to use. "auto:x,y" means one the game isn't on, where x,y is the corner of the game's monitor
local function choose(screen)
    local function corner(n) return SKIN:ReplaceVariables('#SCREENAREAX@' .. n .. '#,#SCREENAREAY@' .. n .. '#') end
    local game = screen:match('^auto:(.*)$')
    if not game then return screen end
    if game == '' then game = corner(1) end
    for n = 1, 8 do
        -- Rainmeter gives monitor 1 for any that don't exist
        if corner(n) ~= game and (n == 1 or corner(n) ~= corner(1)) then return tostring(n) end
    end
    return '1'
end

-- heat is how far round the gauge the needle goes, from 0 to 1
function Begin(level, heat, caller, screen, side, note)
    Say(false)
    setTouch(false)
    os.remove(flagFile())
    held, mx, my, tickle, lastTouch, giggleUntil, grumpyUntil, nextCheck, lidOpen, fly, lidNow, shouting = nil, -1, -1, 0, -99, 0, 0, os.clock() + 1, false, nil, 0, nil
    bubble = 'Time for a little break?' .. (note and note ~= '' and '\n' .. note or '')
    dress()
    owner, gauge, toRight = caller, math.max(0, math.min(1, heat)), side == 'right'
    visit, clock, at, dismissed = VISITS[math.max(1, math.min(#VISITS, level))], -.6, 1, false      -- gives shoo.exe time to start
    local hour = tonumber(os.date('%H'))
    late = SKIN:GetVariable('Nightcap') == '1' or SKIN:GetVariable('Nightcap') == '' and (hour >= 23 or hour < 5)
    screen = choose(screen)
    local function edge(name)
        return tonumber((SKIN:ReplaceVariables('#' .. name .. '@' .. screen .. '#'))) or tonumber(SKIN:GetVariable(name)) or 0
    end
    SKIN:Bang('!ClickThrough', '1')      -- in case shoo.exe can't run
    local x = edge('SCREENAREAX') + (toRight and edge('SCREENAREAWIDTH') - W or 0)
    floor = edge('SCREENAREAY') + edge('SCREENAREAHEIGHT') - H
    ceiling, trail = edge('SCREENAREAY'), {}
    survey()
    SKIN:Bang('!Move', tostring(x), tostring(floor))
    SKIN:Bang('["' .. SKIN:MakePathAbsolute('shoo.exe') .. '" "' .. SKIN:MakePathAbsolute(SKIN:GetVariable('CURRENTFILE')) .. '" "' .. SKIN:GetVariable('CURRENTCONFIG') .. '" "' .. SKIN:GetVariable('Key') .. '" "' .. flagFile() .. '"]')
end

-- Another preview while he's still here
function Again(level, heat, screen, side)
    if owner ~= '' then return end      -- this is a real visit, so let him finish
    Begin(level, heat, '', screen, side)
    for name, s in pairs(SPRINGS) do
        spring[name].to, spring[name].stiff, spring[name].damp = s[1], s[2], 2 * s[3] * math.sqrt(s[2])
    end
    walk = { from = 0, to = 0, start = 0, time = 1 }
end

local function hurry(shooed)
    if not visit or visit == SHOOED then return end
    setTouch(false)
    over = {}
    visit, clock, at, dismissed = SHOOED, 0, 1, shooed
    for _, name in ipairs({ 'head', 'up', 'grass' }) do
        spring[name].stiff, spring[name].damp = 190, 22
    end
end
function Shoo() hurry(true) end        -- the keyboard shortcut
function Leave() hurry(false) end      -- the game closed, or he was turned off

local function stop()
    setTouch(false)
    visit = nil
    if owner and owner ~= '' then SKIN:Bang('!CommandMeasure', 'MeasureVisits', 'Gone(' .. tostring(dismissed) .. ')', owner) end
    SKIN:Bang('!DeactivateConfig')
end

-- ---------- acting ----------

local function kick(what)
    if what == 'rattle' then spring.gap.speed, spring.tilt.speed = 4, 90
    elseif what == 'plonk' then spring.squash.speed = 2.2
    elseif what == 'burst' then spring.squash.speed = -3
    elseif what == 'bonk' then spring.squash.speed, spring.head.speed = 3.4, -2.2 end
end

local function act(now)
    while visit[at] and clock >= visit[at][1] do
        local cue = visit[at]
        at = at + 1
        for key, value in pairs(cue) do
            if spring[key] then spring[key].to = value end
        end
        if cue.say ~= nil then Say(cue.say) end
        if cue.kick then kick(cue.kick) end
        if cue.blink then blinkAt = now end
        if cue.yawn and late then yawnAt = now end
        if cue.outside then
            walk.from, walk.to = 1, 1
            for _, name in ipairs({ 'up', 'head', 'hands', 'tail' }) do spring[name].at = 1 end
        end
        if cue.walk then walk = { from = walk.to, to = cue.walk, start = clock, time = cue.pace } end
        if cue.stop then return true end
    end
end

local function swing(s, dt, want)
    for _ = 1, 2 do
        s.speed = s.speed + (((want or s.to) - s.at) * s.stiff - s.speed * s.damp) * dt / 2
        s.at = s.at + s.speed * dt / 2
    end
    return s.at
end

-- ---------- matrices: { a, b, c, d, x, y } turns a point into a*px + c*py + x, b*px + d*py + y ----------

local function join(m, n)      -- n first, then m
    return { m[1] * n[1] + m[3] * n[2], m[2] * n[1] + m[4] * n[2], m[1] * n[3] + m[3] * n[4], m[2] * n[3] + m[4] * n[4],
        m[1] * n[5] + m[3] * n[6] + m[5], m[2] * n[5] + m[4] * n[6] + m[6] }
end

-- Turns by some degrees and stretches around a point, then moves
local function pose(px, py, degrees, sx, sy, x, y)
    local r = math.rad(degrees)
    local c, s = math.cos(r), math.sin(r)
    local a, b, e, d = c * sx, s * sx, -s * sy, c * sy
    return { a, b, e, d, px - a * px - e * py + (x or 0), py - b * px - d * py + (y or 0) }
end

local function put(part, m)
    if (m ~= nil) ~= shown[part] then
        shown[part] = m ~= nil
        SKIN:Bang(m and '!ShowMeter' or '!HideMeter', part)
    end
    if not m then return end
    local text = string.format('%.4f;%.4f;%.4f;%.4f;%.2f;%.2f', unpack(m))
    if text ~= drawn[part] then
        drawn[part] = text
        SKIN:Bang('!SetOption', part, 'TransformationMatrix', text)
    end
end

local function clamp(v, low, high) return math.max(low, math.min(high, v)) end

local function draw(now, dt)
    local v = {}
    for name, s in pairs(spring) do v[name] = swing(s, dt, over[name]) end
    if v.gap < 0 and spring.gap.to == 0 then      -- the lid bounces on the rim
        spring.gap.at, spring.gap.speed, v.gap = 0, math.abs(spring.gap.speed) * .35, 0
    end
    local out = v.head > .03
    local shake = v.boil * (math.sin(now * 47) + math.sin(now * 31)) * .5

    -- walking: where he is, and how far through a step
    local way = clamp((clock - walk.start) / walk.time, 0, 1)
    local far = W / big * .5 + 290
    local from, to = walk.from * far, walk.to * far
    local along = from + (to - from) * way
    local moving = from ~= to and way < 1 or held == 'him' or fly ~= nil
    step = moving and step + dt * 9.5 or step * (1 - math.min(1, dt * 8))
    local stride = moving and 1 or 0
    local bob = math.abs(math.sin(step)) * 11 * stride

    local scale = big * v.size
    local world = { scale, 0, 0, scale, W / 2 - MIDDLE * scale, H - GROUND * scale }
    local breath = math.sin(now * 2.1) * .008
    local fat = clamp(v.squash + breath, -.3, .3)
    local side = toRight and 1 or -1
    local body = join(world, pose(MIDDLE, 690, v.lean + shake * 1.6 + math.sin(step) * 4.5 * stride, 1 + fat, 1 - fat, along * side + shake * 3, (1 - v.up) * 640 - bob))

    for i, leg in ipairs({ 'legl', 'legr' }) do
        local lift = math.max(0, math.sin(step + (i - 1) * math.pi)) * stride
        put(leg, moving and join(body, pose(i == 1 and 256 or 388, 620, lift * 14 * side, 1, 1, 0, bob - lift * 20)) or nil)
    end
    put('back', moving and body or nil)
    put('still', not moving and body or nil)      -- with the legs joined on, as every extra picture costs CPU
    put('front', body)
    put('tail', v.tail > .04 and join(body, pose(113, 420, math.sin(now * 2.7) * 9 + math.sin(now * 1.3) * 5, .3 + .7 * v.tail, .2 + .8 * v.tail, 0, (1 - v.tail) * 24)) or nil)
    put('needle', join(body, pose(320, 557, -105 + gauge * 210 + math.sin(now * 13) * (1 + 5 * v.boil) + shake * 5, 1, 1)))

    -- the two eyes in the dark, before he comes out
    local blink = clamp(1 - math.abs((now - blinkAt) / .16 - .5) * 2, 0, 1)
    if now > nextBlink then
        blinkAt, nextBlink = now, now + 2 + math.random() * 3.5
    end
    local dark = not out and v.gap > .08
    put('gloom', dark and join(body, pose(320, 440, 0, 1, clamp(.25 + .75 * v.gap, 0, 1.15))) or nil)
    put('glow', dark and v.gap > .3 and join(body, pose(320, 408, 0, 1, math.max(.06, 1 - blink), v.lookx * 22, 4)) or nil)

    -- his head squeezes as it goes down into the kettle
    local down = (1 - v.head) * 250
    local tall = 1 - .45 * clamp(1 - v.head, 0, 1)
    local head = join(body, pose(320, 206, math.sin(now * 1.7) * 1.2 + v.lean * .5, 1, tall, v.lookx * 3, down))
    local gills = clamp((v.head - .55) / .35, 0, 1.1)
    for _, name in ipairs({ 'head', 'browl', 'browr', 'pupils' }) do if not out then put(name, nil) end end
    local yawn = clamp(1 - math.abs((now - yawnAt) / 1.9 - .5) * 2, 0, 1)
    yawn = math.min(1, yawn * 1.8)
    if out then
        put('head', head)
        put('pupils', join(head, { 1, 0, 0, 1, v.lookx * 9, v.looky * 8 }))
        put('browl', join(head, pose(250, 248, -v.brow * 13, 1, 1, 0, -v.brow * 7 - yawn * 8)))
        put('browr', join(head, pose(390, 248, v.brow * 13, 1, 1, 0, -v.brow * 7 - yawn * 8)))
    end
    local flap = math.sin(now * 5.3) * .05 + math.sin(now * 2.2) * .05 + shake * .1
    put('gills', gills > .05 and join(head, pose(320, 300, math.sin(now * 3.1) * 1.5, gills * (1 + flap * .4), (.4 + .6 * gills) * (1 + flap))) or nil)
    local lids = clamp(math.max(v.sleepy + (late and .22 or 0), blink, yawn), 0, 1)
    put('lids', out and lids > .05 and join(head, pose(320, 259, 0, 1, lids)) or nil)
    local open = clamp(math.max(v.mouth + (v.mouth > .3 and math.sin(now * 11) * .06 or 0), yawn), 0, 1.15)
    put('mouth', out and open > .1 and join(head, pose(320, 362, 0, 1 - yawn * .25, open)) or nil)
    put('shut', out and open <= .1 and head or nil)

    local hands = clamp(v.hands, 0, 1.15)
    local grip = hands > .05 and join(body, pose(320, 428, 0, 1, hands)) or nil
    put('handl', v.wave > .05 and grip or nil)
    put('hands', v.wave <= .05 and grip or nil)
    put('arm', v.wave > .05 and join(body, pose(430, 462, math.sin(now * 9) * 13 * clamp(v.wave, 0, 1) + (1 - v.wave) * 40, v.wave, v.wave)) or nil)

    -- the lid sits on the rim, or on his head like a hat
    local rattle = v.boil * math.abs(math.sin(now * 23)) * 12
    lidNow = math.min(202, down * .808) - v.gap * 70 - rattle + v.lidy
    local lid = join(body, pose(320, 238, v.tilt + v.lidx * .08 + shake * 5 + math.sin(now * 1.7) * 1.2 * clamp(v.head, 0, 1), 1, 1, v.lookx * 3 * v.head + v.lidx, lidNow))
    put('lid', lid)
    put('hat', outfit and lid or nil)
    put('cap', late and not outfit and lid or nil)
    put('scarf', (outfit == 'winter' or outfit == 'christmas') and body or nil)
    put('mug', v.mug > .05 and join(body, pose(476, 470, math.sin(now * 2.3) * 3, v.mug, v.mug)) or nil)

    -- puffs rise from behind him, growing and then shrinking away
    for i = 1, 3 do
        local p = (now * .42 + i / 3) % 1
        local s = math.sin(p * math.pi) ^ .7 * clamp(v.steam, 0, 1.5) * (.5 + p * .45)
        local x, y = ({ 178, 466, 322 })[i], ({ 400, 400, 240 })[i]
        put('steam' .. i, s > .06 and join(body, pose(320, 385, math.sin(now + i * 2) * 14, s, s, x - 320 + math.sin(now * 1.6 + i) * 12, y - 385 - p * 190)) or nil)
    end

    local grow = clamp(v.grass, 0, 1.2)
    put('grass', grow > .02 and join(world, { 1, 0, -math.sin(now * 1.4) * .05 * grow, grow, math.sin(now * 1.4) * .05 * grow * 752, 752 - 752 * grow }) or nil)
end

function Update()
    local now = os.clock()
    local dt = math.min(.08, now - last)
    last = now
    if leftover then
        leftover = nil
        SKIN:Bang('!DeactivateConfig')
    end
    if not visit then return 0 end
    if not play(now, dt) then clock = clock + dt end
    if act(now) then stop() return 0 end
    draw(now, dt)
    return clock
end
