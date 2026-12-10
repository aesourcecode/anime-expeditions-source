--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PopulateMeshFrames: the Mesh Frames section, the four playback rows, the frame count and the
    Set from selection / Clear buttons (runtime: Part/MeshFrames; frames are MeshParts named 1..N
    in a MeshFrames Folder under the item).
    (ctx, Populate, C) -> wraps Populate.populateParts and sets Populate.populateMeshFrames(items).
    Child changes fire no fill, so the buttons fill the section after they write. Textures reach the
    frames through the Inventory (InventoryWiring/MeshFrameTargets).
]]

local Widgets = require(script.Parent.Modules.UIBuilder.Widgets)
local LocalMeshFrames = require(script.Parent.Modules.LocalMeshFrames)
local MeshFramesMod = require(script.Parent.Modules.Part.MeshFrames)

return function(ctx, Populate, C)
    local UI = ctx.UI
    local Theme = ctx.UIBuilder.Theme
    local ChangeHistoryService = ctx.ChangeHistoryService
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util
    local getCommonFromItems = util.getCommonFromItems
    local setInputRange = util.setInputRange
    local function readProp(item, propName)
        return util.readProp(TypeRegistry, item, propName)
    end
    local function setToggleState(toggle, state)
        util.setToggleState(toggle, state, Theme)
    end
    local function setToggleMixed(toggle)
        util.setToggleMixed(toggle, Theme)
    end

    local function framesFolder(item)
        return item:FindFirstChild("MeshFrames")
    end

    local function frameCount(item)
        local folder = framesFolder(item)
        if not folder then
            return 0
        end
        local count = 0
        for _, child in ipairs(folder:GetChildren()) do
            if MeshFramesMod.isFrame(child) then
                count += 1
            end
        end
        return count
    end

    local function insideTransformed(inst)
        local ancestor = inst.Parent
        while ancestor do
            if ancestor:GetAttribute("Transformed") then
                return true
            end
            ancestor = ancestor.Parent
        end
        return false
    end

    -- Frames from the selection (MeshParts, Models, Folders of either; ordered by the
    -- number in the name), skipping the emitters and anything inside a transformed item.
    local function selectedFrameSources(emitters)
        local isEmitter = {}
        for _, item in ipairs(emitters) do
            isEmitter[item] = true
        end
        local function accept(part)
            if part:GetAttribute("Transformed") or isEmitter[part] then
                return false
            end
            return not insideTransformed(part)
        end
        local sources, _, _, unnumbered = LocalMeshFrames.collectFrames(ctx.Selection:Get(), accept)
        if #sources > 0 and unnumbered then
            Widgets.showToast("No frame numbers in the names; frames were kept in Explorer order.", "warn", 5)
        end
        return sources
    end

    -- A hidden, inert copy of a frame under `folder`, named by index and parked at the
    -- emitter. Only the MeshPart is copied, never the Model the Importer wrapped it in.
    local function placeFrame(source, index, item, folder)
        local frame = source:Clone()
        frame.Name = tostring(index)
        frame.Anchored = true
        frame.CanCollide = false
        frame.CanQuery = false
        frame.CanTouch = false
        frame.CastShadow = false
        frame.Transparency = 1
        frame.CFrame = item.CFrame
        frame.Parent = folder
    end

    local function clearFrames(item)
        local folder = framesFolder(item)
        if not folder then
            return
        end
        for _, child in ipairs(folder:GetChildren()) do
            -- Taken out, not destroyed: Studio's undo gives back only what was not
            -- destroyed.
            if MeshFramesMod.isFrame(child) then
                child.Parent = nil
            end
        end
    end

    local function setFrames(items, sources)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Mesh Frames")
        for _, item in ipairs(items) do
            local folder = framesFolder(item)
            if not folder then
                folder = Instance.new("Folder")
                folder.Name = "MeshFrames"
                folder.Parent = item
            end
            clearFrames(item)
            for index, source in ipairs(sources) do
                placeFrame(source, index, item, folder)
            end
        end
        ChangeHistoryService:SetWaypoint("Part-Icles: Set Mesh Frames")
    end

    function Populate.populateMeshFrames(items)
        local P = UI.Part
        if not P then
            return
        end
        if #items == 0 then
            if UI.MeshFramesCount then
                UI.MeshFramesCount.Text = "0"
            end
            return
        end
        -- The raw attribute tells "" (None, from the dropdown) apart from the enum
        -- default.
        local function readModeText(item)
            local config = TypeRegistry.getConfig(item)
            return config and config:GetAttribute("MeshFrameMode") or nil
        end
        local rawMode, rawModeVaries = getCommonFromItems(items, readModeText)
        local mode, modeVaries = getCommonFromItems(items, function(item)
            return readProp(item, "MeshFrameMode")
        end)
        if P.MeshFrameMode and P.MeshFrameMode.dropdown then
            P.MeshFrameMode.dropdown.Text = (modeVaries or rawModeVaries) and "~"
                or (rawMode == "" and "None")
                or (mode and mode.Name)
                or "OneShot"
        end
        -- OneShot spreads the frames over Lifetime, so the framerate row hides.
        local isOneShot = not modeVaries and mode == Enum.ParticleFlipbookMode.OneShot
        if P.MeshFrameFramerate and P.MeshFrameFramerate.input then
            P.MeshFrameFramerate.row.Visible = not isOneShot
            local framerate, framerateVaries = getCommonFromItems(items, function(item)
                return readProp(item, "MeshFrameFramerate")
            end)
            setInputRange(P.MeshFrameFramerate, framerate, framerateVaries)
        end
        for _, key in ipairs({ "MeshFrameStartRandom", "MeshFrameReverse" }) do
            local ref = P[key]
            if ref and ref.toggle then
                local value, varies = getCommonFromItems(items, function(item)
                    return readProp(item, key)
                end)
                if varies then
                    setToggleMixed(ref.toggle)
                else
                    setToggleState(ref.toggle, value == true)
                end
            end
        end
        if UI.MeshFramesCount then
            local count, countVaries = getCommonFromItems(items, frameCount)
            UI.MeshFramesCount.Text = countVaries and "~" or tostring(count or 0)
        end
    end

    if UI.MeshFramesSetBtn then
        UI.MeshFramesSetBtn.Activated:Connect(function()
            local items = ctx.selectedParts or {}
            if #items == 0 then
                return
            end
            local sources = selectedFrameSources(items)
            if #sources == 0 then
                Widgets.showToast(
                    "Select the frame MeshParts (or a Folder of them) together with the emitter, then press Set.",
                    "warn",
                    5
                )
                return
            end
            setFrames(items, sources)
            Populate.populateMeshFrames(items)
        end)
    end

    if UI.MeshFramesClearBtn then
        UI.MeshFramesClearBtn.Activated:Connect(function()
            local items = ctx.selectedParts or {}
            if #items == 0 then
                return
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Clear Mesh Frames")
            for _, item in ipairs(items) do
                clearFrames(item)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Clear Mesh Frames")
            Populate.populateMeshFrames(items)
        end)
    end

    local basePopulateParts = Populate.populateParts
    Populate.populateParts = function(items)
        basePopulateParts(items)
        Populate.populateMeshFrames(items)
    end
end
