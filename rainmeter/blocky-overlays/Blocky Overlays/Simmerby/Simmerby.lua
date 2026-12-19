-- Moves Mr Simmerby, a newt who lives in a kettle. Visits.lua in the Play Time overlay opens this skin when a visit
-- is due and it closes itself afterwards, so it uses nothing in between.
--
-- He's a paper puppet: each picture in Art is one part, and every part gets its own matrix on every tick.
-- The visits below only set where things should end up. Springs do the moving, which gives the wobble.

local BASE = 0.31           -- how big he's drawn, compared to the pictures
local MIDDLE, GROUND = 320, 745
local FRESH = 15            -- seconds an order is good for. Anything older is left over from a restart

local PARTS = { 'steam1', 'steam2', 'steam3', 'tail', 'legl', 'legr', 'back', 'still', 'gloom', 'glow', 'gills', 'head', 'pupils', 'lids',
    'browl', 'browr', 'shut', 'mouth', 'arm', 'front', 'needle', 'handl', 'hands', 'lid', 'cap', 'grass' }

-- What each spring is: where it starts, how stiff it is and how much it wobbles (1 = not at all)
local SPRINGS = {
    grass = { 0, 60, .5 }, up = { 0, 70, .55 }, head = { 0, 60, .6 }, gap = { 0, 160, .38 }, tilt = { 0, 110, .35 }, mouth = { 0, 170, .6 },
    sleepy = { 0, 150, .9 }, lookx = { 0, 130, .8 }, looky = { 0, 130, .8 }, brow = { 0, 140, .5 }, tail = { 0, 50, .5 }, wave = { 0, 90, .55 },
    hands = { 0, 150, .5 }, size = { 1, 40, .6 }, lean = { 0, 60, .45 }, squash = { 0, 240, .25 }, boil = { 0, 30, 1 }, steam = { 0, 20, 1 },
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
local SHOOED = { { 0, sleepy = 0, brow = 1, gap = .9, mouth = .5, wave = 0, hands = 0, lookx = 0, size = 1, lean = 0, boil = 0 }, { .35, head = 0, gap = 0, tilt = 0, mouth = 0, tail = 0, steam = 0 },
    { .6, kick = 'plonk' }, { .75, up = 0 }, { 1.05, grass = 0 }, { 1.6, stop = true } }

-- ---------- starting and stopping ----------

function Initialize()
    where, shown, drawn, spring = {}, {}, {}, {}
    for name, s in pairs(SPRINGS) do spring[name] = { at = s[1], to = s[1], speed = 0, stiff = s[2], damp = 2 * s[3] * math.sqrt(s[2]) } end
    for _, part in ipairs(PARTS) do shown[part] = true end
    local size = (tonumber(SKIN:GetVariable('Size')) or 100) / 100
    W, H, big = 310 * size, 290 * size, BASE * size
    visit, last = nil, os.clock()
    walk = { from = 0, to = 0, start = 0, time = 1 }
    nextBlink, blinkAt, yawnAt, step = 3, -9, -9, 0
    math.randomseed(os.time())
    local order = SKIN:GetVariable('Order')
    local level, heat, stamp, caller, screen, side = order:match('^(%d)|([%d.]+)|(%d+)|(.-)|([%w,:-]*)|(%a*)$')
    if level and math.abs(os.time() - tonumber(stamp)) <= FRESH then
        SKIN:Bang('!WriteKeyValue', 'Variables', 'Order', 'done ' .. order)      -- so a restart doesn't play it again
        Begin(tonumber(level), tonumber(heat), caller, screen, side)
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
function Begin(level, heat, caller, screen, side)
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
    SKIN:Bang('!Move', tostring(x), tostring(edge('SCREENAREAY') + edge('SCREENAREAHEIGHT') - H))
    SKIN:Bang('["' .. SKIN:MakePathAbsolute('shoo.exe') .. '" "' .. SKIN:MakePathAbsolute(SKIN:GetVariable('CURRENTFILE')) .. '" "' .. SKIN:GetVariable('CURRENTCONFIG') .. '" "' .. SKIN:GetVariable('Key') .. '"]')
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
    visit, clock, at, dismissed = SHOOED, 0, 1, shooed
    for _, name in ipairs({ 'head', 'up', 'grass' }) do
        spring[name].stiff, spring[name].damp = 190, 22
    end
end
function Shoo() hurry(true) end        -- the keyboard shortcut
function Leave() hurry(false) end      -- the game closed, or he was turned off

local function stop()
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

local function swing(s, dt)
    for _ = 1, 2 do
        s.speed = s.speed + ((s.to - s.at) * s.stiff - s.speed * s.damp) * dt / 2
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
    for name, s in pairs(spring) do v[name] = swing(s, dt) end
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
    local moving = from ~= to and way < 1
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
    local lid = join(body, pose(320, 238, v.tilt + shake * 5 + math.sin(now * 1.7) * 1.2 * clamp(v.head, 0, 1), 1, 1, v.lookx * 3 * v.head, math.min(202, down * .808) - v.gap * 70 - rattle))
    put('lid', lid)
    put('cap', late and lid or nil)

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
    clock = clock + dt
    if act(now) then stop() return 0 end
    draw(now, dt)
    return clock
end
