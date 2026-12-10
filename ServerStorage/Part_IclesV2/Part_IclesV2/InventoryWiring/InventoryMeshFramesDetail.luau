--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The details panel and insert of a MeshFrames entry (a saved set of MeshParts named
-- 1..N). Returns { showMeshFramesDetail, insertMeshFramesEntry, closeDetail,
-- getCurrentEntry, viewOptionsFor }.

local LocalMeshFrames = require(script.Parent.Parent.Modules.LocalMeshFrames)
local Log = require(script.Parent.Parent.Modules.Part.Log)
local MeshFramesMod = require(script.Parent.Parent.Modules.Part.MeshFrames)

return function(ctx, refreshGrid, clearSelection, assetApi)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UIBuilder = ctx.UIBuilder
    local LocalInventoryData = ctx.LocalInventoryData
    local InventoryData = ctx.InventoryData
    local Utility = ctx.util

    local _currentEntry = nil
    local _detailConn = nil

    -- The "mf:" prefix keeps an entry apart from an asset of the same name in assetApi's
    -- preview cache; Grid builds tiles with the same options, so tile and details share
    -- one decode.
    local function viewOptionsFor(entry)
        return { cacheKey = "mf:" .. (entry.name or ""), firstOnly = true }
    end

    local function stopDetailPreview()
        if _detailConn then
            _detailConn:Disconnect()
            _detailConn = nil
        end
        if UI.InvAssetViewport then
            assetApi.clearViewport(UI.InvAssetViewport)
        end
    end
    -- A hidden details panel stops spinning its preview.
    Connections["InvMeshFramesPreviewStop"] = UI.InvDetail:GetPropertyChangedSignal("Visible"):Connect(function()
        if not UI.InvDetail.Visible then
            stopDetailPreview()
        end
    end)

    local function showMeshFramesDetail(entry)
        stopDetailPreview()
        _currentEntry = entry
        local frameCount = entry.frameCount or 0
        UI.InvDetailName.Text = entry.name or ""
        UI.InvDetailName.TextEditable = true
        if UI.InvDetailEditIcon then
            UI.InvDetailEditIcon.Visible = true
        end
        if UI.InvDetailIDLabel then
            UI.InvDetailIDLabel.Text = "Frames"
        end
        UI.InvDetailID.Text = tostring(frameCount)
        if UI.InvDetailKeywordsLabel then
            UI.InvDetailKeywordsLabel.Text = "Size"
        end
        UI.InvDetailKeywords.Text = string.format("%.1f KB compressed", #(entry.data or "") / 1024)
        UI.InvDetailInfo.Text = "Mesh Frames, " .. frameCount .. " frames"
        if UI.InvDetailGrid then
            UI.InvDetailGrid.Visible = false
        end
        if UI.InvDetailGridLabel then
            UI.InvDetailGridLabel.Visible = false
        end
        if UI.InvDetailPreview then
            UI.InvDetailPreview.Visible = false
        end
        local viewport = UI.InvAssetViewport
        if viewport then
            viewport.Visible = true
            _detailConn = assetApi.showViewportPreview(viewport, entry, viewOptionsFor(entry))
        end
        local isFav = InventoryData.isFavourite(entry.name)
        UI.InvFavBtn.Text = isFav and "Favourited!" or "Favourite"
        UI.InvFavBtn.TextColor3 = isFav and UIBuilder.Theme.Gold or UIBuilder.Theme.MutedGold
        UI.InvFavBtn.Visible = true
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = true
        end
        if UI.InvTrustBtn then
            UI.InvTrustBtn.Visible = false
        end
        Utility.positionPanelBeside(UI.InventoryPanel, UI.InvDetail, 4)
        UI.InvDetail.Visible = true
    end

    local function closeDetail()
        stopDetailPreview()
        UI.InvDetail.Visible = false
        _currentEntry = nil
        if UI.InvDetailPreview then
            UI.InvDetailPreview.Visible = true
        end
        if UI.InvAssetViewport then
            UI.InvAssetViewport.Visible = false
        end
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = false
        end
        if clearSelection then
            clearSelection()
        end
    end

    -- The decoded frames (MeshParts, or Parts with a SpecialMesh) in order, named 1..N;
    -- anything else is dropped.
    local function deserializeFrames(entry)
        local ok, instances = pcall(LocalInventoryData.deserializeAsset, entry.data)
        if not ok or not instances then
            return nil
        end
        local frames = {}
        for _, instance in ipairs(instances) do
            if MeshFramesMod.isFrame(instance) then
                table.insert(frames, instance)
            else
                instance:Destroy()
            end
        end
        LocalMeshFrames.sortByFrameNumber(frames)
        for i, frame in ipairs(frames) do
            frame.Name = tostring(i)
        end
        return frames
    end

    -- Frames under an emitter are hidden, inert mesh carriers parked at the emitter.
    local function makeFrameInert(frame, emitterCFrame)
        frame.Anchored = true
        frame.CanCollide = false
        frame.CanQuery = false
        frame.CanTouch = false
        frame.CastShadow = false
        frame.Transparency = 1
        frame.CFrame = emitterCFrame
    end

    local function ensureFramesFolder(part)
        local folder = part:FindFirstChild("MeshFrames")
        if folder and not folder:IsA("Folder") then
            -- Taken out, not destroyed: Studio's undo gives back only what was not
            -- destroyed.
            folder.Parent = nil
            folder = nil
        end
        if not folder then
            folder = Instance.new("Folder")
            folder.Name = "MeshFrames"
            folder.Parent = part
        end
        return folder
    end

    -- Fills the MeshFrames folder of every selected transformed Part (read by
    -- Part/MeshFrames). With nothing selected the frames go into a workspace Folder named
    -- after the entry.
    local function insertMeshFramesEntry(entry)
        if not entry or not entry.data then
            return
        end
        local frames = deserializeFrames(entry)
        if not frames or #frames == 0 then
            Log.warn("[Part-Icles] Failed to deserialize mesh frames")
            return
        end
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Insert Mesh Frames")
        local selectedParts = ctx.selectedParts or {}
        if #selectedParts == 0 then
            local folder = Instance.new("Folder")
            folder.Name = entry.name
            for _, frame in ipairs(frames) do
                frame.Parent = folder
            end
            folder.Parent = workspace
            ChangeHistoryService:SetWaypoint("Part-Icles: Insert Mesh Frames Folder")
            ctx.Selection:Set({ folder })
            return
        end
        for _, part in ipairs(selectedParts) do
            local folder = ensureFramesFolder(part)
            for _, child in ipairs(folder:GetChildren()) do
                if MeshFramesMod.isFrame(child) then
                    child.Parent = nil
                end
            end
            for _, frame in ipairs(frames) do
                local copy = frame:Clone()
                makeFrameInert(copy, part.CFrame)
                copy.Parent = folder
            end
        end
        for _, frame in ipairs(frames) do
            frame:Destroy()
        end
        ChangeHistoryService:SetWaypoint("Part-Icles: Insert Mesh Frames")
        InventoryData.addRecent(entry.name)
        -- Adding children fires no signal the panel listens to; the Mesh Frames rows show
        -- the new count.
        if ctx.populate and ctx.populate.populateParts then
            pcall(ctx.populate.populateParts, selectedParts)
        end
    end

    if UI.InvDeleteBtn then
        Connections["InvMFDelete"] = UI.InvDeleteBtn.Activated:Connect(function()
            if not _currentEntry or _currentEntry._type ~= "meshframes" then
                return
            end
            LocalMeshFrames.remove(_currentEntry.name)
            closeDetail()
            refreshGrid()
        end)
    end

    return {
        showMeshFramesDetail = showMeshFramesDetail,
        insertMeshFramesEntry = insertMeshFramesEntry,
        closeDetail = closeDetail,
        getCurrentEntry = function()
            return _currentEntry
        end,
        viewOptionsFor = viewOptionsFor
    }
end
