-- Farm shopping lists. Each farm's list is saved after every change, next to Rainmeter.ini so that updating
-- the overlays can't wipe it: BlockyOverlays-list.txt is the first farm, then BlockyOverlays-list2.txt and so on.

local MAX_ITEMS = 60          -- a double chest is 54 slots
local MAX_FARMS = 8
local ROWS = 50               -- must match the number of Row meters in FarmList.ini
local SIZES = 50              -- and the number of Size meters
local ROWS_Y, UNIT = 36, 15   -- each line of a name is 1 unit tall, and so is an item's number
local TEXT_H = 13             -- how far apart the two lines of a long name are
local DEFAULT_SIZE = 26       -- the tallest the list gets before it scrolls, in units, until you drag it

-- What to do with a scan when the farm already has a list
local CHOICES = {
    { 'i have these', "Sets how many you've got of each thing on your list" },
    { 'i have more', "Adds to how many you've got, such as from a second chest" },
    { 'add to list', 'Adds these to what you need' },
    { 'replace list', 'Swaps your list for these' },
    { 'cancel', 'Leaves your list as it is' },
}
-- Short names people type, for finding recipes and matching scans
local SHORT = { redstone = 'redstone dust', repeater = 'redstone repeater', comparator = 'redstone comparator', quartz = 'nether quartz',
    ['iron block'] = 'block of iron', ['gold block'] = 'block of gold', ['redstone block'] = 'block of redstone',
    ['shulker box'] = 'undyed shulker box' }

function Initialize()
    folder = SKIN:GetVariable('CURRENTPATH')
    saved = SKIN:GetVariable('SETTINGSPATH') .. 'BlockyOverlays-'
    moveOld()
    farm = 1                 -- which farm is showing
    menu = false             -- is the farm picker open?
    size = DEFAULT_SIZE      -- how tall the list can get, in units
    top = 1                  -- the first line showing, for scrolling
    lines, shown = {}, {}    -- everything that could be showing, and which line each Row meter has
    opened = {}              -- which items have their ingredients showing
    sizing = false           -- is the bottom edge being dragged?
    waiting = nil            -- when the upload button was pressed, while the screenshot is being read
    offer = nil              -- a list read from a screenshot, waiting for a yes or no
    note, noteUntil = '', 0  -- a short message at the bottom left
    title, items, collapsed = '', {}, false
    mode = nil               -- what the text box is asking for: 'name', 'item' or 'count'
    pending = nil            -- open the text box again on the next update
    sureUntil, undoUntil, snapshot = 0, 0, nil
    local f = io.open(saved .. 'farm.txt', 'r')
    if f then
        farm = tonumber(f:read('*l')) or 1
        local high, px = (f:read('*l') or ''):match('^(%d+)(p?x?)')
        if high then size = tonumber(high) * (px == 'px' and 1 or 19) / UNIT end    -- older versions counted in steps of 19
        size = math.max(2, math.min(SIZES, math.floor(size + 0.5)))
        f:close()
    end
    if not exists(farm) then farm = farms()[1] or 1 end
    load()
    loadRecipes()
    dirty = true
    SKIN:Bang('!ZPos', '2')
end

-- ---------- saving ----------

local function fileOf(n) return 'list' .. (n == 1 and '' or n) .. '.txt' end
function pathOf(n) return saved .. fileOf(n) end

-- Older versions kept the lists in this folder, which the installer moves into @Backup when updating.
-- Copies them over the first time
function moveOld()
    local new = io.open(saved .. 'farm.txt', 'r')
    if new then return new:close() end
    local backup = SKIN:GetVariable('SKINSPATH') .. '@Backup\\' .. SKIN:GetVariable('CURRENTCONFIG') .. '\\'
    for n = 0, MAX_FARMS do
        local name = n == 0 and 'farm.txt' or fileOf(n)
        local from = io.open(folder .. name, 'r') or io.open(backup .. name, 'r')
        local to = from and io.open(saved .. name, 'w')
        if to then to:write(from:read('*a')) to:close() end
        if from then from:close() end
    end
    local f = io.open(saved .. 'farm.txt', 'r')
    if f then f:close() else
        f = io.open(saved .. 'farm.txt', 'w')
        if f then f:write('1\n') f:close() end
    end
