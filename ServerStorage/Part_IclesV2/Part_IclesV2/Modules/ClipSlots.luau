--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ClipSlots  -  the Clipboard's and Shifter's rows for an item's numbered parts, by place: a
    Blender state (Beam, TrailEmitter; GraphBlender Configurations in Time order) or a decal layer
    (a mesh part-icle's Decals and Textures in its RenderTemplate, in the Decals list's order).
    "Blender.3.Color" is the third state's Color. Copy reads the first selected item that has the
    place; Paste and Shift write every selected item that has it. A Copy stays until the next Copy
    (ClipShiftFix).
      KINDS; key(kind, index, field) -> "Blender.3.Color"; parse(key) -> kind, index, field def
      typesOf(key), fields(kind, index, shifting), shown(kind, slot, field), count(kind, itemsOf)
      slotsOf(kind, item) / statesOf(item): places in order, the one order the Blender box, the
        Decals list and Utility.renumberBlenderStates share; renumberStates(item) names them 1..N
      read(item, key) -> found, value (nil: unset), a graph's Bezier handles
      session() -> :write(item, key, value, handles), :shift(item, key, fn), :finish()
      readStates(item) / writeStates(item, states): the All States row
      ensureGroups(groups, kind, count, shifting, propTypeMap): the rows a count needs
    A session finds each item's places once, so a Time written mid-paste moves nothing. Times wait
    for finish(), judged against the Times the item has once all are written. Writes run inside the
    caller's undo step: replaced states are taken out (Parent = nil), never destroyed.
]]

local ClipSlots = {}

-- Two states closer in Time than this blend ambiguously; the Blender box refuses such a
-- Time too.
local TIME_EPSILON = 0.001

