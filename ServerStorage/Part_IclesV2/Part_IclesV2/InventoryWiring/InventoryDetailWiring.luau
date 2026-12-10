--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The details popup of a texture or flipbook: preview, insert, copy id, keyboard.
    Returns { showDetail, closeDetail, insertEntry, getDetailEntry } to InventoryWiring.
]]

local TexturePin = require(script.Parent.Parent.Modules.Part.TexturePin)
local SheetFrame = require(script.Parent.Parent.Modules.UIBuilder.SheetFrame)

local MeshFrameTargets = require(script.Parent.MeshFrameTargets)
local MatteTargets = require(script.Parent.MatteTargets)
local GridText = require(script.Parent.GridText)

-- Lays a native emitter's flipbook out as columns x rows: one of the engine's square
-- layouts where there is one, else Custom. The same rule as the Particles section's
-- Flipbook Grid row (PropertyInputsPE).
local function layFlipbook(emitter, columns, rows)
    local layout = Enum.ParticleFlipbookLayout.Custom
    if columns == rows and (columns == 2 or columns == 4 or columns == 8) then
        layout = Enum.ParticleFlipbookLayout["Grid" .. columns .. "x" .. columns]
    end
    emitter.FlipbookLayout = layout
    if layout == Enum.ParticleFlipbookLayout.Custom then
        emitter.FlipbookSizeX = columns
        emitter.FlipbookSizeY = rows
    end
end

-- An insert writes the item's LIVE RenderTemplate; a new _PoolGen makes pooled clones
-- drop the old texture.
local function bumpRTPoolGen(item)
    if not item then
        return
    end
    local rt = item:FindFirstChild("RenderTemplate")
    if not rt then
        return
    end
    local cur = rt:GetAttribute("_PoolGen") or 0
    pcall(function()
        rt:SetAttribute("_PoolGen", cur + 1)
    end)
end

