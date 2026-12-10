--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsReactor: wires the Reactor section, and the same rows
-- (BuildPropertiesReactorRows) in the Meshes section's Reactor group, where a reacting
-- mesh keeps the Reactor's settings on its own config. (deps) from PropertyInputs/init.

local Widgets = require(script.Parent.Parent.Modules.UIBuilder.Widgets)
local ReactorPieces = require(script.Parent.Parent.Modules.Part.Reactor.Pieces)
local ReactorShards = require(script.Parent.Parent.Modules.Part.Reactor.Shards)
local ReactorSites = require(script.Parent.Parent.Modules.Part.Reactor.Sites)
local EventsConnectors = require(script.Parent.Parent.EventsConnectors)

-- TypeDataReactor.AFTER, BREAK and SHARD_PATTERNS, as the dropdowns list them.
local AFTER = { Stay = true, Fade = true, Return = true }
local BREAK = { None = true, Blocks = true, Shards = true }
local SHARD_PATTERNS = { Even = true, ["Around hit"] = true, Cracks = true }
-- TypeDataReactor.PARTICLE_PATTERNS: an emitted copy is never cracked ground.
local PARTICLE_PATTERNS = { Even = true, ["Around hit"] = true }
local SCATTER_TURN = { Upright = true, ["Any way"] = true }
local SCATTER_SHAPES = { Box = true, Circle = true, ["Region shape"] = true }
-- How long a Scatter button shows what it did, in seconds.
local RESULT_SECONDS = 1.6

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange
    local Connections = deps.Connections
    local Scatter = deps.scatter

    -- Below zero is refused, and the row keeps what it showed.
    local function parseSeconds(text)
        local seconds = tonumber(text)
        if not seconds or seconds < 0 then
            return nil
        end
        return seconds
    end
    -- A whole number of blocks or shards a part, from 2 to what one cut gives.
    local function parsePieces(text)
        local count = tonumber(text)
        if not count then
            return nil
        end
        return math.clamp(math.floor(count), 2, ReactorSites.MAX)
    end

    -- Written to what getItems() answered at the pick; afterSet(items, text) runs after.
    local function wireStringDropdown(ref, key, allowed, getItems, afterSet)
        if not ref or not ref.setOnChanged then
            return
        end
        ref.setOnChanged(function()
            local items = { table.unpack(getItems()) }
            task.defer(function()
                local text = ref.dropdown.Text
                if not allowed[text] then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Reactor " .. key)
                for _, item in ipairs(items) do
                    writeProp(item, key, text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Reactor " .. key)
                if afterSet then
                    afterSet(items, text)
                end
            end)
        end)
    end

    -- The engine cuts what draws its own shape (Reactor/Shards.cuttable): every part with
    -- Shards, and with Blocks every part that is not a plain box (a box is cut by
    -- arithmetic). Says so when some parts will not be cut. partsOf(item) is the parts a
    -- Break of that item would cut. Only the engine knows a mesh that is not a closed
    -- solid (Shards.judge, up to half a second for a new one): the note waits for the
    -- last answer.
    local function noteUncut(items, text, partsOf)
        if text ~= "Shards" and text ~= "Blocks" then
            return
        end
        local parts = {}
        for _, item in ipairs(items) do
            for _, part in ipairs(partsOf(item)) do
                table.insert(parts, part)
            end
        end
        local waiting = #parts
        local function answered()
            waiting -= 1
            if waiting > 0 then
                return
            end
            local uncut, refused = 0, 0
            for _, part in ipairs(parts) do
                local byArithmetic = text == "Blocks" and ReactorPieces.isPlainBlock(part)
                if not byArithmetic and not ReactorShards.cuttable(part) then
                    uncut += 1
                    if ReactorShards.refused(part) then
                        refused += 1
                    end
                end
            end
            if uncut == 0 then
                return
            end
            local why = "a Part with a mesh in it, a truss"
            if refused == uncut then
                why = "a mesh must be a closed solid"
            elseif refused > 0 then
                why = "open mesh, Part with a mesh, truss"
            end
            Widgets.showToast(
                string.format("%s: %d of %d parts cannot be cut and will move whole (%s).", text, uncut, #parts, why),
                "warn",
                6
            )
        end
        for _, part in ipairs(parts) do
            ReactorShards.judge(part, answered)
        end
    end

    -- The rows a Reactor and a reacting mesh both have, on `refs`, written through
    -- `writer` (a Connectors writer name) to what getItems() answers. patterns: that
    -- section's Pattern choices.
    local function wireShared(refs, writer, getItems, patterns, partsOf)
        for _, key in ipairs({ "Hold", "HoldSpread", "MaxPieces", "AfterDelay", "AfterTime" }) do
            C.cInput(refs, key, tonumber, writer)
        end
        C.cInput(refs, "MaxAirTime", parseSeconds, writer)
        for _, key in ipairs({ "Gravity", "Bounciness", "Friction", "TumbleSpeed" }) do
            C.cInput(refs, key, safeRange, writer)
        end
        -- Free text; a Force with an empty Group reaches the item whatever this says.
        C.cInput(refs, "Group", function(text)
            return text
        end, writer)
        wireStringDropdown(refs.After, "After", AFTER, getItems)
        wireStringDropdown(refs.Break, "Break", BREAK, getItems, function(items, text)
            noteUncut(items, text, partsOf)
        end)
        wireStringDropdown(refs.ShardPattern, "ShardPattern", patterns, getItems)
        C.cInput(refs, "Pieces", parsePieces, writer)
    end

    -- The Meshes section's Reactor group: the switch, whose rows show while it is on, and
    -- the shared rows. A Break cuts the emitted copy, whose shape is the
    -- RenderTemplate's.
    local P = UI.Part
    if P and P.Reacts then
        C.cToggleGroup(P, "Reacts", "Part", "React to Forces")
        wireShared(
            P,
            "Part",
            function()
                return ctx.selectedParts
            end,
            PARTICLE_PATTERNS,
            function(item)
                local template = item:FindFirstChild("RenderTemplate")
                if template and template:IsA("BasePart") then
                    return ReactorPieces.parts(template)
                end
                return {}
            end
        )
    end

    local RC = UI.Reactor
    if not RC then
        return
    end
    local function selectedReactors()
        return ctx.selectedReactors
    end

    wireShared(RC, "RC", selectedReactors, SHARD_PATTERNS, ReactorPieces.parts)
    -- The Advanced group's Hit Filter opens the Events section's panel.
    EventsConnectors.wireHitFilter(ctx, "RC_HitFilterPick", RC.HitFilter, selectedReactors)
    for _, key in ipairs({ "ScatterSpacing", "ScatterSeed" }) do
        C.cInput(RC, key, tonumber, "RC")
    end
    -- A whole number of pieces, held to what one Fill places.
    C.cInput(RC, "ScatterCount", function(text)
        local count = tonumber(text)
        if not count then
            return nil
        end
        return math.clamp(math.floor(count), 0, Scatter.MAX_COUNT)
    end, "RC")
    C.cInput(RC, "ScatterSize", safeRange, "RC")
    C.cToggle(RC, "Collapse", "RC")
    wireStringDropdown(RC.ScatterTurn, "ScatterTurn", SCATTER_TURN, selectedReactors)
    wireStringDropdown(RC.ScatterShape, "ScatterShape", SCATTER_SHAPES, selectedReactors)
    -- The share of a Circle's radius left empty: below 1, or nothing is left to fill.
    C.cInput(RC, "ScatterHollow", function(text)
        local share = tonumber(text)
        if not share then
            return nil
        end
        return math.clamp(share, 0, 0.95)
    end, "RC")

    -- Connectors.cConfigButton only sets an ObjectValue that exists, so it is made at the
    -- press, before the picker opens.
    local pickers =
        { { key = Scatter.SOURCE, title = "Scatter Pieces" }, { key = Scatter.REGION, title = "Scatter Region" } }
    for _, picker in ipairs(pickers) do
        local ref = RC[picker.key]
        if ref and ref.configBtn then
            Connections["RC_Ensure_" .. picker.key] = ref.configBtn.Activated:Connect(function()
                for _, item in ipairs(ctx.selectedReactors) do
                    Scatter.ensureValue(item, picker.key)
                end
            end)
            C.cConfigButton(ref, function()
                return ctx.selectedReactors
            end, picker.title)
        end
    end

    -- Fill and Clear write LIVE user content (parts under the Reactor), one undo step
    -- each; the Reactor is put back first, so no play points at parts that are gone.
    local actions = RC.ScatterActions and RC.ScatterActions.buttons
    -- A button shows what its press did for a moment, then its name. The name is read
    -- once, here: a second press can come while the first one's answer shows.
    local names = {}
    for key, button in pairs(actions or {}) do
        names[key] = button.Text
    end
    local function showResult(key, text)
        local button = actions[key]
        button.Text = text
        task.delay(RESULT_SECONDS, function()
            if button.Parent and button.Text == text then
                button.Text = names[key]
            end
        end)
    end
    local function scatterSettings(item)
        local size = readProp(item, "ScatterSize")
        local smallest, largest = 1, 1
        if typeof(size) == "NumberRange" then
            smallest, largest = size.Min, size.Max
        end
        return {
            Count = readProp(item, "ScatterCount") or 40,
            Spacing = readProp(item, "ScatterSpacing") or 1,
            Turn = readProp(item, "ScatterTurn") or "Upright",
            SizeMin = smallest,
            SizeMax = largest,
            Seed = readProp(item, "ScatterSeed") or 1,
            Shape = readProp(item, "ScatterShape") or "Box",
            Hollow = readProp(item, "ScatterHollow") or 0
        }
    end
    if actions and actions.Fill then
        Connections["RC_ScatterFill"] = actions.Fill.Activated:Connect(function()
            local items = { table.unpack(ctx.selectedReactors) }
            if #items == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Scatter Fill")
            local total, asked, problem = 0, 0, nil
            for _, item in ipairs(items) do
                if ctx.Part then
                    ctx.Part:RestoreReactor(item)
                end
                local placed, itemProblem, wanted = Scatter.fill(item, scatterSettings(item))
                total += placed
                asked += wanted
                problem = problem or itemProblem
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Scatter Fill")
            -- Fewer than asked: the Region has no room for more at this Spacing. A button
            -- holds about a dozen characters at text size 16 (Shannon), so four-digit
            -- counts drop the word.
            local result = total .. " placed"
            if problem then
                result = problem
            elseif total < asked then
                result = total .. "/" .. asked .. (if asked < 1000 then " fit" else "")
            end
            showResult("Fill", result)
        end)
    end
    if actions and actions.Clear then
        Connections["RC_ScatterClear"] = actions.Clear.Activated:Connect(function()
            local items = { table.unpack(ctx.selectedReactors) }
            if #items == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Scatter Clear")
            local total = 0
            for _, item in ipairs(items) do
                if ctx.Part then
                    ctx.Part:RestoreReactor(item)
                end
                total += Scatter.clear(item)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Scatter Clear")
            showResult("Clear", total .. (if total < 1000 then " removed" else " gone"))
        end)
    end
end
