-- Farm shopping lists. Each farm's list is saved next to this file after every change:
-- list.txt is the first farm, then list2.txt, list3.txt and so on.

local MAX_ROWS = 20          -- must match the number of Row meters in FarmList.ini
local MAX_FARMS = 8
local ROWS_Y, ROW_H, FARM_H = 36, 38, 21

function Initialize()
    folder = SKIN:GetVariable('CURRENTPATH')
    farm = 1                 -- which farm is showing
    menu = false             -- is the farm picker open?
    waiting = nil            -- when the upload button was pressed, while the screenshot is being read
    offer = nil              -- a list read from a screenshot, waiting for a yes or no
    note, noteUntil = '', 0  -- a short message at the bottom left
    title, items, collapsed = '', {}, false
    mode = nil               -- what the text box is asking for: 'name', 'item' or 'count'
    pending = nil            -- open the text box again on the next update
    sureUntil, undoUntil, snapshot = 0, 0, nil
    local f = io.open(folder .. 'farm.txt', 'r')
    if f then farm = tonumber(f:read('*l')) or 1 f:close() end
    if not exists(farm) then farm = farms()[1] or 1 end
    load()
    dirty = true
    SKIN:Bang('!ZPos', '2')
end

-- ---------- saving ----------

function pathOf(n) return folder .. 'list' .. (n == 1 and '' or n) .. '.txt' end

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
        if item and #items < MAX_ROWS then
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

-- ---------- text box ----------

-- "Stay topmost" (2) would push the panel over its own text box, so use plain
-- topmost (1) while typing.
local function raise(level) SKIN:Bang('!ZPos', level) end

