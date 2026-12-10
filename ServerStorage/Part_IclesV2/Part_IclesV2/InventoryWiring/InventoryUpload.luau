--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Uploads images from disk to the Local Inventory: in Textures each file is a texture, in
    Flipbooks all files are the frames of one named flipbook.
    Every upload and spritesheet dissect is a job on one queue (enqueueJob): a new one is never
    refused, at most MAX_JOBS_AT_ONCE run and the rest wait under a "Queued" row.
]]

local StudioService = game:GetService("StudioService")
local AssetService = game:GetService("AssetService")

local PngDecoder = require(script.Parent.Parent.Modules["png-luau"])
local Auth = require(script.Parent.Parent.Modules.Auth)
local FriendlyName = require(script.Parent.Parent.Modules.FriendlyName)
local Log = require(script.Parent.Parent.Modules.Part.Log)

return function(ctx, getActiveMode, refreshCallback, refreshGridOnly)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local LocalInventoryData = ctx.LocalInventoryData
    local T = ctx.UIBuilder.Theme

    if not UI.InvToolUpload then
        return
    end

    local _uploadPending = nil -- the files, while the flipbook name is asked
    local _refreshDebounce = nil

    local _trackedTasks = {}
    local _destroyed = false
    local function trackedSpawn(fn, ...)
        if _destroyed then
            return nil
        end
        local t = task.spawn(fn, ...)
        _trackedTasks[#_trackedTasks + 1] = t
        return t
    end
    local function trackedDelay(delay, fn)
        if _destroyed then
            return nil
        end
        local t = task.delay(delay, fn)
        _trackedTasks[#_trackedTasks + 1] = t
        return t
    end
    ctx._inventoryUploadTeardown = function()
        _destroyed = true
        for _, t in ipairs(_trackedTasks) do
            pcall(task.cancel, t)
        end
        _trackedTasks = {}
        if _refreshDebounce then
            pcall(task.cancel, _refreshDebounce)
            _refreshDebounce = nil
        end
    end

    local function debouncedRefresh()
        if _destroyed then
            return
        end
        if _refreshDebounce then
            task.cancel(_refreshDebounce)
        end
        _refreshDebounce = trackedDelay(0.8, function()
            _refreshDebounce = nil
            if _destroyed then
                return
            end
            if refreshGridOnly then
                refreshGridOnly()
            else
                refreshCallback()
            end
        end)
    end

    -- The status panel, beside the inventory during uploads.
    local invPanel = UI.InventoryPanel
    local statusPanel = Instance.new("Frame")
    statusPanel.Name = "UploadStatus"
    statusPanel.BackgroundColor3 = T.PanelBg
    statusPanel.BackgroundTransparency = T.PanelAlpha
    statusPanel.Size = UDim2.new(0, 180, 0, 0)
    statusPanel.AutomaticSize = Enum.AutomaticSize.Y
    statusPanel.Visible = false
    statusPanel.ClipsDescendants = true
    statusPanel.Parent = invPanel.Parent
    local spc = Instance.new("UICorner")
    spc.CornerRadius = T.Corner
    spc.Parent = statusPanel
    local sps = Instance.new("UIStroke")
    sps.Color = T.Border
    sps.Transparency = T.BorderAlpha
    sps.Thickness = 1
    sps.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    sps.Parent = statusPanel
    local _themed = ctx.UIBuilder.getThemed and ctx.UIBuilder.getThemed()
    if _themed then
        table.insert(_themed.panels, statusPanel)
        table.insert(_themed.strokes, sps)
    end
    local spl = Instance.new("UIListLayout")
    spl.Padding = UDim.new(0, 2)
    spl.SortOrder = Enum.SortOrder.LayoutOrder
    spl.Parent = statusPanel
    local spp = Instance.new("UIPadding")
    spp.PaddingLeft = UDim.new(0, 6)
    spp.PaddingRight = UDim.new(0, 6)
    spp.PaddingTop = UDim.new(0, 4)
    spp.PaddingBottom = UDim.new(0, 4)
    spp.Parent = statusPanel
    -- Right of the inventory, or below it while the details are open. The inventory draws
    -- at Size x its header scale (UI.InvScale), so its edges are measured with it.
    local function repositionStatus()
        local pos = invPanel.Position
        local sz = invPanel.Size
        local panelScale = UI.InvScale and UI.InvScale.Scale or 1
        if UI.InvDetail and UI.InvDetail.Visible and not UI.InvDetail:IsDescendantOf(invPanel) then
            statusPanel.Position =
                UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + sz.Y.Offset * panelScale + 4)
        else
            statusPanel.Position =
                UDim2.new(pos.X.Scale, pos.X.Offset + sz.X.Offset * panelScale + 6, pos.Y.Scale, pos.Y.Offset)
        end
    end
    repositionStatus()
    Connections["UploadStatusPos"] = invPanel:GetPropertyChangedSignal("Position"):Connect(repositionStatus)
    Connections["UploadStatusSize"] = invPanel:GetPropertyChangedSignal("Size"):Connect(repositionStatus)
    Connections["UploadStatusScale"] = invPanel:GetPropertyChangedSignal("AbsoluteSize"):Connect(repositionStatus)
    if UI.InvDetail then
        Connections["UploadStatusDetail"] = UI.InvDetail:GetPropertyChangedSignal("Visible"):Connect(repositionStatus)
    end

    local function updateStatusVisibility()
        local hasChildren = false
        for _, child in ipairs(statusPanel:GetChildren()) do
            if child:IsA("TextLabel") then
                hasChildren = true
                break
            end
        end
        statusPanel.Visible = hasChildren and invPanel.Visible
    end
    Connections["UploadStatusVis"] = invPanel:GetPropertyChangedSignal("Visible"):Connect(updateStatusVisibility)

    local function createStatusRow(label)
        local row = Instance.new("TextLabel")
        row.Name = "Row"
        row.BackgroundTransparency = 1
        row.Text = label
        row.TextColor3 = T.MutedGold
        row.Font = T.Font
        row.TextSize = 9
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextTruncate = Enum.TextTruncate.AtEnd
        row.Size = UDim2.new(1, 0, 0, 14)
        row.Parent = statusPanel
        updateStatusVisibility()
        return row
    end

    local function removeStatusRow(row, delay)
        trackedDelay(delay or 3, function()
            if _destroyed then
                return
            end
            if row and row.Parent then
                row:Destroy()
            end
            updateStatusVisibility()
        end)
    end

    -- Retries fn with a growing delay, counting down on statusRow. -> validId, errorMsg
    local MAX_RETRIES = 10
    local function uploadWithRetry(fn, statusRow, label)
        local delay = 3
        for attempt = 1, MAX_RETRIES + 1 do
            local ok, assetId = pcall(fn)
            local validId = ok and assetId and tonumber(assetId)
            if validId then
                return validId, nil
            end
            local errMsg = not ok and tostring(assetId) or "invalid response"
            if attempt > MAX_RETRIES then
                return nil, errMsg
            end
            local startWait = os.clock()
            while os.clock() - startWait < delay do
                local rem = math.ceil(delay - (os.clock() - startWait))
                statusRow.Text = label .. " (retry " .. attempt .. "/" .. MAX_RETRIES .. ", " .. rem .. "s)"
                task.wait(1)
            end
            delay = math.min(delay * 1.5, 30)
        end
    end

    -- Each job uploads its images one after another, so the cap bounds the
    -- CreateAssetAsync calls in flight (about 30 a minute are allowed; past it
    -- uploadWithRetry waits) and the sheets loaded.
    local MAX_JOBS_AT_ONCE = 2
    local _jobsActive = 0
    local _jobQueue = {}
    local function pumpJobs()
        while #_jobQueue > 0 and _jobsActive < MAX_JOBS_AT_ONCE and not _destroyed do
            local job = table.remove(_jobQueue, 1)
            _jobsActive += 1
            trackedSpawn(function()
                local ok, err = pcall(job.run, job.row)
                if not ok then
                    job.row.Text = job.label .. ": FAILED"
                    job.row.TextColor3 = Color3.fromRGB(238, 100, 100)
                    removeStatusRow(job.row, 5)
                    Log.warn("Part-Icles: " .. job.label .. " failed: " .. tostring(err))
                end
                _jobsActive -= 1
                pumpJobs()
            end)
        end
    end

    -- Shows the job's row at once, so the click is answered.
    local function enqueueJob(label, run)
        local row = createStatusRow(label .. ": Queued")
        table.insert(_jobQueue, { label = label, row = row, run = run })
        pumpJobs()
    end

    local function doUpload(files, flipbookName, statusRow)
        local batchName = flipbookName or "Textures"
        statusRow.Text = batchName .. ": Starting..."
        local ids = {}
        local failed = 0

        -- One disk write for the batch.
        LocalInventoryData.beginBatch()
        local batchOk, batchErr = pcall(function()
            for fi, file in ipairs(files) do
                statusRow.Text = batchName .. ": Uploading " .. fi .. "/" .. #files .. "..."

                -- A frame between heavy calls.
                task.wait()

                local fileName = file.Name:gsub("%..+$", "")
                -- Moderation flags file names holding id-like numbers: the asset gets a
                -- generated name, and the file name stays the inventory's.
                local uploadName = FriendlyName.base()
                local validId, err = uploadWithRetry(function()
                    local img = AssetService:CreateEditableImageAsync(Content.fromUri(tostring(file:GetTemporaryId())))
                    local createOk, ret1, ret2 =
                        pcall(AssetService.CreateAssetAsync, AssetService, img, Enum.AssetType.Image, {
                            CreatorId = StudioService:GetUserId(),
                            CreatorType = Enum.AssetCreatorType.User,
                            Name = uploadName
                        })
                    pcall(img.Destroy, img)
                    if not createOk then
                        error(ret1, 0)
                    end
                    return ret2
                end, statusRow, batchName .. ": " .. fileName)
                if validId then
                    local entry = { id = tostring(validId), name = file.Name:gsub("%..+$", "") }
                    table.insert(ids, entry)
                    if not flipbookName then
                        LocalInventoryData.addTexture(entry.id, entry.name)
                        debouncedRefresh()
                    end
                else
                    failed = failed + 1
                    local shortErr = err and ": " .. tostring(err):sub(1, 60) or ""
                    statusRow.Text = batchName .. ": " .. file.Name .. " FAILED" .. shortErr
                    statusRow.TextColor3 = Color3.fromRGB(238, 100, 100)
                    Log.warn("Part-Icles: Upload failed for " .. file.Name .. (err and ": " .. err or ""))
                end

                if fi < #files then
                    task.wait(0.5)
                end
            end
        end)
        LocalInventoryData.endBatch()
        if not batchOk then
            Log.warn("Part-Icles: Upload batch error: " .. tostring(batchErr))
        end

        local failStr = failed > 0 and " (" .. failed .. " failed)" or ""

        if not flipbookName then
            -- The textures were added one by one above.
            statusRow.Text = "\u{2713} Uploaded " .. #ids .. " texture" .. (#ids ~= 1 and "s" or "") .. failStr
            statusRow.TextColor3 = T.Green
        elseif flipbookName then
            local texIds = {}
            for _, entry in ipairs(ids) do
                table.insert(texIds, "rbxassetid://" .. entry.id)
            end
            if #texIds > 0 then
                LocalInventoryData.addFlipbook(flipbookName, texIds)
            end
            statusRow.Text = "\u{2713} " .. flipbookName .. " (" .. #texIds .. " frames)" .. failStr
            statusRow.TextColor3 = T.Green
        end

        removeStatusRow(statusRow, 3)
        refreshCallback()
    end

    -- Declared before the upload handler, whose closure needs them as upvalues.
    local function blockGrid()
        if UI.InvGrid then
            UI.InvGrid.Active = false
            UI.InvGrid.ScrollingEnabled = false
        end
    end
    local function unblockGrid()
        if UI.InvGrid then
            UI.InvGrid.Active = true
            UI.InvGrid.ScrollingEnabled = true
        end
    end

    -- About CreateEditableImageAsync's limit: a bigger file fails every retry, so it is
    -- refused at once.
    local MAX_UPLOAD_BYTES = 10 * 1024 * 1024
    Connections["InvToolUpload"] = UI.InvToolUpload.Activated:Connect(function()
        local ok, files = pcall(function()
            return StudioService:PromptImportFiles({ "png", "jpg", "jpeg", "bmp", "tga" })
        end)
        if not ok or not files or #files == 0 then
            return
        end

        -- One file too large refuses the whole batch.
        local oversize = {}
        for _, f in ipairs(files) do
            local sok, sz = pcall(function()
                return f:GetSize()
            end)
            if sok and sz and sz > MAX_UPLOAD_BYTES then
                table.insert(oversize, f.Name)
            end
        end
        if #oversize > 0 then
            local row = createStatusRow("Skipped " .. #oversize .. " file(s) > 10MB: " .. oversize[1])
            removeStatusRow(row, 5)
            return
        end

        if getActiveMode() == "local_flipbooks" then
            _uploadPending = files
            if UI.FBNameInput then
                UI.FBNameInput.Text = files[1].Name:gsub("%..+$", "")
            end
            if UI.FBNameDialog then
                UI.FBNameDialog.Visible = true
            end
            if UI.FBNameBackdrop then
                UI.FBNameBackdrop.Visible = true
            end
            blockGrid()
        else
            enqueueJob("Textures", function(statusRow)
                doUpload(files, nil, statusRow)
            end)
        end
    end)

    local function closeFBPrompt()
        if UI.FBNameDialog then
            UI.FBNameDialog.Visible = false
        end
        if UI.FBNameBackdrop then
            UI.FBNameBackdrop.Visible = false
        end
        unblockGrid()
    end

    if UI.FBNameOK then
        Connections["FBNameOK"] = UI.FBNameOK.Activated:Connect(function()
            local name = UI.FBNameInput and UI.FBNameInput.Text or ""
            local files = _uploadPending
            closeFBPrompt()
            _uploadPending = nil
            if name ~= "" and files then
                enqueueJob(name, function(statusRow)
                    doUpload(files, name, statusRow)
                end)
            end
        end)
    end

    if UI.FBNameCancel then
        Connections["FBNameCancel"] = UI.FBNameCancel.Activated:Connect(function()
            closeFBPrompt()
            _uploadPending = nil
        end)
    end

    if UI.FBNameBackdrop then
        Connections["FBNameBD"] = UI.FBNameBackdrop.Activated:Connect(function()
            closeFBPrompt()
            _uploadPending = nil
        end)
    end

    -- Spritesheet dissector

    local function closeDissectDialog()
        if UI.DissectDialog then
            UI.DissectDialog.Visible = false
        end
        if UI.DissectBackdrop then
            UI.DissectBackdrop.Visible = false
        end
        unblockGrid()
    end

    -- Cuts one spritesheet into frames, uploads each and saves them as a flipbook.
    local function dissectSheet(editableImage, cols, rows, flipbookName, statusRow)
        local imgSize = editableImage.Size
        local frameW = math.floor(imgSize.X / cols)
        local frameH = math.floor(imgSize.Y / rows)
        local totalFrames = cols * rows
        statusRow.Text = flipbookName .. ": Starting..."
        local frameIds = {}
        local failed = 0

        LocalInventoryData.beginBatch()
        -- One generated name for the batch (Petal1, Petal2 ...); the flipbook keeps the
        -- user's name.
        local friendlyBase = FriendlyName.base()
        local batchOk, batchErr = pcall(function()
            for fi = 0, totalFrames - 1 do
                local col = fi % cols
                local row = math.floor(fi / cols)
                statusRow.Text = flipbookName .. ": Dissecting " .. (fi + 1) .. "/" .. totalFrames .. "..."
                task.wait()

                local frameName = FriendlyName.frame(friendlyBase, fi + 1)
                local pixelBuf =
                    editableImage:ReadPixelsBuffer(Vector2.new(col * frameW, row * frameH), Vector2.new(frameW, frameH))
                local frame = AssetService:CreateEditableImage({ Size = Vector2.new(frameW, frameH) })
                frame:WritePixelsBuffer(Vector2.new(0, 0), Vector2.new(frameW, frameH), pixelBuf)
                local validId, err = uploadWithRetry(function()
                    local _, id = AssetService:CreateAssetAsync(frame, Enum.AssetType.Image, {
                        CreatorId = StudioService:GetUserId(),
                        CreatorType = Enum.AssetCreatorType.User,
                        Name = frameName
                    })
                    return id
                end, statusRow, flipbookName .. ": Frame " .. (fi + 1))
                pcall(frame.Destroy, frame)
                if validId then
                    table.insert(frameIds, "rbxassetid://" .. tostring(validId))
                else
                    failed = failed + 1
                    local shortErr = err and ": " .. tostring(err):sub(1, 60) or ""
                    statusRow.Text = flipbookName .. ": Frame " .. (fi + 1) .. " FAILED" .. shortErr
                    statusRow.TextColor3 = Color3.fromRGB(238, 100, 100)
                    Log.warn("Part-Icles: Frame " .. (fi + 1) .. " failed" .. (err and ": " .. err or ""))
                end
                if fi < totalFrames - 1 then
                    task.wait(0.5)
                end
            end

            if #frameIds > 0 then
                LocalInventoryData.addFlipbook(flipbookName, frameIds)
            end
        end)
        LocalInventoryData.endBatch()
        if not batchOk then
            Log.warn("Part-Icles: Dissect batch error: " .. tostring(batchErr))
        end
        local failStr = failed > 0 and " (" .. failed .. " failed)" or ""
        statusRow.Text = "\u{2713} " .. flipbookName .. " (" .. #frameIds .. " frames)" .. failStr
        statusRow.TextColor3 = T.Green
        removeStatusRow(statusRow, 3)
        refreshCallback()
    end

    -- Ids from newlines, commas, rbxassetid:// links or plain numbers.
    local function parseAssetIds(text)
        local ids = {}
        local seen = {}
        for chunk in text:gmatch("[^,\n\r]+") do
            local id = chunk:match("%d+")
            if id and id ~= "" and not seen[id] then
                seen[id] = true
                table.insert(ids, id)
            end
        end
        return ids
    end

    local function getDissectGrid()
        local cols = tonumber(UI.DissectCols and UI.DissectCols.Text) or 4
        local rows = tonumber(UI.DissectRows and UI.DissectRows.Text) or 4
        -- At most 64 a side: a typo like 10000 would make enough images to run Studio out
        -- of memory.
        cols = math.min(math.max(1, math.floor(cols)), 64)
        rows = math.min(math.max(1, math.floor(rows)), 64)
        return cols, rows
    end

    -- Loads one spritesheet on the job queue, then dissects and uploads its frames.
    local function enqueueDissect(name, cols, rows, loadFn)
        enqueueJob(name, function(statusRow)
            statusRow.Text = name .. ": Loading..."
            local ok, img = pcall(loadFn)
            if _destroyed then
                if ok and img then
                    pcall(img.Destroy, img)
                end
                return
            end
            if not (ok and img) then
                statusRow.Text = name .. ": FAILED to load"
                statusRow.TextColor3 = Color3.fromRGB(238, 100, 100)
                removeStatusRow(statusRow, 5)
                Log.warn("Part-Icles: Failed to load " .. name .. (not ok and ": " .. tostring(img) or ""))
                return
            end
            local dissectOk, dissectErr = pcall(dissectSheet, img, cols, rows, name, statusRow)
            if not dissectOk then
                Log.warn("Part-Icles: Dissect error on " .. name .. ": " .. tostring(dissectErr))
            end
            pcall(img.Destroy, img)
        end)
    end

    -- The PNG fetched through the plugin's server and decoded into a new EditableImage:
    -- any asset, at full resolution. Two at a time, as a decode blocks the main thread.
    local MAX_PROXY_CONCURRENT = 2
    local _proxyActive = 0
    local function loadImageViaProxy(id)
        while _proxyActive >= MAX_PROXY_CONCURRENT do
            task.wait(0.1)
        end
        _proxyActive = _proxyActive + 1
        local ok, result = pcall(function()
            local resp = Auth.httpRequest({
                Path = "/asset?id=" .. id,
                Method = "GET",
                Headers = { ["X-Plugin-Token"] = Auth.getPluginToken() }
            })
            if not resp then
                error("proxy request failed: " .. tostring(Auth.getLastError()))
            end
            if not resp.Success then
                error("proxy returned " .. tostring(resp.StatusCode) .. " " .. tostring(resp.StatusMessage))
            end
            local bodyStr = resp.Body
            if type(bodyStr) ~= "string" or #bodyStr < 8 then
                error("proxy returned empty body")
            end
            local pngBuf = buffer.fromstring(bodyStr)
            local decoded = PngDecoder.decode(pngBuf)
            if not decoded or not decoded.pixels then
                error("PNG decode failed")
            end
            local img = AssetService:CreateEditableImage({ Size = Vector2.new(decoded.width, decoded.height) })
            img:WritePixelsBuffer(Vector2.new(0, 0), Vector2.new(decoded.width, decoded.height), decoded.pixels)
            return img
        end)
        _proxyActive = _proxyActive - 1
        if not ok then
            error(result)
        end
        return result
    end

    -- Tries rbxassetid:// (full size, needs access), then the server's PNG (full size,
    -- any asset), then rbxthumb:// (420 x 420 at most, any asset).
    local function loadImageFromId(id)
        local ok, img = pcall(function()
            return AssetService:CreateEditableImageAsync(Content.fromUri("rbxassetid://" .. id))
        end)
        if ok and img then
            return img
        end
        local errStr = tostring(img or "")
        if not (errStr:find("permission") or errStr:find("forked") or errStr:find("not allowed")) then
            error(errStr)
        end
        local proxyOk, proxyImg = pcall(loadImageViaProxy, id)
        if proxyOk and proxyImg then
            return proxyImg
        end
        Log.warn(
            "Part-Icles: Asset "
                .. id
                .. " proxy path failed ("
                .. tostring(proxyImg)
                .. ")  -  falling back to 420px thumbnail"
        )
        local thumbUri = "rbxthumb://type=Asset&id=" .. id .. "&w=420&h=420"
        local ok3, img3 = pcall(function()
            return AssetService:CreateEditableImageAsync(Content.fromUri(thumbUri))
        end)
        if ok3 and img3 then
            return img3
        end
        error(tostring(img3 or "all load paths failed"))
    end

    local function doDissectFromIDs()
        local cols, rows = getDissectGrid()
        local ids = parseAssetIds(UI.DissectIDBox and UI.DissectIDBox.Text or "")
        if #ids == 0 then
            Log.warn("Part-Icles: No valid asset IDs entered")
            return
        end
        closeDissectDialog()
        for _, id in ipairs(ids) do
            enqueueDissect("Spritesheet_" .. id, cols, rows, function()
                return loadImageFromId(id)
            end)
        end
    end

    -- Uploads the spritesheets first, then dissects each.
    local function doDissectFromDisk()
        local cols, rows = getDissectGrid()
        local okF, files = pcall(function()
            return StudioService:PromptImportFiles({ "png", "jpg", "jpeg", "bmp", "tga" })
        end)
        if not okF or not files or #files == 0 then
            return
        end
        closeDissectDialog()
        for _, file in ipairs(files) do
            local fileName = file.Name:gsub("%..+$", "")
            enqueueDissect(fileName, cols, rows, function()
                return AssetService:CreateEditableImageAsync(Content.fromUri(tostring(file:GetTemporaryId())))
            end)
        end
    end

    if UI.InvToolDissect then
        Connections["InvToolDissect"] = UI.InvToolDissect.Activated:Connect(function()
            if UI.DissectDialog then
                UI.DissectDialog.Visible = true
            end
            if UI.DissectBackdrop then
                UI.DissectBackdrop.Visible = true
            end
            blockGrid()
        end)
    end
    if UI.DissectBtn then
        Connections["DissectBtn"] = UI.DissectBtn.Activated:Connect(doDissectFromIDs)
    end
    if UI.DissectUploadBtn then
        Connections["DissectUpload"] = UI.DissectUploadBtn.Activated:Connect(doDissectFromDisk)
    end
    if UI.DissectClose then
        Connections["DissectClose"] = UI.DissectClose.Activated:Connect(closeDissectDialog)
    end
    if UI.DissectBackdrop then
        Connections["DissectBD"] = UI.DissectBackdrop.Activated:Connect(closeDissectDialog)
    end
    -- Fills the id box with the Texture of the selected objects.
    if UI.DissectFromSelection then
        Connections["DissectFromSel"] = UI.DissectFromSelection.Activated:Connect(function()
            local sel = ctx.Selection:Get()
            local ids = {}
            local seen = {}
            for _, obj in ipairs(sel) do
                local ok, tex = pcall(function()
                    return obj.Texture
                end)
                if ok and tex and typeof(tex) == "string" and tex ~= "" then
                    local id = tex:match("%d+")
                    if id and not seen[id] then
                        seen[id] = true
                        table.insert(ids, id)
                    end
                end
            end
            if #ids > 0 and UI.DissectIDBox then
                UI.DissectIDBox.Text = table.concat(ids, "\n")
            end
        end)
    end
end