-- shift: the Shifter lists the field; clamp: what a shifted value is kept within; from:
-- the first place that has the field (a state's Transition is the blend into it); types:
-- the types that have it, when not every type of the kind; required: never written unset;
-- effective: the default the panel shows for an unset graph, copied as a value.
ClipSlots.KINDS = {
    Blender = {
        types = { "Beam", "TrailEmitter" },
        category = "Blender",
        title = "State %d",
        fields = {
            { key = "Time", label = "Time", value = "number", shift = true, clamp = "unit", required = true },
            { key = "Transparency", label = "Transparency", value = "NumberSequence", shift = true, clamp = "unit" },
            { key = "Color", label = "Color", value = "ColorSequence" },
            {
                key = "Width",
                label = "Width",
                value = "NumberSequence",
                shift = true,
                clamp = "nonNeg",
                types = { "TrailEmitter" }
            },
            {
                key = "Transition",
                label = "Transition",
                value = "NumberSequence",
                shift = true,
                clamp = "unit",
                from = 2
            }
        }
    },
    Decal = {
        types = { "Part" },
        category = "Decals",
        title = "Layer %d",
        fields = {
            {
                key = "LayerTransparency",
                label = "Transparency",
                value = "NumberSequence",
                shift = true,
                clamp = "unit",
                effective = 0
            },
            { key = "LayerColor", label = "Color", value = "ColorSequence", effective = "Color3" },
            {
                key = "LayerBrightness",
                label = "Brightness",
                value = "NumberSequence",
                shift = true,
                clamp = "nonNeg",
                effective = 1
            },
            { key = "LayerFlipbook", label = "Flipbook", value = "string", flipbook = true },
            { key = "LayerFlipbookMode", label = "Mode", value = "string" },
            {
                key = "LayerFlipbookFramerate",
                label = "Framerate",
                value = "NumberRange",
                shift = true,
                clamp = "nonNeg"
            },
            { key = "LayerFlipbookStartRandom", label = "Start Random", value = "boolean" },
            { key = "LayerFlipbookReverse", label = "Reverse", value = "boolean" }
        }
    }
}

local fieldsByKey = {}
for kindName, kind in pairs(ClipSlots.KINDS) do
    fieldsByKey[kindName] = {}
    for _, field in ipairs(kind.fields) do
        fieldsByKey[kindName][field.key] = field
    end
end

function ClipSlots.key(kindName, index, fieldKey)
    return kindName .. "." .. index .. "." .. fieldKey
end

function ClipSlots.parse(key)
    if type(key) ~= "string" then
        return nil
    end
    local kindName, index, fieldKey = string.match(key, "^(%a+)%.(%d+)%.(%w+)$")
    local field = kindName and fieldsByKey[kindName] and fieldsByKey[kindName][fieldKey]
    if not field then
        return nil
    end
    index = tonumber(index)
    if field.from and index < field.from then
        return nil
    end
    return kindName, index, field
end

function ClipSlots.typesOf(key)
    local kindName, _, field = ClipSlots.parse(key)
    if not kindName then
        return {}
    end
    return field.types or ClipSlots.KINDS[kindName].types
end

function ClipSlots.fields(kindName, index, shifting)
    local list = {}
    for _, field in ipairs(ClipSlots.KINDS[kindName].fields) do
        if (not field.from or index >= field.from) and (not shifting or field.shift) then
            table.insert(list, field)
        end
    end
    return list
end

-- A state's Time, or its place from its name as the runtime reads one without (Graph).
local function timeOf(state)
    local time = state:GetAttribute("Time")
    if typeof(time) == "number" then
        return time
    end
    return (tonumber(string.match(state.Name, "%d+")) or 1) - 1
end

function ClipSlots.statesOf(item)
    local folder = item:FindFirstChild("GraphBlender")
    local list = {}
    if not folder then
        return list
    end
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("Configuration") then
            table.insert(list, child)
        end
    end
    table.sort(list, function(first, second)
        local firstTime, secondTime = timeOf(first), timeOf(second)
        if firstTime ~= secondTime then
            return firstTime < secondTime
        end
        return (tonumber(first.Name) or 0) < (tonumber(second.Name) or 0)
    end)
    return list
end

local function layersOf(item)
    local list = {}
    local template = item:FindFirstChild("RenderTemplate")
    if not template then
        return list
    end
    for _, child in ipairs(template:GetChildren()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            table.insert(list, child)
        end
    end
    return list
end

function ClipSlots.slotsOf(kindName, item)
    if kindName == "Blender" then
        return ClipSlots.statesOf(item)
    end
    return layersOf(item)
end

-- Through temporary names, so no two siblings share one on the way.
function ClipSlots.renumberStates(item)
    local states = ClipSlots.statesOf(item)
    for index, state in ipairs(states) do
        state.Name = "_pi_renum_" .. index
    end
    for index, state in ipairs(states) do
        state.Name = tostring(index)
    end
end

function ClipSlots.count(kindName, itemsOf)
    local most = 0
    local byType = {}
    for _, typeName in ipairs(ClipSlots.KINDS[kindName].types) do
        local mostOfType = 0
        for _, item in ipairs(itemsOf(typeName) or {}) do
            mostOfType = math.max(mostOfType, #ClipSlots.slotsOf(kindName, item))
        end
        byType[typeName] = mostOfType
        most = math.max(most, mostOfType)
    end
    return most, byType
end

local function valueOf(slot, field)
    local value = slot:GetAttribute(field.key)
    if field.effective == nil or typeof(value) == field.value then
        return value
    end
    if field.effective == "Color3" then
        return ColorSequence.new(slot.Color3)
    end
    return NumberSequence.new(field.effective)
end

function ClipSlots.shown(kindName, slot, fieldKey)
    return valueOf(slot, fieldsByKey[kindName][fieldKey])
end

function ClipSlots.read(item, key)
    local kindName, index, field = ClipSlots.parse(key)
    if not kindName then
        return false, nil
    end
    local slot = ClipSlots.slotsOf(kindName, item)[index]
    if not slot then
        return false, nil
    end
    local value = valueOf(slot, field)
    local handles = nil
    if typeof(value) == "NumberSequence" then
        handles = slot:GetAttribute(field.key .. "_BezierHandles")
    end
    return true, value, handles
end

-- A Time's clash with another state is judged in finish(), against every write of the
-- session.
local function accepts(item, field, value)
    if value == nil then
        return not field.required and field.effective == nil
    end
    if typeof(value) ~= field.value then
        return false
    end
    if field.flipbook and value ~= "None" then
        local folder = item:FindFirstChild("MeshFlipbooks")
        local flipbook = folder and folder:FindFirstChild(value)
        return flipbook ~= nil and flipbook:IsA("Folder")
    end
    return true
end

local Session = {}
Session.__index = Session

function ClipSlots.session()
    -- times[item][state]: a Time to write in finish().
    return setmetatable({ places = {}, times = {} }, Session)
end

function Session:_slots(kindName, item)
    local byItem = self.places[kindName]
    if not byItem then
        byItem = {}
        self.places[kindName] = byItem
    end
    local slots = byItem[item]
    if not slots then
        slots = ClipSlots.slotsOf(kindName, item)
        byItem[item] = slots
    end
    return slots
end

function Session:_put(item, slot, field, value)
    if not accepts(item, field, value) then
        return false
    end
    if field.key == "Time" then
        local times = self.times[item]
        if not times then
            times = {}
            self.times[item] = times
        end
        times[slot] = math.clamp(value, 0, 1)
        return true
    end
    slot:SetAttribute(field.key, value)
    return true
end

-- A graph goes with its copied handles; nil clears the place's old ones.
function Session:write(item, key, value, handles)
    local kindName, index, field = ClipSlots.parse(key)
    if not kindName then
        return false
    end
    local slots = self:_slots(kindName, item)
    local slot = slots[index]
    if not slot then
        return false
    end
    local written = self:_put(item, slot, field, value)
    if written and typeof(value) == "NumberSequence" then
        slot:SetAttribute(field.key .. "_BezierHandles", handles)
    end
    return written
end

-- shiftValue(value, clamp) -> the shifted value, or nil for a value the Shifter does not
-- move.
function Session:shift(item, key, shiftValue)
    local kindName, index, field = ClipSlots.parse(key)
    if not kindName or not field.shift then
        return false
    end
    local slots = self:_slots(kindName, item)
    local slot = slots[index]
    if not slot then
        return false
    end
    local value = valueOf(slot, field)
    if value == nil then
        return false
    end
    local shifted = shiftValue(value, field.clamp)
    if shifted == nil then
        return false
    end
    return self:_put(item, slot, field, shifted)
end

-- Whether `time` for `state` sits on another state's in `final` (state -> the Time it
-- will have).
local function clashes(states, final, state, time)
    for _, other in ipairs(states) do
        if other ~= state and math.abs(final[other] - time) < TIME_EPSILON then
            return true
        end
    end
    return false
end

-- Writes the held Times: each is judged against the Times the item has once every other
-- held one is written; one refused keeps its own, and the rest are judged again against
-- that.
function Session:finish()
    for item, times in pairs(self.times) do
        local states = ClipSlots.statesOf(item)
        local final = {}
        for _, state in ipairs(states) do
            final[state] = times[state] or timeOf(state)
        end
        local refused = {}
        local changed = true
        while changed do
            changed = false
            for state, time in pairs(times) do
                if not refused[state] and clashes(states, final, state, time) then
                    refused[state] = true
                    final[state] = timeOf(state)
                    changed = true
                end
            end
        end
        local wrote = false
        for state, time in pairs(times) do
            if not refused[state] then
                state:SetAttribute("Time", time)
                -- A Time set by hand: Add State seeds from the neighbours instead of
                -- spacing them evenly.
                state:SetAttribute("_AutoTime", nil)
                wrote = true
            end
        end
        if wrote then
            ClipSlots.renumberStates(item)
        end
    end
    self.times = {}
end

-- Every state of the item, each as all its attributes, in Time order; nil without states.
function ClipSlots.readStates(item)
    local states = {}
    for _, state in ipairs(ClipSlots.statesOf(item)) do
        table.insert(states, state:GetAttributes())
    end
    if #states == 0 then
        return nil
    end
    return states
end

-- Gives the item `states` (readStates' shape) in place of its own, which are taken out,
-- not destroyed, so the caller's undo step gives them back.
function ClipSlots.writeStates(item, states)
    if not states or #states == 0 then
        return false
    end
    local folder = item:FindFirstChild("GraphBlender")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "GraphBlender"
        folder.Parent = item
    end
    for _, state in ipairs(ClipSlots.statesOf(item)) do
        state.Parent = nil
    end
    for index, attributes in ipairs(states) do
        local state = Instance.new("Configuration")
        state.Name = tostring(index)
        for name, value in pairs(attributes) do
            state:SetAttribute(name, value)
        end
        state.Parent = folder
    end
    return true
end

-- A place's group is added the first time a selection has that many places and kept
-- after, so a row's tick outlives a smaller selection. Each row's key goes into
-- propTypeMap with its types.
local built = setmetatable({}, { __mode = "k" })

function ClipSlots.ensureGroups(groups, kindName, count, shifting, propTypeMap)
    local kind = ClipSlots.KINDS[kindName]
    local addGroup = groups and groups[kind.category]
    if not addGroup then
        return
    end
    local made = built[addGroup]
    if not made then
        made = {}
        built[addGroup] = made
    end
    for index = 1, count do
        if made[index] then
            continue
        end
        local rows = {}
        for _, field in ipairs(ClipSlots.fields(kindName, index, shifting)) do
            local key = ClipSlots.key(kindName, index, field.key)
            table.insert(rows, { key = key, label = field.label })
            propTypeMap[key] = field.types or kind.types
        end
        if #rows > 0 then
            local title = string.format(kind.title, index)
            -- SearchText: the list's search finds a place's rows by its group's and
            -- category's names too.
            addGroup(title, 100 + index, rows, {
                SlotKind = kindName,
                SlotIndex = index,
                SearchText = title .. " " .. kind.category
            })
        end
        made[index] = true
    end
end

return ClipSlots