function Open(what, row)
    local x, y, w = 8, 5, 136
    if what == 'item' then
        if #items >= MAX_ROWS then return end
        y = ROWS_Y + #items * ROW_H
    elseif what == 'count' then
        if not items[row] then return end
        x, y, w = 24, ROWS_Y + (row - 1) * ROW_H + 16, 120
    end
    if menu or offer then return end
    mode, modeRow, sureUntil = what, row, 0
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
    local text, was, row = clean(SKIN:GetVariable('Input')), mode, modeRow
    mode = nil
    if text ~= '' then
        if was == 'name' then
            title = text
            if #items == 0 then pending = 'item' end
        elseif was == 'item' then
            local name, need = parseItem(text)
            local found
            for _, it in ipairs(items) do
                if it.name:lower() == name:lower() then found = it end
            end
            if found then
                found.need = math.min(9999, found.need + need)
            else
                items[#items + 1] = { name = name, got = 0, need = need }
            end
            pending = 'item'
        elseif was == 'count' and items[row] then
            -- "32" sets the total, "+16" or "-16" changes it
            local sign, n, s = text:match('^([%+%-]?)%s*(%d+)([sS]?)$')
            if n then
                local it, v = items[row], amount(n, s)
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
    note, noteUntil = text, os.time() + 6
end

local function switch(n)
    farm, menu, sureUntil, undoUntil, snapshot, pending = n, false, 0, 0, nil, nil
    local f = io.open(folder .. 'farm.txt', 'w')
    if f then f:write(n, '\n') f:close() end
    load()
end

function Farms()             -- the arrow next to the name
    if offer or mode then return end
    if not exists(farm) then save() end
    menu, sureUntil = not menu, 0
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

-- Runs the classifier on whatever picture was last copied. It writes scan.txt, which Update() waits for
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
    items, offer = list, nil
    if #list > MAX_ROWS then
        while #items > MAX_ROWS do table.remove(items) end
        say('kept ' .. MAX_ROWS)
    end
    changed()
    if title == '' then pending = 'name' end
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
    menu, collapsed = false, false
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
    if offer then return end
    if menu then
        local n = farms()[row]
        if n then switch(n) render() end
        return
    end
    local it = items[row]
    if not it then return end
    if it.got >= it.need then
        it.got = it.before or 0          -- back to the count it had before it was ticked
        it.before = nil
    else
        it.before, it.got = it.got, it.need
    end
    changed()
end

function Count(row, direction)
    if menu or offer then return end
    local it = items[row]
    if not it then return end
    local step = it.need <= 32 and 1 or it.need <= 128 and 4 or 16
    if direction > 0 then
        it.got = math.max(it.got, math.min(it.need, it.got + step))
    else
        it.got = math.max(0, it.got - step)
    end
    changed()
end

function Remove(row)
    if offer then return end
    if menu then return removeFarm(row) end
    if not items[row] then return end
    remember()
    table.remove(items, row)
    changed()
end

function Collapse()
    if offer then return end
    if menu then
        menu = false
        return render()
    end
    collapsed = not collapsed
    changed()
end

function Left()      -- bottom left: undo, while it's offered, or "no"
    if offer then
        offer = nil
        return render()
    end
    if menu then return end
    if not snapshot or os.time() >= undoUntil then return end
    title, items, snapshot, undoUntil, pending = snapshot.title, snapshot.items, nil, 0, nil
    changed()
end

function Reset()     -- bottom right: reset, or "yes"
    if offer then return replace(offer) end
    if menu or waiting then return end
    if #items > 0 and os.time() >= sureUntil then
        sureUntil = os.time() + 4
        render()
        return
    end
    if #items > 0 then remember() end
    title, items, sureUntil, collapsed = '', {}, 0, false
    changed()
    pending = 'name'
end

-- ---------- drawing ----------

local function set(meter, option, value) SKIN:Bang('!SetOption', meter, option, tostring(value)) end
local function show(meter, on) SKIN:Bang(on and '!ShowMeter' or '!HideMeter', meter) end

function render()
    local green, amber, red = SKIN:GetVariable('Green'), SKIN:GetVariable('Amber'), SKIN:GetVariable('Red')
    local now, done, gotSum, needSum = os.time(), 0, 0, 0
    local list = menu and farms() or {}

    for i = 1, MAX_ROWS do
        local it = items[i]
        local visible = it ~= nil and not collapsed
        local y = visible and ROWS_Y + (i - 1) * ROW_H or 0
        if it then
            local complete = it.got >= it.need
            if complete then done = done + 1 end
            gotSum, needSum = gotSum + math.min(it.got, it.need), needSum + it.need
            if visible then
                set('Name' .. i, 'Text', it.name)
                set('Name' .. i, 'FontColor', complete and '255,255,255,90' or '255,255,255,225')
                set('Count' .. i, 'Text', it.got .. '/' .. it.need)
                set('Count' .. i, 'FontColor', complete and green .. ',130' or it.got > 0 and amber .. ',255' or '255,255,255,130')
                set('Box' .. i, 'Shape2', 'Rectangle 3,3,6,6 | StrokeWidth 0 | Fill Color ' .. green .. (complete and ',255' or ',0'))
                local left = math.max(0, it.need - it.got)
                set('Row' .. i, 'ToolTipText', it.name .. '#CRLF#Need ' .. stacks(it.need) .. (left > 0 and ', ' .. stacks(left) .. ' to go' or ', all done'))
            end
        end
        if menu then                 -- the rows show farms instead of items
            visible = list[i] ~= nil
            y = visible and ROWS_Y + (i - 1) * FARM_H or 0
            if visible then
                local deleting = now < sureUntil and sureRow == i
                set('Name' .. i, 'Text', deleting and 'delete?' or nameOf(list[i]))
                set('Name' .. i, 'FontColor', deleting and red .. ',255' or list[i] == farm and green .. ',255' or '255,255,255,225')
                set('Box' .. i, 'Shape2', 'Rectangle 3,3,6,6 | StrokeWidth 0 | Fill Color ' .. green .. (list[i] == farm and ',255' or ',0'))
                set('Row' .. i, 'ToolTipText', 'Click to show this farm, right-click twice to delete it')
            end
        end
        set('Row' .. i, 'H', menu and FARM_H - 1 or ROW_H - 1)
        for meter, offset in pairs({ Row = -2, Box = 1, Name = 0, Count = 17 }) do
            set(meter .. i, 'Y', math.max(0, y + offset))
            show(meter .. i, visible and not (menu and meter == 'Count'))
        end
    end

    local allDone = #items > 0 and done == #items
    set('MeterTitle', 'Text', title ~= '' and title or 'new list')
    set('MeterTitle', 'FontColor', allDone and amber or green)
    set('MeterFold', 'Text', collapsed and '+' or '-')
    set('MeterBar', 'W', needSum > 0 and math.floor(132 * gotSum / needSum + 0.5) or 0)

    -- Footer
    local folded = collapsed and not menu and not offer
    local addY = ROWS_Y + (menu and #list * FARM_H or folded and 0 or #items * ROW_H)
    local full = #items >= MAX_ROWS
    local add = full and 'list is full' or '+ add item'
    if menu then add = #list >= MAX_FARMS and '8 farms max' or '+ new farm' end
    if offer then add = 'replace?' end
    set('MeterAdd', 'Y', folded and 0 or addY)
    set('MeterAdd', 'Text', add)
    set('MeterAdd', 'FontColor', offer and amber or '255,255,255,225')
    show('MeterAdd', not folded)
    set('MeterScan', 'Y', folded and 0 or addY)
    show('MeterScan', SKIN:GetVariable('Reader', '') ~= '' and not folded and not menu and not offer and not mode)
    show('MeterFarms', not offer and not mode)

    local footY = folded and ROWS_Y or addY + 21
    local undo = snapshot ~= nil and now < undoUntil
    local hints = { name = 'farm name?', item = 'eg. hopper 4', count = 'how many?' }
    local noting = now < noteUntil
    local left = mode and hints[mode] or offer and 'no' or waiting and 'reading...' or menu and 'pick a farm' or noting and note
        or undo and 'undo' or allDone and 'all done!' or done .. '/' .. #items
    set('MeterLeft', 'Y', footY)
    set('MeterLeft', 'Text', left)
    set('MeterLeft', 'FontColor', offer and '255,255,255,225' or (mode or undo or noting or waiting) and amber or allDone and green or '255,255,255,130')
    set('MeterReset', 'Y', footY)
    set('MeterReset', 'Text', offer and 'yes' or now < sureUntil and 'sure?' or 'reset')
    set('MeterReset', 'FontColor', offer and green or now < sureUntil and red or '255,255,255,225')
    show('MeterReset', not mode and not menu and not waiting and not noting)

    SKIN:Bang('!SetVariable', 'PanelH', tostring(footY + 20))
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