end

function exists(n)
    local f = io.open(pathOf(n), 'r')
    if f then f:close() end
    return f ~= nil
end

-- Numbers of the farms that have a list, in order
function farms()
    local found = {}
    for n = 1, MAX_FARMS do if exists(n) then found[#found + 1] = n end end
    return found
end

function nameOf(n)
    if n == farm then return title ~= '' and title or 'farm ' .. n end
    local f = io.open(pathOf(n), 'r')
    local name = f and (f:read('*l') or ''):match('^%d\t(.+)$')
    if f then f:close() end
    return name or 'farm ' .. n
end

function load()
    title, items, collapsed = '', {}, false
    local f = io.open(pathOf(farm), 'r')
    if not f then return end
    local flag, name = (f:read('*l') or ''):match('^(%d)\t(.*)$')
    collapsed, title = flag == '1', name or ''
    for line in f:lines() do
        local got, need, item = line:match('^(%d+)\t(%d+)\t(.+)$')
        if item and #items < MAX_ITEMS then
            items[#items + 1] = { name = item, got = tonumber(got), need = tonumber(need) }
        end
    end
    f:close()
end

function save()
    local f = io.open(pathOf(farm), 'w')
    if not f then return end
    f:write(collapsed and '1' or '0', '\t', title, '\n')
    for _, it in ipairs(items) do f:write(it.got, '\t', it.need, '\t', it.name, '\n') end
    f:close()
end

-- Remembers which farm is showing and how tall the list is
local function savePlace()
    local f = io.open(saved .. 'farm.txt', 'w')
    if f then f:write(farm, '\n', size * UNIT, 'px\n') f:close() end
end

function changed()
    save()
    render()
end

local function remember()
    snapshot = { title = title, items = {} }
    for i, it in ipairs(items) do snapshot.items[i] = { name = it.name, got = it.got, need = it.need } end
    undoUntil = os.time() + 10
end

-- ---------- text ----------

-- Remove characters that mean something special to Rainmeter or the save file
local function clean(s)
    return ((s or ''):gsub('[%c#%[%]"%%$|]', ' '):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', ''))
end

-- "4" = 4, "2s" = 2 stacks = 128
local function amount(n, s)
    n = tonumber(n) * (s ~= '' and 64 or 1)
    return math.min(9999, n)
end

local function parseItem(text)
    local name, n, s = text:match('^(.-) x?(%d+)([sS]?)$')
    if not name then n, s, name = text:match('^(%d+)([sS]?)x? (.+)$') end
    if not name then return text, 1 end
    return name, math.max(1, amount(n, s))
end

local function stacks(n)
    if n < 64 then return tostring(n) end
    local full, rest = math.floor(n / 64), n % 64
    return full .. (full == 1 and ' stack' or ' stacks') .. (rest > 0 and ' + ' .. rest or '')
end

-- ---------- recipes ----------

-- Two names for the same thing, such as "hoppers" and "Hopper?"
local function plain(name)
    name = name:lower():gsub('%?+$', '')
    return SHORT[name] or name
end
local function single(name)
    if name:match('bricks?$') or name:match('ss$') then return name end   -- Nether Brick and Nether Bricks are different
    name = name:gsub('([cs]h)es$', '%1'):gsub('xes$', 'x'):gsub('s$', '')
    return SHORT[name] or name
end
local function same(a, b)
    a, b = plain(a), plain(b)
    return a == b or single(a) == single(b)
end

-- Made by the screenshot reader from your own copy of the game. Without it, there are just no drop-downs
function loadRecipes()
    recipes = {}
    local reader = SKIN:GetVariable('Reader', ''):gsub('[\\/]+$', '')
    local f = reader ~= '' and io.open(reader .. '\\data\\recipes.txt', 'r')
    if not f then return end
    for line in f:lines() do
        local name, makes, used, how = line:match('^([^\t]+)\t(%d+)\t([^\t]+)\t?(.*)$')
        if name then
            local list = {}
            for n, thing in used:gmatch('(%d+) ([^|]+)') do list[#list + 1] = { n = tonumber(n), name = thing } end
            recipes[name:lower()] = { makes = tonumber(makes), used = list, smelt = how:match('smelt') ~= nil }
        end
    end
    f:close()
end

local function recipeFor(name)
    name = plain(name)
    return recipes[name] or recipes[single(name)]
end

-- Adds the ingredients for this many of something, and their ingredients if those are open too
local function addParts(recipe, count, key, depth)
    local times = math.ceil(count / recipe.makes)
    for _, part in ipairs(recipe.used) do
        local id, deeper = key .. '>' .. part.name:lower(), recipeFor(part.name)
        if deeper and deeper.smelt then deeper = nil end    -- leaves more room for names like Iron Ingot
        if key:find(part.name:lower() .. '>', 1, true) then deeper = nil end    -- never go round in circles
        lines[#lines + 1] = { kind = 'part', tall = 1, name = part.name, n = part.n * times, key = id, depth = depth,
            recipe = deeper, smelt = recipe.smelt }
        if deeper and opened[id] then addParts(deeper, part.n * times, id, depth + 1) end
    end
end

-- ---------- lines ----------

local function heightOf(from)
    local sum = 0
    for i = from or 1, #lines do sum = sum + lines[i].tall end
    return sum
end

-- Letter widths in the Blocky List font, for working out where a long name should split
local THIN = { [' '] = 6, t = 6, ['!'] = 3, ["'"] = 3, [','] = 3, ['.'] = 3, [':'] = 3, i = 3, ['('] = 4.5, [')'] = 4.5, l = 4.5,
    ['/'] = 7.5, f = 7.5, j = 7.5, k = 7.5 }
local function wide(text)
    local sum = 0
    for c in text:lower():gmatch('.') do sum = sum + (THIN[c] or 9) end
    return sum
end

-- Splits a name that's too long over two or three lines. Anything that still doesn't fit ends in dots
local split
function split(text, room, left)
    if wide(text) <= room then return text, 1 end
    local first
    for at in text:gmatch('() ') do
        if wide(text:sub(1, at - 1)) <= room then first = at end
    end
    if not first then return text, 1 end
    local rest, rows = text:sub(first + 1), 1
    if (left or 3) > 2 then rest, rows = split(rest, room, 2) end
    return text:sub(1, first - 1) .. '#CRLF#' .. rest, rows + 1
end

-- Works out what a line says, where it goes and how tall it is
local function measure(line)
    local text = ''
    line.x, line.w = 25, 121
    if line.kind == 'item' then text = line.it.name
    elseif line.kind == 'part' then
        line.x = 6 + line.depth * 6
        line.w = (line.recipe and 131 or 146) - line.x
        text = line.n .. ' ' .. line.name
    elseif line.kind == 'choice' then
        line.x, line.w, text = 10, 136, CHOICES[line.i][1]
    else
        text = os.time() < sureUntil and sureRow == line.i and 'delete?' or nameOf(line.n)
    end
    line.text, line.rows = split(text, line.w - 3)
    line.tall = line.rows + (line.kind == 'item' and 1 or 0)
end

-- Works out every line there is, then which ones fit
local function layout()
    lines = {}
    if offer then
        for i = 1, #CHOICES do lines[i] = { kind = 'choice', tall = 1, i = i } end
    elseif menu then
        for i, n in ipairs(farms()) do lines[i] = { kind = 'farm', tall = 1, i = i, n = n } end
    elseif not collapsed then
        for i, it in ipairs(items) do
            local key, recipe = it.name:lower(), recipeFor(it.name)
            lines[#lines + 1] = { kind = 'item', tall = 2, i = i, it = it, key = key, recipe = recipe }
            if recipe and opened[key] then
                addParts(recipe, it.got < it.need and it.need - it.got or it.need, key, 1)
            end
        end
    end
    for _, line in ipairs(lines) do measure(line) end
    total = heightOf()
    local room = offer and math.max(size, #CHOICES) or size
    view = math.min(total, room)
    last = 1                                  -- the furthest you can scroll
    while last < #lines and heightOf(last) > room do last = last + 1 end
    top = math.max(1, math.min(top, last))
    shown = {}
    local used = 0
    for i = top, #lines do
        if #shown >= ROWS or used >= room then break end
        if used + lines[i].tall > room then       -- only room for its name, or the start of it
            lines[i].tall, lines[i].cut = room - used, true
            lines[i].full = lines[i].rows + (lines[i].kind == 'item' and 1 or 0)
            lines[i].rows = math.min(lines[i].rows, lines[i].tall)
        end
        lines[i].y = ROWS_Y + used * UNIT
        shown[#shown + 1] = lines[i]
        used = used + lines[i].tall
    end
end

function Wheel(direction)    -- up is 1, down is -1
    if last <= 1 or mode or sizing then return end
    top = math.max(1, math.min(last, top - direction))
    render()
end

-- Over the numbers, the wheel counts. Anywhere else it scrolls, unless everything already fits
function Roll(row, direction, onCount)
    if last > 1 and not onCount then return Wheel(direction) end
    Count(row, direction)
end

function Expand(row)
    local line = shown[row]
    if not line or not line.recipe or mode then return end
    opened[line.key] = not opened[line.key] or nil
    render()
end

-- ---------- dragging the bottom edge ----------

-- Rainmeter can't follow the mouse, so while dragging, invisible strips cover the list and say which one it's over
function StartSize()
    if mode or collapsed or menu or offer then return end
    sizing = true
    render()
end

function Size(n)
    if not sizing then return end
    n = math.max(2, math.min(SIZES, n))
    if n == size then return end
    size = n
    render()
end

function EndSize()
    if not sizing then return end
    sizing = false
    if last > 1 then                         -- settle on the nearest whole item
        local used, best = 0, size
        for i = top, #lines do
            used = used + (lines[i].cut and lines[i].full or lines[i].tall)
            if used >= 2 and used <= SIZES and (i == top or math.abs(used - size) < math.abs(best - size)) then best = used end
            if used > size then break end
        end
        size = best
    end
    savePlace()
    render()
end

-- ---------- text box ----------

-- "Stay topmost" (2) would push the panel over its own text box, so use plain
-- topmost (1) while typing.
local function raise(level) SKIN:Bang('!ZPos', level) end

function Open(what, row)
    local x, y, w = 8, 5, 136
    if what == 'item' then
        if #items >= MAX_ITEMS or menu or offer then return end
        top = #lines + 1     -- scroll to the end, where it will go
        layout()
        y = ROWS_Y + view * UNIT
    elseif what == 'count' then
        if not shown[row] or shown[row].kind ~= 'item' then return end
        x, y, w = 24, shown[row].y + shown[row].rows * TEXT_H - 2, 120
    end
    if menu or offer or sizing then return end
    mode, modeItem, sureUntil = what, row and shown[row].it, 0
    render()
    for k, v in pairs({ X = x, Y = y, W = w }) do SKIN:Bang('!SetOption', 'MeasureInput', k, tostring(v)) end
    raise('1')
    SKIN:Bang('!UpdateMeasure', 'MeasureInput')
    SKIN:Bang('!CommandMeasure', 'MeasureInput', 'ExecuteBatch 1')
end

function Dismiss()
    mode = nil
    raise('2')
    render()
end

function Submit()
    local text, was, it = clean(SKIN:GetVariable('Input')), mode, modeItem
    mode = nil
    if text ~= '' then
        if was == 'name' then
            title = text
            if #items == 0 then pending = 'item' end
        elseif was == 'item' then
            local name, need = parseItem(text)
            local found
            for _, it in ipairs(items) do
                if same(it.name, name) then found = it end
            end
            if found then
                found.need = math.min(9999, found.need + need)
            else
                items[#items + 1] = { name = name, got = 0, need = need }
            end
            top = 999
            pending = 'item'
        elseif was == 'count' and it then
            -- "32" sets the total, "+16" or "-16" changes it
            local sign, n, s = text:match('^([%+%-]?)%s*(%d+)([sS]?)$')
            if n then
                local v = amount(n, s)
                if sign == '+' then v = it.got + v elseif sign == '-' then v = it.got - v end
                it.got = math.max(0, math.min(9999, v))
            end
        end
    end
    if not pending then raise('2') end
    changed()
end

-- ---------- farms ----------

local function say(text)
    note, noteUntil = text, os.time() + 4
end

local function switch(n)
    farm, menu, sureUntil, undoUntil, snapshot, pending = n, false, 0, 0, nil, nil
    top, opened = 1, {}
    savePlace()
    load()
end

function Farms()             -- the arrow next to the name
    if offer or mode then return end
    if not exists(farm) then save() end
    menu, sureUntil, top = not menu, 0, 1
    render()
end

function Add()               -- "+ add item", or "+ new farm" while picking
    if not menu then return Open('item') end
    for n = 1, MAX_FARMS do
        if not exists(n) then
            switch(n)
            changed()
            pending = 'name'
            return
        end
    end
end

local function removeFarm(row)
    local n = farms()[row]
    if not n then return end
    if os.time() >= sureUntil or sureRow ~= row then
        sureUntil, sureRow = os.time() + 4, row
        return render()
    end
    os.remove(pathOf(n))
    sureUntil = 0
    if n == farm then
        switch(farms()[1] or 1)
        menu = #farms() > 0
    end
    render()
end

-- ---------- reading a screenshot ----------

-- Runs the classifier on whatever picture or text was last copied. It writes scan.txt, which Update() waits for
function Scan()
    if waiting or offer or mode then return end
    local reader = SKIN:GetVariable('Reader'):gsub('[\\/]+$', '')
    local python = reader .. '\\.venv\\Scripts\\pythonw.exe'
    local f = io.open(python, 'rb')
    if not f then
        say('no reader')
        return render()
    end
    f:close()
    os.remove(folder .. 'scan.txt')
    waiting, scanFarm, menu, noteUntil = os.time(), farm, false, 0
    SKIN:Bang('["' .. python .. '" "' .. reader .. '\\read_clipboard.py" "--skin" "' .. folder:gsub('[\\/]+$', '') .. '"]')
    render()
end

local function replace(list)
    if #items > 0 then remember() end
    items, offer, top, opened = list, nil, 1, {}
    if #list > MAX_ITEMS then
        while #items > MAX_ITEMS do table.remove(items) end
        say('kept ' .. MAX_ITEMS)
    end
    changed()
    if title == '' then pending = 'name' end
end

local function find(name)
    for _, it in ipairs(items) do
        if plain(it.name) == plain(name) then return it end
    end
    for _, it in ipairs(items) do
        if same(it.name, name) then return it end
    end
end

local function choose(i)
    local list = offer
    offer, top = nil, 1
    if i == 4 then return replace(list) end
    if i == 5 then return render() end
    remember()
    local matched, left = 0, 0
    if i == 3 then
        for _, new in ipairs(list) do
            local it = find(new.name)
            if it then
                it.need = math.min(9999, it.need + new.need)
            elseif #items < MAX_ITEMS then
                items[#items + 1] = new
            else
                left = left + 1
            end
        end
        say(left > 0 and left .. " didn't fit" or 'added ' .. #list)
    else
        local seen = {}      -- two scanned kinds can match one item, so add them up
        for _, new in ipairs(list) do
            local it = find(new.name)
            if it then seen[it] = (seen[it] or 0) + new.need end
        end
        for it, n in pairs(seen) do
            it.got, it.before = math.min(9999, (i == 2 and it.got or 0) + n), nil
            matched = matched + 1
        end
        say(matched > 0 and matched .. ' updated' or 'no matches')
        if matched == 0 then snapshot, undoUntil = nil, 0 end
    end
    changed()
end

function Scanned()
    if not waiting then return end
    waiting = nil
    local list, f = {}, io.open(folder .. 'scan.txt', 'r')
    local result = f and f:read('*l') or 'no answer'
    if f then
        for line in f:lines() do
            local need, name = line:match('^(%d+)\t(.+)$')
            if need then list[#list + 1] = { name = clean(name), got = 0, need = math.min(9999, tonumber(need)) } end
        end
        f:close()
        os.remove(folder .. 'scan.txt')
    end
    if farm ~= scanFarm then switch(scanFarm) end
    menu, collapsed, top = false, false, 1
    loadRecipes()
    if result ~= 'ok' or #list == 0 then
        say(result ~= 'ok' and result or 'no items')
    elseif #items == 0 then
        return replace(list)
    else
        offer = list         -- there's already a list here, so ask first
    end
    render()
end

-- ---------- mouse ----------

function Tick(row)
    local line = shown[row]
    if not line or mode or sizing then return end
    if line.kind == 'choice' then return choose(line.i) end
    if line.kind == 'farm' then
        switch(line.n)
        return render()
    end
    if line.kind == 'part' then return Expand(row) end
    local it = line.it
    if it.got >= it.need then
        it.got = it.before or 0          -- back to the count it had before it was ticked
        it.before = nil
    else
        it.before, it.got = it.got, it.need
    end
    changed()
end

function Count(row, direction)
    local line = shown[row]
    if not line or line.kind ~= 'item' or mode or sizing then return end
    local it = line.it
    local step = it.need <= 32 and 1 or it.need <= 128 and 4 or 16
    if direction > 0 then
        it.got = math.max(it.got, math.min(it.need, it.got + step))
    else
        it.got = math.max(0, it.got - step)
    end
    changed()
end

function Remove(row)
    local line = shown[row]
    if not line or mode or sizing then return end
    if line.kind == 'farm' then return removeFarm(line.i) end
    if line.kind ~= 'item' then return end
    remember()
    table.remove(items, line.i)
    changed()
end

function Collapse()
    if offer then return end
    top = 1
    if menu then
        menu = false
        return render()
    end
    collapsed = not collapsed
    changed()
end

function Left()      -- bottom left: undo, while it's offered
    if menu or offer then return end
    if not snapshot or os.time() >= undoUntil then return end
    title, items, snapshot, undoUntil, pending = snapshot.title, snapshot.items, nil, 0, nil
    changed()
end

function Reset()     -- bottom right
    if menu or offer or waiting then return end
    if #items > 0 and os.time() >= sureUntil then
        sureUntil = os.time() + 4
        render()
        return
    end
    if #items > 0 then remember() end
    title, items, sureUntil, collapsed, top, opened = '', {}, 0, false, 1, {}
    changed()
    pending = 'name'
end

-- ---------- drawing ----------

local function set(meter, option, value) SKIN:Bang('!SetOption', meter, option, tostring(value)) end
local function show(meter, on) SKIN:Bang(on and '!ShowMeter' or '!HideMeter', meter) end

local function drawLine(i, line, green, amber, red)
    local white, dim = '255,255,255,225', '255,255,255,130'
    local colour, tip, box, count = white, '', nil, nil
    local y, off = line.y, -2
    if line.kind == 'item' then
        local it = line.it
        local complete, left = it.got >= it.need, math.max(0, it.need - it.got)
        box = complete
        colour = complete and '255,255,255,90' or white
        count = { it.got .. '/' .. it.need, complete and green .. ',130' or it.got > 0 and amber .. ',255' or dim }
        tip = it.name .. '#CRLF#Need ' .. stacks(it.need) .. (left > 0 and ', ' .. stacks(left) .. ' to go' or ', all done')
        off = line.rows * TEXT_H - 1
    elseif line.kind == 'part' then
        colour = line.depth == 1 and amber .. ',225' or dim
        tip = stacks(line.n) .. ' ' .. line.name .. (line.smelt and '#CRLF#Smelt it in a furnace' or '')
    elseif line.kind == 'choice' then
        tip = CHOICES[line.i][2]
        colour = line.i == #CHOICES and dim or white
    else
        local deleting = os.time() < sureUntil and sureRow == line.i
        colour = deleting and red .. ',255' or line.n == farm and green .. ',255' or white
        tip, box = 'Click to show this farm, right-click twice to delete it', line.n == farm
    end
    set('Row' .. i, 'Y', y - 2)
    set('Row' .. i, 'H', line.tall * UNIT - 1)
    set('Row' .. i, 'ToolTipText', tip)
    set('Name' .. i, 'X', line.x)
    set('Name' .. i, 'W', line.w)
    set('Name' .. i, 'H', line.rows * TEXT_H + 1)
    set('Name' .. i, 'Y', y)
    set('Name' .. i, 'Text', line.text)
    set('Name' .. i, 'FontColor', colour)
    if box ~= nil then
        set('Box' .. i, 'Y', y)
        set('Box' .. i, 'Shape2', 'Rectangle 3,3,6,6 | StrokeWidth 0 | Fill Color ' .. green .. (box and ',255' or ',0'))
    end
    local more = line.recipe ~= nil and not line.cut
    if line.cut then count = nil end
    if count then
        set('Count' .. i, 'Y', y + line.rows * TEXT_H + 1)
        set('Count' .. i, 'Text', count[1])
        set('Count' .. i, 'FontColor', count[2])
    end
    if more then
        set('More' .. i, 'Y', y + off)
        set('More' .. i, 'Text', opened[line.key] and '-' or '+')
        set('More' .. i, 'ToolTipText', opened[line.key] and 'Hide what it is made from' or "Show what it's made from")
    end
    show('Row' .. i, true)
    show('Name' .. i, true)
    show('Box' .. i, box ~= nil)
    show('Count' .. i, count ~= nil)
    show('More' .. i, more)
end

function render()
    local green, amber, red = SKIN:GetVariable('Green'), SKIN:GetVariable('Amber'), SKIN:GetVariable('Red')
    local now, done, gotSum, needSum = os.time(), 0, 0, 0
    layout()
    for _, it in ipairs(items) do
        if it.got >= it.need then done = done + 1 end
        gotSum, needSum = gotSum + math.min(it.got, it.need), needSum + it.need
    end
    for i = 1, ROWS do
        if shown[i] then
            drawLine(i, shown[i], green, amber, red)
        elseif i <= (drawn or ROWS) then     -- hidden ones sit at the top, so they don't make the window taller
            for _, meter in ipairs({ 'Row', 'Box', 'Name', 'Count', 'More' }) do
                set(meter .. i, 'Y', 0)
                show(meter .. i, false)
            end
        end
    end
    drawn = #shown

    local allDone = #items > 0 and done == #items
    set('MeterTitle', 'Text', title ~= '' and title or 'new list')
    set('MeterTitle', 'FontColor', allDone and amber or green)
    local long = #title > 8      -- smaller writing, so longer names fit
    set('MeterTitle', 'FontSize', long and 9 or 12)
    set('MeterTitle', 'AntiAlias', long and 1 or 0)
    set('MeterTitle', 'Y', long and 8 or 6)
    set('MeterFold', 'Text', collapsed and '+' or '-')
    set('MeterBar', 'W', needSum > 0 and math.floor(132 * gotSum / needSum + 0.5) or 0)

    -- Scroll bar
    local scrolls, high = last > 1, view * UNIT - 4
    if scrolls then
        local length = math.max(12, math.floor(high * view / total + 0.5))
        set('MeterScroll', 'H', length)
        set('MeterScroll', 'Y', ROWS_Y + math.floor((high - length) * (top - 1) / (last - 1) + 0.5))
    else
        set('MeterScroll', 'Y', 0)
    end
    show('MeterScroll', scrolls)

    -- Footer
    local folded = collapsed and not menu and not offer
    local addY = ROWS_Y + view * UNIT
    local add = #items >= MAX_ITEMS and 'list is full' or '+ add item'
    if menu then add = #lines >= MAX_FARMS and '8 farms max' or '+ new farm' end
    set('MeterAdd', 'Y', (folded or offer) and 0 or addY)
    set('MeterAdd', 'Text', add)
    show('MeterAdd', not folded and not offer)
    local scan = SKIN:GetVariable('Reader', '') ~= '' and not folded and not menu and not offer and not mode
    set('MeterScan', 'Y', scan and addY or 0)
    show('MeterScan', scan)
    show('MeterFarms', not offer and not mode)

    local footY = (folded or offer) and addY or addY + 21
    if folded then footY = ROWS_Y end
    local undo = snapshot ~= nil and now < undoUntil
    local hints = { name = 'farm name?', item = 'eg. hopper 4', count = 'how many?' }
    local noting = now < noteUntil
    local left = mode and hints[mode] or offer and 'found ' .. #offer or waiting and 'reading...' or menu and 'pick a farm' or noting and note
        or undo and 'undo' or allDone and 'all done!' or done .. '/' .. #items
    set('MeterLeft', 'Y', footY)
    set('MeterLeft', 'Text', left)
    set('MeterLeft', 'FontColor', (offer or mode or undo or noting or waiting) and amber or allDone and green or '255,255,255,130')
    set('MeterReset', 'Y', footY)
    set('MeterReset', 'Text', now < sureUntil and 'sure?' or 'reset')
    set('MeterReset', 'FontColor', now < sureUntil and red or '255,255,255,225')
    show('MeterReset', not offer and not mode and not menu and not waiting and not noting)

    -- The edge you drag, and the strips it uses while you do
    local edge = not folded and not menu and not offer and not mode and total > 2
    set('MeterEdge', 'Y', edge and footY + 16 or 0)
    show('MeterEdge', edge)
    local strips = sizing and math.max(2, math.min(SIZES, total)) or 0
    for n = 2, SIZES do
        if n <= strips or n <= (stripped or SIZES) then
            -- Each is centred on where the bottom edge is at that size. The first and last reach further
            local from, to = ROWS_Y + n * UNIT + 33, ROWS_Y + n * UNIT + 33 + UNIT
            if n == 2 then from = 0 end
            if n == strips then to = to + 40 end
            set('Size' .. n, 'Y', n <= strips and from or 0)
            set('Size' .. n, 'H', n <= strips and to - from or 1)
            show('Size' .. n, n <= strips)
        end
    end
    stripped = strips

    SKIN:Bang('!SetVariable', 'PanelH', tostring(footY + (edge and 25 or 20)))
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    local now = os.time()
    -- Redraw once when "sure?" or "undo" runs out
    if sureUntil > 0 and now >= sureUntil then sureUntil, dirty = 0, true end
    if noteUntil > 0 and now >= noteUntil then noteUntil, dirty = 0, true end
    if waiting then
        local f = io.open(folder .. 'scan.txt', 'r')
        if f then
            f:close()
            Scanned()
        end
    end
    if waiting and now - waiting > 45 then
        waiting, dirty = nil, true
        say('no answer')
    end
    if undoUntil > 0 and now >= undoUntil then undoUntil, snapshot, dirty = 0, nil, true end
    if dirty then
        dirty = false
        render()
    end
    if pending and not mode then
        local what = pending
        pending = nil
        Open(what)
    end
    return #items
end