return function(ctx, refreshGrid, clearSelection)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local ChangeHistoryService = ctx.ChangeHistoryService
    local UIBuilder = ctx.UIBuilder
    local InventoryData = ctx.InventoryData
    local LocalInventoryData = ctx.LocalInventoryData
    local UserInputService = ctx.UserInputService

    local _detailEntry = nil
    local _previewAnimThread = nil
    -- A spritesheet's frame view; another detail module's own preview image hides it.
    local previewSheet = SheetFrame.new(UI.InvDetailPreview)

    -- Shared with InventoryFlipbookDetail, so both panels open on the same side.
    local Utility = ctx.util
    local function positionDetailPanel()
        Utility.positionPanelBeside(UI.InventoryPanel, UI.InvDetail, 0)
    end
    Connections["InvDetailPos"] = UI.InventoryPanel:GetPropertyChangedSignal("Position"):Connect(positionDetailPanel)
    -- AbsoluteSize covers a resize and the scale slider alike, once the new size is laid
    -- out.
    Connections["InvDetailSize"] =
        UI.InventoryPanel:GetPropertyChangedSignal("AbsoluteSize"):Connect(positionDetailPanel)
    Connections["InvDetailOwnSize"] = UI.InvDetail:GetPropertyChangedSignal("AbsoluteSize"):Connect(positionDetailPanel)

    local function stopPreviewAnim()
        if _previewAnimThread then
            task.cancel(_previewAnimThread)
            _previewAnimThread = nil
        end
    end

    local function closeDetail()
        stopPreviewAnim()
        previewSheet.hide()
        UI.InvDetail.Visible = false
        _detailEntry = nil
        if UI.InvDetailPreview then
            UI.InvDetailPreview.Visible = true
        end
        if UI.InvAssetViewport then
            UI.InvAssetViewport.Visible = false
        end
        if clearSelection then
            clearSelection()
        end
    end

    local function showDetail(entry)
        stopPreviewAnim()
        _detailEntry = entry
        UI.InvDetailName.Text = entry.name or ""
        UI.InvDetailName.TextEditable = entry.isCustom == true
        if UI.InvDetailEditIcon then
            UI.InvDetailEditIcon.Visible = entry.isCustom == true
        end
        UI.InvDetailID.Text = entry.id or ""
        if UI.InvDetailIDLabel then
            UI.InvDetailIDLabel.Text = "Asset ID"
        end
        if UI.InvDetailKeywordsLabel then
            UI.InvDetailKeywordsLabel.Text = "Keywords"
        end
        local kwText = entry.keywords and table.concat(entry.keywords, ", ") or ""
        UI.InvDetailKeywords.Text = kwText
        local infoParts = {}
        local columns, rows = GridText.of(entry)
        if columns then
            table.insert(infoParts, GridText.label(columns, rows) .. " flipbook")
        end
        if entry.resolution then
            table.insert(infoParts, entry.resolution .. "px")
        end
        if entry.fps then
            table.insert(infoParts, entry.fps .. " fps")
        end
        UI.InvDetailInfo.Text = #infoParts > 0 and table.concat(infoParts, ", ") or "Static texture"
        -- Editable for local textures, read-only for remote ones.
        if UI.InvDetailGrid and UI.InvDetailGridLabel then
            UI.InvDetailGridLabel.Visible = true
            UI.InvDetailGrid.Visible = true
            UI.InvDetailGrid.Text = GridText.format(columns, rows)
            UI.InvDetailGrid.TextEditable = entry.isCustom == true
        end
        -- The image, or one frame of a spritesheet; a sheet with fps 0 stays on its first
        -- frame.
        local sheetFps = nil
        if columns then
            previewSheet.show("rbxassetid://" .. entry.id, columns, rows)
            local fps = entry.fps or 24
            if fps > 0 then
                sheetFps = fps
            end
        else
            previewSheet.hide()
            UI.InvDetailPreview.Image = "rbxassetid://" .. entry.id
        end
        local isFav = InventoryData.isFavourite(entry.id)
        UI.InvFavBtn.Text = isFav and "Favourited!" or "Favourite"
        UI.InvFavBtn.TextColor3 = isFav and UIBuilder.Theme.Gold or UIBuilder.Theme.MutedGold
        if UI.InvFavBtn then
            UI.InvFavBtn.Visible = true
        end
        if UI.InvDeleteBtn then
            UI.InvDeleteBtn.Visible = entry.isCustom == true
        end
        -- Only asset entries have events to trust.
        if UI.InvTrustBtn then
            UI.InvTrustBtn.Visible = false
        end
        positionDetailPanel()
        UI.InvDetail.Visible = true
        -- The loop ends when the panel hides or another kind of entry takes the preview.
        if sheetFps then
            local totalFrames = columns * rows
            _previewAnimThread = task.spawn(function()
                local frame = 0
                while UI.InvDetail.Visible and previewSheet.shown do
                    previewSheet.setFrame(frame)
                    frame = (frame + 1) % totalFrames
                    task.wait(1 / sheetFps)
                end
            end)
        end
    end

    Connections["InvDetailClose"] = UI.InvDetailClose.Activated:Connect(function()
        closeDetail()
    end)

    if UI.InvCopyIdBtn then
        Connections["InvCopyId"] = UI.InvCopyIdBtn.Activated:Connect(function()
            if not _detailEntry then
                return
            end
            -- Focused, ready for Ctrl+C.
            UI.InvDetailID:CaptureFocus()
            UI.InvDetailID.SelectionStart = 1
            UI.InvDetailID.CursorPosition = #UI.InvDetailID.Text + 1
            UI.InvCopyIdBtn.Text = "Ctrl+C"
            task.delay(2, function()
                if UI.InvCopyIdBtn then
                    UI.InvCopyIdBtn.Text = "Copy"
                end
            end)
        end)
    end

    -- Insert, from the details or a tile's quick insert.

    local function insertEntry(entry)
        if not entry then
            return
        end
        local assetUrl = "rbxassetid://" .. entry.id
        local sheetColumns, sheetRows = GridText.of(entry)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Insert Texture")
        -- Selected Folders or Models of mesh frames: the one image on every frame.
        for _, set in ipairs(MeshFrameTargets.selectedSets(ctx.Selection:Get())) do
            MeshFrameTargets.applyTextures(set, { entry.id })
        end
        for _, part in ipairs(ctx.selectedParts) do
            local rt = part:FindFirstChild("RenderTemplate")
            if rt then
                -- SurfaceAppearance.ColorMap first, else a Decal or Texture: the surface
                -- the runtime flipbook uses (Part/Flipbook).
                local sa = rt:FindFirstChildWhichIsA("SurfaceAppearance")
                if sa then
                    pcall(function()
                        sa.ColorMap = assetUrl
                    end)
                else
                    local decal = rt:FindFirstChildWhichIsA("Decal") or rt:FindFirstChildWhichIsA("Texture")
                    if decal then
                        pcall(function()
                            decal.Texture = assetUrl
                        end)
                    end
                end
                bumpRTPoolGen(part)
            end
        end
        for _, beam in ipairs(ctx.selectedBeams) do
            -- On the source and the RenderTemplate: the panel reads the RenderTemplate,
            -- Explorer shows the source.
            pcall(function()
                beam.Texture = assetUrl
            end)
            local rt = beam:FindFirstChild("RenderTemplate")
            if rt then
                pcall(function()
                    rt.Texture = assetUrl
                end)
                bumpRTPoolGen(beam)
            end
        end
        -- Beam.Texture is a native property, not an attribute: SelectionHandler sees no
        -- change.
        if ctx.populate and ctx.populate.populateBeams and ctx.selectedBeams and #ctx.selectedBeams > 0 then
            pcall(function()
                ctx.populate.populateBeams(ctx.selectedBeams)
            end)
        end
        for _, trail in ipairs(ctx.selectedTrails) do
            pcall(function()
                trail.Texture = assetUrl
            end)
        end
        -- Immediate; the Changed hook would refresh it a little later.
        if ctx.populate and ctx.populate.populateTrails and ctx.selectedTrails and #ctx.selectedTrails > 0 then
            pcall(function()
                ctx.populate.populateTrails(ctx.selectedTrails)
            end)
        end
        for _, beam in ipairs(ctx.selectedBeamNatives or {}) do
            pcall(function()
                beam.Texture = assetUrl
            end)
        end
        if
            ctx.populate
            and ctx.populate.populateBeamNatives
            and ctx.selectedBeamNatives
            and #ctx.selectedBeamNatives > 0
        then
            pcall(function()
                ctx.populate.populateBeamNatives(ctx.selectedBeamNatives)
            end)
        end
        -- A TrailEmitter's texture is on its RenderTemplate: the hidden source Trail
        -- never draws.
        for _, te in ipairs(ctx.selectedTrailEmitters or {}) do
            local rt = te:FindFirstChild("RenderTemplate")
            if rt and rt:IsA("Trail") then
                pcall(function()
                    rt.Texture = assetUrl
                end)
                bumpRTPoolGen(te)
            end
        end
        if
            ctx.populate
            and ctx.populate.populateTrailEmitters
            and ctx.selectedTrailEmitters
            and #ctx.selectedTrailEmitters > 0
        then
            pcall(function()
                ctx.populate.populateTrailEmitters(ctx.selectedTrailEmitters)
            end)
        end
        for _, img in ipairs(ctx.selectedImageLabels or {}) do
            pcall(function()
                img.Image = assetUrl
            end)
            -- In the config too, which Populate and Emit read.
            if ctx.TypeRegistry then
                pcall(function()
                    ctx.TypeRegistry.write(img, "Image", assetUrl)
                end)
            end
            local rt = img:FindFirstChild("RenderTemplate")
            if rt and rt:IsA("ImageLabel") then
                pcall(function()
                    rt.Image = assetUrl
                end)
                bumpRTPoolGen(img)
            end
            -- A spritesheet entry sets the ImageLabel to Spritesheet with its grid, and
            -- its size when known, so the first emit crops right before ImageSheetSize
            -- answers.
            if sheetColumns and ctx.TypeRegistry then
                pcall(function()
                    ctx.TypeRegistry.write(img, "FlipbookSource", "Spritesheet")
                end)
                pcall(function()
                    ctx.TypeRegistry.write(img, "GridCols", sheetColumns)
                end)
                pcall(function()
                    ctx.TypeRegistry.write(img, "GridRows", sheetRows)
                end)
                local cfg = img:FindFirstChild("PartIcleProperties")
                if cfg and entry.resolution then
                    -- Both or neither: a `_SheetSize` without its `_SheetAsset` is never
                    -- trusted.
                    pcall(function()
                        cfg:SetAttribute("_SheetSize", Vector2.new(entry.resolution, entry.resolution))
                        cfg:SetAttribute("_SheetAsset", entry.id)
                    end)
                end
            end
        end
        -- Mattes: a still image for the picture or the mask, whichever is Active.
        for _, matte in ipairs(ctx.selectedMattes or {}) do
            if ctx.TypeRegistry then
                MatteTargets.applyTexture(ctx, matte, assetUrl)
            end
        end
        if ctx.populate and ctx.populate.populateMattes and ctx.selectedMattes and #ctx.selectedMattes > 0 then
            pcall(function()
                ctx.populate.populateMattes(ctx.selectedMattes)
            end)
        end
        for _, pe in ipairs(ctx.selectedPEs) do
            pcall(function()
                pe.Texture = assetUrl
            end)
            -- A static texture clears the layout, so the emitter does not cut it by its
            -- old sheet's grid.
            if sheetColumns then
                pcall(layFlipbook, pe, sheetColumns, sheetRows)
                pcall(function()
                    pe.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
                end)
            else
                pcall(function()
                    pe.FlipbookLayout = Enum.ParticleFlipbookLayout.None
                end)
            end
        end
        -- Immediate; the Changed hook would refresh it a little later.
        if ctx.populate and ctx.populate.populatePEs and ctx.selectedPEs and #ctx.selectedPEs > 0 then
            pcall(function()
                ctx.populate.populatePEs(ctx.selectedPEs)
            end)
        end
        -- Decals and Textures selected directly.
        for _, obj in ipairs(ctx.Selection:Get()) do
            if obj:IsA("Decal") or obj:IsA("Texture") then
                pcall(function()
                    obj.Texture = assetUrl
                end)
            end
        end
        -- Pinned so the engine does not evict the texture before an emit.
        TexturePin.pin(assetUrl)
        ChangeHistoryService:SetWaypoint("Part-Icles: Insert Texture")
        InventoryData.addRecent(entry.id)
    end

    Connections["InvKeyboard"] = UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe then
            return
        end
        if not UI.InventoryPanel.Visible then
            return
        end
        if input.KeyCode == Enum.KeyCode.Escape then
            if UI.InvDetail.Visible then
                closeDetail()
            end
        end
    end)

    if UI.InvDeleteBtn then
        Connections["InvDelete"] = UI.InvDeleteBtn.Activated:Connect(function()
            if not _detailEntry or not _detailEntry.isCustom then
                return
            end
            LocalInventoryData.removeTexture(_detailEntry.id)
            closeDetail()
            refreshGrid()
        end)
    end

    return {
        showDetail = showDetail,
        closeDetail = closeDetail,
        insertEntry = insertEntry,
        getDetailEntry = function()
            return _detailEntry
        end
    }
end
