-- Farm shopping list. The list is saved to list.txt next to this file after every change.

local MAX_ROWS = 20          -- must match the number of Row meters in FarmList.ini
local ROWS_Y, ROW_H = 36, 38

function Initialize()
    path = SKIN:MakePathAbsolute('list.txt')
    title, items, collapsed = '', {}, false
    mode = nil               -- what the text box is asking for: 'name', 'item' or 'count'
    pending = nil            -- open the text box again on the next update
    sureUntil, undoUntil, snapshot = 0, 0, nil
    load()
    dirty = true
    SKIN:Bang('!ZPos', '2')
end

-- ---------- saving ----------

function load()
    local f = io.open(path, 'r')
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

local function save()
    local f = io.open(path, 'w')
    if not f then return end
    f:write(collapsed and '1' or '0', '\t', title, '\n')
    for _, it in ipairs(items) do f:write(it.got, '\t', it.need, '\t', it.name, '\n') end
    f:close()
end

local function changed()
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

-- ---------- mouse ----------

function Tick(row)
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
    if not items[row] then return end
    remember()
    table.remove(items, row)
    changed()
end

function Collapse()
    collapsed = not collapsed
    changed()
end

function Left()      -- bottom left: undo, while it's offered
    if not snapshot or os.time() >= undoUntil then return end
    title, items, snapshot, undoUntil, pending = snapshot.title, snapshot.items, nil, 0, nil
    changed()
end

function Reset()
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
        for meter, offset in pairs({ Row = -2, Box = 1, Name = 0, Count = 17 }) do
            set(meter .. i, 'Y', math.max(0, y + offset))
            show(meter .. i, visible)
        end
    end

    local allDone = #items > 0 and done == #items
    set('MeterTitle', 'Text', title ~= '' and title or 'new list')
    set('MeterTitle', 'FontColor', allDone and amber or green)
    set('MeterFold', 'Text', collapsed and '+' or '-')
    set('MeterBar', 'W', needSum > 0 and math.floor(132 * gotSum / needSum + 0.5) or 0)

    -- Footer
    local addY = ROWS_Y + (collapsed and 0 or #items * ROW_H)
    local full = #items >= MAX_ROWS
    set('MeterAdd', 'Y', collapsed and 0 or addY)
    set('MeterAdd', 'Text', full and 'list is full' or '+ add item')
    show('MeterAdd', not collapsed)

    local footY = collapsed and ROWS_Y or addY + 21
    local undo = snapshot ~= nil and now < undoUntil
    local hints = { name = 'farm name?', item = 'eg. hopper 4', count = 'how many?' }
    local left = mode and hints[mode] or undo and 'undo' or allDone and 'all done!' or done .. '/' .. #items
    set('MeterLeft', 'Y', footY)
    set('MeterLeft', 'Text', left)
    set('MeterLeft', 'FontColor', (mode or undo) and amber or allDone and green or '255,255,255,130')
    set('MeterReset', 'Y', footY)
    set('MeterReset', 'Text', now < sureUntil and 'sure?' or 'reset')
    set('MeterReset', 'FontColor', now < sureUntil and red or '255,255,255,225')
    show('MeterReset', not mode)

    SKIN:Bang('!SetVariable', 'PanelH', tostring(footY + 20))
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Update()
    local now = os.time()
    -- Redraw once when "sure?" or "undo" runs out
    if sureUntil > 0 and now >= sureUntil then sureUntil, dirty = 0, true end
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
