--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Utility: stateless helpers to parse, read, write and show property values, shared by the
    Connectors, Populate and PropertyInputs.
]]

local ClipSlots = require(script.Parent.Modules.ClipSlots)

local Utility = {}

-- Numbers parsed from CSV text, padded to `count` with the last value ("5" -> {5, 5}), or
-- nil when nothing parses or when `count` tokens were typed and some do not ("66, 66ab").
function Utility.parseCSV(text, count)
    local expected = count or 1
    local tokens = 0
    local values = {}
    for v in text:gmatch("[^,]+") do
        tokens = tokens + 1
        local n = tonumber(v:match("^%s*(.+)%s*$"))
        if n then
            table.insert(values, n)
        end
    end
    if #values == 0 then
        return nil
    end
    if tokens >= expected and #values < expected then
        return nil
    end
    while #values < expected do
        table.insert(values, values[#values] or 0)
    end
    return values
end

-- A brief red flash on a TextBox for invalid input (Connectors re-exports it).
function Utility.flashInvalid(input)
    if not input then
        return
    end
    local orig = input.TextColor3
    input.TextColor3 = Color3.fromRGB(255, 80, 80)
    task.delay(0.35, function()
        if input and input.Parent then
            input.TextColor3 = orig
        end
    end)
end

-- Right of the primary panel, or left where the right would leave the screen. Every
-- Inventory detail module uses it.
function Utility.positionPanelBeside(primary, detail, gap)
    if not primary or not detail then
        return
    end
    -- Details docked inside their panel (the Inventory outside Classic) stay put.
    if detail:IsDescendantOf(primary) then
        return
    end
    gap = gap or 4
    local sg = primary:FindFirstAncestorOfClass("ScreenGui")
    local scale = 1
    if sg then
        local us = sg:FindFirstChildOfClass("UIScale")
        if us then
            scale = us.Scale
        end
    end
    local invPos = primary.AbsolutePosition / scale
    local invSize = primary.AbsoluteSize / scale
    local detW = detail.AbsoluteSize.X / scale
    local cam = workspace.CurrentCamera
    local screenW = (cam and cam.ViewportSize.X / scale) or 1920
    local rightX = invPos.X + invSize.X + gap
    if rightX + detW <= screenW then
        detail.Position = UDim2.new(0, rightX, 0, invPos.Y)
    else
        detail.Position = UDim2.new(0, invPos.X - detW - gap, 0, invPos.Y)
    end
end

-- In a pcall: UserInputService is not ready in every phase of a plugin's start.
local UserInputService = game:GetService("UserInputService")
function Utility.isShiftHeld()
    local ok, down = pcall(function()
        return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    end)
    return ok and down
end

-- min and max in order; nil on a failed parse, so cInput flashes and restores.
function Utility.safeRange(text)
    local v = Utility.parseCSV(text, 2)
    if not v then
        return nil
    end
    return NumberRange.new(math.min(v[1], v[2]), math.max(v[1], v[2]))
end

-- The Even cycle rows show while any selected item has an axis Even on.
function Utility.applyCycleVisibility(typeRef, items, readProp)
    local hp, hr = false, false
    for _, it in ipairs(items) do
        if readProp(it, "PosXEven") or readProp(it, "PosYEven") or readProp(it, "PosZEven") then
            hp = true
        end
        if readProp(it, "RotXEven") or readProp(it, "RotYEven") or readProp(it, "RotZEven") then
            hr = true
        end
    end
    if typeRef.PositionEvenCycle and typeRef.PositionEvenCycle.row then
        typeRef.PositionEvenCycle.row.Visible = hp
    end
    if typeRef.RotationEvenCycle and typeRef.RotationEvenCycle.row then
        typeRef.RotationEvenCycle.row.Visible = hr
    end
end

function Utility.readProp(TypeRegistry, item, propName)
    return TypeRegistry.read(item, propName)
end

function Utility.writeProp(TypeRegistry, item, propName, value)
    TypeRegistry.write(item, propName, value)
end

-- A native ParticleEmitter's properties are on the instance itself.
function Utility.getPEGraph(pe, propName)
    local ok, v = pcall(function()
        return pe[propName]
    end)
    return ok and v or nil
end

function Utility.setPEGraph(pe, propName, value)
    pcall(function()
        pe[propName] = value
    end)
end

-- Toggle state lives in attributes; Widgets.makeToggle repaints on every change.
function Utility.setToggleState(toggle, state)
    if not toggle then
        return
    end
    toggle:SetAttribute("_toggleMixed", nil)
    toggle:SetAttribute("IsOn", state)
end

function Utility.getInstancePath(inst)
    if not inst then
        return "none"
    end
    local parts = {}
    local cur = inst
    while cur and cur ~= game do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    return table.concat(parts, ".")
end

-- -> value, isVariable. NumberRange == compares references, so its Min and Max are
-- compared; the other value types compare by content.
function Utility.getCommonFromItems(items, getter)
    if #items == 0 then
        return nil, false
    end
    local first = getter(items[1])
    local firstType = typeof(first)
    if firstType == "NumberRange" then
        local fmin, fmax = first.Min, first.Max
        for i = 2, #items do
            local v = getter(items[i])
            if typeof(v) ~= "NumberRange" or v.Min ~= fmin or v.Max ~= fmax then
                return nil, true
            end
        end
    else
        for i = 2, #items do
            if getter(items[i]) ~= first then
                return nil, true
            end
        end
    end
    return first, false
end

function Utility.setInputValue(ref, value, variable)
    if not ref or not ref.input then
        return
    end
    if variable then
        ref.input.Text = "~"
    elseif value == nil then
        ref.input.Text = "-"
    elseif type(value) == "number" then
        ref.input.Text = string.format("%.4g", value)
    else
        ref.input.Text = tostring(value)
    end
end

function Utility.setInputRange(ref, value, variable)
    if not ref or not ref.input then
        return
    end
    if variable then
        ref.input.Text = "~"
    elseif value and typeof(value) == "NumberRange" then
        if value.Min == value.Max then
            ref.input.Text = string.format("%.4g", value.Min)
        else
            ref.input.Text = string.format("%.4g, %.4g", value.Min, value.Max)
        end
    else
        ref.input.Text = "-"
    end
end

function Utility.setInputVec(ref, value, variable, count)
    if not ref or not ref.input then
        return
    end
    if variable then
        ref.input.Text = "~"
    elseif value and count == 2 then
        ref.input.Text = string.format("%.4g, %.4g", value.X, value.Y)
    elseif value and count == 3 then
        ref.input.Text = string.format("%.4g, %.4g, %.4g", value.X, value.Y, value.Z)
    else
        ref.input.Text = "-"
    end
end

-- The selection disagrees: the toggle shows neither on nor off.
function Utility.setToggleMixed(toggle)
    if not toggle then
        return
    end
    toggle:SetAttribute("IsOn", false)
    toggle:SetAttribute("_toggleMixed", true)
end

-- One value, no envelope, at every keypoint.
function Utility.isNSFlat(seq)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return false
    end
    local kps = seq.Keypoints
    local v = kps[1].Value
    for _, kp in ipairs(kps) do
        if math.abs(kp.Value - v) > 0.0001 or kp.Envelope > 0.001 then
            return false
        end
    end
    return true
end

function Utility.isCSFlat(cs)
    if not cs or typeof(cs) ~= "ColorSequence" then
        return false
    end
    local kps = cs.Keypoints
    local c = kps[1].Value
    for _, kp in ipairs(kps) do
        if
            math.abs(kp.Value.R - c.R) > 0.002
            or math.abs(kp.Value.G - c.G) > 0.002
            or math.abs(kp.Value.B - c.B) > 0.002
        then
            return false
        end
    end
    return true
end

-- "R, G, B" in 0 to 255.
function Utility.color3ToRGB(c)
    return string.format(
        "%d, %d, %d",
        math.floor(c.R * 255 + 0.5),
        math.floor(c.G * 255 + 0.5),
        math.floor(c.B * 255 + 0.5)
    )
end

function Utility.parseRGB(txt)
    local parts = {}
    for num in txt:gmatch("[%d%.]+") do
        table.insert(parts, tonumber(num))
    end
    if #parts < 3 then
        return nil
    end
    return Color3.fromRGB(math.clamp(parts[1], 0, 255), math.clamp(parts[2], 0, 255), math.clamp(parts[3], 0, 255))
end

-- The same value and envelope at every keypoint.
function Utility.isNSRange(seq)
    if not seq or typeof(seq) ~= "NumberSequence" then
        return false
    end
    local kps = seq.Keypoints
    local v, e = kps[1].Value, kps[1].Envelope
    if e < 0.001 then
        return false
    end
    for _, kp in ipairs(kps) do
        if math.abs(kp.Value - v) > 0.0001 or math.abs(kp.Envelope - e) > 0.0001 then
            return false
        end
    end
    return true
end

function Utility.populateGraphInput(ref, seq)
    if not ref or not ref.input then
        return
    end
    if seq and typeof(seq) == "NumberSequence" then
        if Utility.isNSFlat(seq) then
            ref.input.Text = string.format("%.4g", seq.Keypoints[1].Value)
        elseif Utility.isNSRange(seq) then
            local v, e = seq.Keypoints[1].Value, seq.Keypoints[1].Envelope
            ref.input.Text = string.format("%.4g, %.4g", v - e, v + e)
        else
            ref.input.Text = "<NumberSequence>"
        end
    else
        ref.input.Text = "0"
    end
end

function Utility.populateColorInput(ref, cs)
    if not ref or not ref.input then
        return
    end
    if cs and typeof(cs) == "ColorSequence" then
        local firstColor = cs.Keypoints[1].Value
        if ref.swatch then
            local grad = ref.swatch:FindFirstChildOfClass("UIGradient")
            if Utility.isCSFlat(cs) then
                ref.swatch.BackgroundColor3 = firstColor
                if grad then
                    grad:Destroy()
                end
            else
                ref.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                if not grad then
                    grad = Instance.new("UIGradient")
                    grad.Parent = ref.swatch
                end
                grad.Color = cs
            end
        end
        if Utility.isCSFlat(cs) then
            ref.input.Text = Utility.color3ToRGB(firstColor)
        else
            ref.input.Text = "<ColorSequence>"
        end
    else
        if ref.swatch then
            ref.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            local grad = ref.swatch:FindFirstChildOfClass("UIGradient")
            if grad then
                grad:Destroy()
            end
        end
        ref.input.Text = "255, 255, 255"
    end
end

-- GraphBlender

-- Renames an item's state Configurations "1".."N" in the order the Blender box and the
-- Clipboard list them (ClipSlots: by Time, a state without one by its name, as the
-- runtime reads it). Called after a state is added or deleted.
function Utility.renumberBlenderStates(item)
    ClipSlots.renumberStates(item)
end

-- True when two module trees hold the same scripts with the same sources (root names
-- ignored).
local function sameModuleTree(a, b)
    if a.ClassName ~= b.ClassName then
        return false
    end
    if a:IsA("LuaSourceContainer") and a.Source ~= b.Source then
        return false
    end
    local aChildren = a:GetChildren()
    local bChildren = b:GetChildren()
    if #aChildren ~= #bChildren then
        return false
    end
    local byName = {}
    for _, child in ipairs(bChildren) do
        byName[child.Name] = child
    end
    for _, child in ipairs(aChildren) do
        local other = byName[child.Name]
        if not other or not sameModuleTree(child, other) then
            return false
        end
    end
    return true
end

-- A fresh copy of `source` (Modules/Part) named Part_Icles under `root`, replacing the
-- one there; with `always` false a root without a copy is left alone. An identical copy
-- is kept: adding ~100 scripts makes Studio analyse them all, a multi-second freeze.
-- Writes the open place.
function Utility.replaceRuntimeModule(source, root, always)
    local existing = root:FindFirstChild("Part_Icles")
    if not existing and not always then
        return
    end
    if existing and sameModuleTree(existing, source) then
        return
    end
    if existing then
        pcall(existing.Destroy, existing)
    end
    local fresh = source:Clone()
    fresh.Name = "Part_Icles"
    fresh.Parent = root
end

return Utility
