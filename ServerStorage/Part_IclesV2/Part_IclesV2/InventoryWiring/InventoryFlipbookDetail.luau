--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The details panel and insert of a MeshFlipbook entry. Returns { showFlipbookDetail,
-- insertFlipbookEntry, closeDetail }.

local ContentProvider = game:GetService("ContentProvider")
local MeshFrameTargets = require(script.Parent.MeshFrameTargets)
local MatteTargets = require(script.Parent.MatteTargets)
local Widgets = require(script.Parent.Parent.Modules.UIBuilder.Widgets)
local TexturePin = require(script.Parent.Parent.Modules.Part.TexturePin)
local Preload = require(script.Parent.Parent.Modules.Part.Preload)

-- Preloads and pins the frames in the background, so the first swap to each never stalls.
local function preloadDecals(decals)
    if not decals or #decals == 0 then
        return
    end
    task.spawn(function()
        pcall(ContentProvider.PreloadAsync, ContentProvider, decals)
    end)
    TexturePin.pin(decals)
end

return function(ctx, refreshGrid, clearSelection)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UIBuilder = ctx.UIBuilder
    local LocalInventoryData = ctx.LocalInventoryData

    local _currentEntry = nil
    local _previewThread = nil

    local Utility = ctx.util
    local function positionDetailPanel()
        Utility.positionPanelBeside(UI.InventoryPanel, UI.InvDetail, 4)
    end

    local function stopPreview()
        if _previewThread then
            task.cancel(_previewThread)
            _previewThread = nil
        end
    end

    -- Small enough not to stall a frame, large enough to save round trips.
    local PRELOAD_BATCH = 6

    local function animatePreview(textures)
        stopPreview()
        if not textures or #textures < 2 then
            return
        end
        -- A copy: editing the flipbook during the preview must not shrink the list under
        -- the loop.
        local snapTextures = {}
        for i, t in ipairs(textures) do
            snapTextures[i] = t
        end
        local urls = {}
        for _, t in ipairs(snapTextures) do
            local id = tostring(t):match("%d+")
            if id then
                table.insert(urls, "rbxassetid://" .. id)
            end
        end
        if #urls > 0 then
            task.spawn(function()
                for i = 1, #urls, PRELOAD_BATCH do
                    local batch = {}
                    for j = i, math.min(i + PRELOAD_BATCH - 1, #urls) do
                        batch[#batch + 1] = urls[j]
                    end
                    Preload.wait(batch)
                end
            end)
        end
        _previewThread = task.spawn(function()
            local idx = 1
            while true do
                if not UI.InvDetail.Visible then
                    break
                end
                local texId = snapTextures[idx]
                local numId = tostring(texId):match("%d+")
                if numId then
                    UI.InvDetailPreview.Image = "rbxassetid://" .. numId
                end
                idx = idx % #snapTextures + 1
                task.wait(1 / 24)
            end
        end)
    end

    local function showFlipbookDetail(entry)
        stopPreview()
        _currentEntry = entry
        UI.InvDetailName.Text = entry.name or ""
        UI.InvDetailName.TextEditable = true
        if UI.InvDetailEditIcon then
            UI.InvDetailEditIcon.Visible = true
        end
        if UI.InvDetailIDLabel then
            UI.InvDetailIDLabel.Text = "Frames"
        end
        UI.InvDetailID.Text = tostring(#entry.textures)
        if UI.InvDetailKeywordsLabel then
            UI.InvDetailKeywordsLabel.Text = "Texture IDs"
        end
        -- Keywords: the first few texture ids.
        local preview = {}
        for i = 1, math.min(3, #entry.textures) do
            local numId = tostring(entry.textures[i]):match("%d+") or "?"
            table.insert(preview, numId)
        end
        if #entry.textures > 3 then
            table.insert(preview, "...")
        end
        UI.InvDetailKeywords.Text = table.concat(preview, ", ")
        UI.InvDetailInfo.Text = "MeshFlipbook, " .. #entry.textures .. " frames"
        if UI.InvDetailGrid then
            UI.InvDetailGrid.Visible = false
        end
        if UI.InvDetailGridLabel then
            UI.InvDetailGridLabel.Visible = false
        end
        local firstId = tostring(entry.textures[1]):match("%d+")
        if firstId then
            UI.InvDetailPreview.Image = "rbxassetid://" .. firstId
        end
        -- A flipbook's favourite is keyed by its name.
        local isFav = ctx.InventoryData.isFavourite(entry.name)
        UI.InvFavBtn.Text = isFav and "Favourited!" or "Favourite"
        UI.InvFavBtn.TextColor3 = isFav and ctx.UIBuilder.Theme.Gold or ctx.UIBuilder.Theme.MutedGold
        UI.InvFavBtn.Visible = true
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = true
        end
        -- Shown before the animation starts: its loop checks Visible.
        positionDetailPanel()
        UI.InvDetail.Visible = true
        animatePreview(entry.textures)
    end

    local function closeDetail()
        stopPreview()
        UI.InvDetail.Visible = false
        _currentEntry = nil
        if UI.InvFavBtn then
            UI.InvFavBtn.Visible = true
        end
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = false
        end
        if clearSelection then
            clearSelection()
        end
    end

    -- Decal-layer targets on a Part's RenderTemplate: every LayerActive decal, else a new
    -- layer named after the entry (a hidden Front decal shown through its own
    -- Transparency graph).
    local function isLayerInstance(inst)
        return inst:IsA("Decal") or inst:IsA("Texture")
    end
    local function uniqueLayerName(rt, base)
        local name, n = base, 1
        while rt:FindFirstChild(name) do
            n += 1
            name = base .. n
        end
        return name
    end
    local function layerTargets(rt, entryName)
        local targets = {}
        for _, child in ipairs(rt:GetChildren()) do
            if isLayerInstance(child) and child:GetAttribute("LayerActive") == true then
                table.insert(targets, child)
            end
        end
        if #targets == 0 and not rt:FindFirstChildWhichIsA("SurfaceAppearance") then
            local decal = Instance.new("Decal")
            decal.Name = uniqueLayerName(rt, entryName)
            decal.Face = Enum.NormalId.Front
            decal.Transparency = 1
            decal:SetAttribute("LayerTransparency", NumberSequence.new(0))
            decal.Parent = rt
            table.insert(targets, decal)
        end
        return targets
    end
    -- `owner`'s folder `folderName`, made when missing, set to the textures as Decals
    -- 1..n. Old frames are taken out, not destroyed: Studio's undo gives back only what
    -- was not destroyed.
    local function fillFlipbookFolder(owner, folderName, textures, allDecals)
        local folder = owner:FindFirstChild(folderName)
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = folderName
            folder.Parent = owner
        end
        for _, child in folder:GetChildren() do
            child.Parent = nil
        end
        for i, texId in ipairs(textures) do
            local d = Instance.new("Decal")
            d.Name = tostring(i)
            d.Texture = tostring(texId)
            d.Parent = folder
            table.insert(allDecals, d)
        end
    end
    -- Frames into MeshFlipbooks/<layer name>, assigned to that layer.
    local function fillLayerFlipbook(mf, decal, textures, allDecals)
        local sub = mf:FindFirstChild(decal.Name)
        if sub and not sub:IsA("Folder") then
            sub.Parent = nil
        end
        fillFlipbookFolder(mf, decal.Name, textures, allDecals)
        decal:SetAttribute("LayerFlipbook", decal.Name)
    end

    local function insertFlipbookEntry(entry)
        if not entry or not entry.textures or #entry.textures == 0 then
            return
        end
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Insert MeshFlipbook")
        -- Selected Folders or Models of mesh frames: image k on frame k.
        local frameSets = MeshFrameTargets.selectedSets(ctx.Selection:Get())
        local unusedTextures = 0
        for _, set in ipairs(frameSets) do
            unusedTextures = math.max(unusedTextures, MeshFrameTargets.applyTextures(set, entry.textures))
        end
        if unusedTextures > 0 then
            Widgets.showToast(
                unusedTextures .. " flipbook image(s) unused: the sequence has fewer mesh frames.",
                "warn",
                4
            )
        end
        -- Nothing selected: a Folder of Decals in workspace, kept as storage (a Decal
        -- draws only on a part).
        local imgLabels = ctx.selectedImageLabels or {}
        local mattes = ctx.selectedMattes or {}
        if
            #frameSets == 0
            and #ctx.selectedParts == 0
            and #ctx.selectedBeams == 0
            and #imgLabels == 0
            and #(ctx.selectedTrailEmitters or {}) == 0
            and #(ctx.selectedBeamNatives or {}) == 0
            and #mattes == 0
        then
            local folder = Instance.new("Folder")
            folder.Name = entry.name
            local standAloneDecals = {}
            for i, texId in ipairs(entry.textures) do
                local d = Instance.new("Decal")
                d.Name = tostring(i)
                d.Texture = tostring(texId)
                d.Parent = folder
                table.insert(standAloneDecals, d)
            end
            folder.Parent = workspace
            preloadDecals(standAloneDecals)
            ChangeHistoryService:SetWaypoint("Part-Icles: Insert Flipbook Folder")
            ctx.Selection:Set({ folder })
            return
        end
        local allDecals = {}
        -- The runtime flipbook uses SurfaceAppearance.ColorMap when present, else a
        -- Decal: a Decal is added only when neither exists.
        local touchedLayers = false
        for _, part in ipairs(ctx.selectedParts) do
            local mf = part:FindFirstChild("MeshFlipbooks")
            if not mf then
                mf = Instance.new("Folder")
                mf.Name = "MeshFlipbooks"
                mf.Parent = part
            end
            local rt = part:FindFirstChild("RenderTemplate")
            local config = part:FindFirstChild("PartIcleProperties")
            local layersMode = config ~= nil and config:GetAttribute("DecalLayers") == true
            local targets = (layersMode and rt) and layerTargets(rt, entry.name) or {}
            if #targets > 0 then
                for _, decal in ipairs(targets) do
                    fillLayerFlipbook(mf, decal, entry.textures, allDecals)
                end
                touchedLayers = true
            else
                -- An older item, or a SurfaceAppearance with no active layer: flat
                -- frames. Layer folders stay.
                for _, child in mf:GetChildren() do
                    if not (layersMode and child:IsA("Folder")) then
                        child.Parent = nil
                    end
                end
                for i, texId in ipairs(entry.textures) do
                    local d = Instance.new("Decal")
                    d.Name = tostring(i)
                    d.Texture = tostring(texId)
                    d.Parent = mf
                    table.insert(allDecals, d)
                end
                if
                    rt
                    and not layersMode
                    and not rt:FindFirstChildWhichIsA("SurfaceAppearance")
                    and not rt:FindFirstChildWhichIsA("Decal")
                then
                    Instance.new("Decal").Parent = rt
                end
            end
        end
        if touchedLayers and ctx.populate and ctx.populate.populateDecals then
            ctx.populate.populateDecals(ctx.selectedParts)
        end
        for _, beam in ipairs(ctx.selectedBeams) do
            fillFlipbookFolder(beam, "BeamFlipbooks", entry.textures, allDecals)
        end
        for _, beam in ipairs(ctx.selectedBeamNatives or {}) do
            fillFlipbookFolder(beam, "BeamFlipbooks", entry.textures, allDecals)
        end
        for _, te in ipairs(ctx.selectedTrailEmitters or {}) do
            fillFlipbookFolder(te, "TrailFlipbooks", entry.textures, allDecals)
        end
        -- FlipbookSource is set to Decals so the frames are used.
        for _, img in ipairs(imgLabels) do
            fillFlipbookFolder(img, "ImageFlipbooks", entry.textures, allDecals)
            if ctx.TypeRegistry then
                pcall(function()
                    ctx.TypeRegistry.write(img, "FlipbookSource", "Decals")
                end)
            end
        end
        -- Mattes: frames for the picture or the mask, whichever is Active.
        for _, matte in ipairs(mattes) do
            if ctx.TypeRegistry then
                MatteTargets.applyFlipbook(ctx, matte, entry.textures, allDecals)
            end
        end
        preloadDecals(allDecals)
        ChangeHistoryService:SetWaypoint("Part-Icles: Insert MeshFlipbook")
        ctx.InventoryData.addRecent(entry.name)
        -- Adding child Decals fires no signal the panel listens to.
        if ctx.populate then
            if ctx.populate.populateParts and #ctx.selectedParts > 0 then
                pcall(ctx.populate.populateParts, ctx.selectedParts)
            end
            if ctx.populate.populateBeams and #ctx.selectedBeams > 0 then
                pcall(ctx.populate.populateBeams, ctx.selectedBeams)
            end
            if ctx.populate.populateBeamNatives and #(ctx.selectedBeamNatives or {}) > 0 then
                pcall(ctx.populate.populateBeamNatives, ctx.selectedBeamNatives)
            end
            if ctx.populate.populateTrailEmitters and #(ctx.selectedTrailEmitters or {}) > 0 then
                pcall(ctx.populate.populateTrailEmitters, ctx.selectedTrailEmitters)
            end
            if ctx.populate.populateMattes and #mattes > 0 then
                pcall(ctx.populate.populateMattes, mattes)
            end
        end
    end

    if UI.InvDeleteBtn then
        Connections["InvFBDelete"] = UI.InvDeleteBtn.Activated:Connect(function()
            if not _currentEntry or _currentEntry._type ~= "meshflipbook" then
                return
            end
            LocalInventoryData.removeFlipbook(_currentEntry.name)
            closeDetail()
            refreshGrid()
        end)
    end

    return {
        showFlipbookDetail = showFlipbookDetail,
        insertFlipbookEntry = insertFlipbookEntry,
        closeDetail = closeDetail,
        getCurrentEntry = function()
            return _currentEntry
        end
    }
end
