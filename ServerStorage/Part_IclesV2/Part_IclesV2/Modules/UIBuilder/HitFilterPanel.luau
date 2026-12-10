--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    HitFilterPanel  -  modal for the type-level Hit Filter row (Modules/Part/HitFilter): a Collision
    Group dropdown (RaycastParams.CollisionGroup: PhysicsService's registered groups and "(none)") and
    an Exclude List (FilterDescendantsInstances: each Instance and its descendants).
    OnHit, Rocks, Lightning Seek and a Reactor's pieces read the same filter. Writes go to EVERY item
    in opts.items, one undo step per open-close. Add uses ConfigPanel.openInstancePicker.
    Returns { open(opts), close(), isOpen() }; opts = { items = {...}, onClose = function? }
]]

local Log = require(script.Parent.Parent.Part.Log)

local PhysicsService = game:GetService("PhysicsService")

return function(deps)
    local W = deps.W
    local T = deps.T
    local ConfigPanel = deps.ConfigPanel
    local EventsSchema = deps.EventsSchema
    local HitFilter = deps.HitFilter
    local ChangeHistoryService = deps.ChangeHistoryService

    local _activePanel = nil
    -- True while a session collects writes: closeActive sets the closing waypoint only
    -- then.
    local _sessionActive = false
    -- Fired when a session closes, so the Events panel's Hit Filter label refreshes.
    local _onCloseCallback = nil

    local function closeActive()
        local fireCallback = _sessionActive and _onCloseCallback
        if _sessionActive then
            ChangeHistoryService:SetWaypoint("Part-Icles: Hit Filter")
            _sessionActive = false
        end
        _onCloseCallback = nil
        if _activePanel then
            pcall(function()
                _activePanel:Destroy()
            end)
            _activePanel = nil
        end
        if fireCallback then
            pcall(fireCallback)
        end
    end

    -- Registered group names with "(none)" prepended. PhysicsService returns {{id, name,
    -- mask}, ...}.
    local function collectGroupNames()
        local out = { "(none)" }
        local ok, groups = pcall(function()
            return PhysicsService:GetRegisteredCollisionGroups()
        end)
        if ok and type(groups) == "table" then
            for _, g in ipairs(groups) do
                if type(g) == "table" and type(g.name) == "string" then
                    table.insert(out, g.name)
                end
            end
        end
        return out
    end

    -- Union of every selected item's excludes, deduped.
    local function gatherExcludes(items)
        local seen = {}
        local list = {}
        for _, item in ipairs(items) do
            local _, excludes = HitFilter.read(item)
            for _, inst in ipairs(excludes) do
                if not seen[inst] then
                    seen[inst] = true
                    table.insert(list, inst)
                end
            end
        end
        return list
    end

    -- Mutators run inside an open modal session; the open/close waypoints bracket them
    -- into one undo step.
    local function addExcludeToAll(items, inst)
        for _, item in ipairs(items) do
            HitFilter.addExclude(item, inst)
        end
    end

    local function removeExcludeFromAll(items, inst)
        for _, item in ipairs(items) do
            HitFilter.removeExclude(item, inst)
        end
    end

    local function setGroupOnAll(items, groupName)
        local value = (groupName == "(none)") and "" or groupName
        for _, item in ipairs(items) do
            HitFilter.setGroup(item, value)
        end
    end

    -- nil = mixed, "" = none, else the shared group name.
    local function commonGroup(items)
        local first, set = nil, false
        for _, item in ipairs(items) do
            local v = HitFilter.read(item)
            if not set then
                first = v
                set = true
            elseif v ~= first then
                return nil
            end
        end
        return first
    end

    local function open(opts)
        closeActive()
        if not opts or not opts.items or #opts.items == 0 then
            return
        end

        -- Only raycasting types carry a filter: say so rather than open a dead modal.
        local originalCount = #opts.items
        local filteredItems = {}
        for _, item in ipairs(opts.items) do
            if EventsSchema.isValidForItem(item, "OnHit") or HitFilter.appliesWithoutEvents(item) then
                table.insert(filteredItems, item)
            end
        end
        if #filteredItems == 0 then
            Log.print(
                "[Part-Icles] Hit Filter not applicable to this selection  -  Beam / PointLight / Trail / screens do not raycast."
            )
            return
        end
        opts.items = filteredItems

        local screenGui = W.getScreenGui and W.getScreenGui() or deps.screenGui
        if not screenGui then
            return
        end

        -- Before any UI: writes up to closeActive's waypoint make one undo step.
        ChangeHistoryService:SetWaypoint("Part-Icles: Before Hit Filter")
        _sessionActive = true
        _onCloseCallback = opts.onClose
        -- Per-event filters move to the type level in the same undo step.
        for _, item in ipairs(filteredItems) do
            HitFilter.migrateFromEvent(item)
        end

        local panel = Instance.new("Frame")
        panel.Name = "HitFilterPanel"
        panel.BackgroundColor3 = T.PanelBg
        -- See-through as the settings panel, so the background image
        -- (attachPanelBackground) shows.
        panel.BackgroundTransparency = T.PanelAlpha
        panel.Size = UDim2.new(0, 320, 0, 280)
        panel.AnchorPoint = Vector2.new(0.5, 0.5)
        panel.Position = UDim2.new(0.5, 0, 0.5, 0)
        panel.BorderSizePixel = 0
        panel.ZIndex = 200
        panel.Active = true
        panel:SetAttribute("_opaquePanel", true)
        panel:SetAttribute("_noSnap", true)
        panel.Parent = screenGui
        W.addCorner(panel)
        W.addStroke(panel)
        W.addPadding(panel, 8, 8, 8, 8)
        W.attachPanelBackground(panel)
        _activePanel = panel

        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Text = "Hit Filter"
        title.TextColor3 = T.Gold
        title.Font = T.Font
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 201
        title.Size = UDim2.new(1, -20, 0, 16)
        title.Position = UDim2.new(0, 0, 0, 0)
        title.Parent = panel

        -- Covers the title bar but the close X: ZIndex 201 is above the image overlay,
        -- below the close (202).
        local dragHandle = Instance.new("TextButton")
        dragHandle.Name = "DragHandle"
        dragHandle.BackgroundTransparency = 1
        dragHandle.Text = ""
        dragHandle.Size = UDim2.new(1, -20, 0, 16)
        dragHandle.Position = UDim2.new(0, 0, 0, 0)
        dragHandle.ZIndex = 201
        dragHandle.Parent = panel
        W.makeDraggable(panel, dragHandle)

        local closeBtn = Instance.new("TextButton")
        closeBtn.BackgroundTransparency = 1
        closeBtn.Text = "X"
        closeBtn.TextColor3 = T.DarkGold
        closeBtn.Font = T.Font
        closeBtn.TextSize = 12
        closeBtn.Size = UDim2.new(0, 16, 0, 16)
        closeBtn.Position = UDim2.new(1, -16, 0, 0)
        closeBtn.ZIndex = 202
        closeBtn.Parent = panel

        -- "Applies to N of M" notice when the selection includes items without a filter.
        if #filteredItems < originalCount then
            local notice = Instance.new("TextLabel")
            notice.BackgroundTransparency = 1
            notice.Text = ("Filter applies to %d of %d selected items"):format(#filteredItems, originalCount)
            notice.TextColor3 = T.MutedGold
            notice.Font = T.Font
            notice.TextSize = 9
            notice.TextXAlignment = Enum.TextXAlignment.Left
            notice.TextTruncate = Enum.TextTruncate.AtEnd
            notice.ZIndex = 201
            notice.Size = UDim2.new(1, 0, 0, 12)
            notice.Position = UDim2.new(0, 0, 0, 18)
            notice.Parent = panel
        end

        local cgLbl = Instance.new("TextLabel")
        cgLbl.BackgroundTransparency = 1
        cgLbl.Text = "Collision Group"
        cgLbl.TextColor3 = T.MutedGold
        cgLbl.Font = T.Font
        cgLbl.TextSize = 10
        cgLbl.TextXAlignment = Enum.TextXAlignment.Left
        cgLbl.ZIndex = 201
        cgLbl.Size = UDim2.new(0, 100, 0, 22)
        cgLbl.Position = UDim2.new(0, 0, 0, 22)
        cgLbl.Parent = panel

        local cgWrap = Instance.new("Frame")
        cgWrap.BackgroundTransparency = 1
        cgWrap.Size = UDim2.new(1, -104, 0, 22)
        cgWrap.Position = UDim2.new(0, 104, 0, 22)
        cgWrap.ZIndex = 201
        cgWrap.Parent = panel

        local groupNames = collectGroupNames()
        local currentGroup = commonGroup(opts.items)
        local defaultText
        if currentGroup == nil then
            defaultText = "~"
        elseif currentGroup == "" then
            defaultText = "(none)"
        else
            defaultText = currentGroup
        end
        local cgLblWidget, cgFrame, cgSetOnChanged = W.makeDropdown("CGroup", cgWrap, groupNames, defaultText)
        cgFrame.Size = UDim2.new(1, 0, 1, 0)
        cgFrame.Position = UDim2.new(0, 0, 0, 0)
        -- Mixed selection shows "~" over the dropdown's options[1] default.
        if currentGroup == nil then
            cgLblWidget.Text = "~"
        end
        cgSetOnChanged(function(picked)
            setGroupOnAll(opts.items, picked)
        end)

        local exHdr = Instance.new("TextLabel")
        exHdr.BackgroundTransparency = 1
        exHdr.Text = "Exclude List (ignores instance + descendants)"
        exHdr.TextColor3 = T.MutedGold
        exHdr.Font = T.Font
        exHdr.TextSize = 10
        exHdr.TextXAlignment = Enum.TextXAlignment.Left
        exHdr.ZIndex = 201
        exHdr.Size = UDim2.new(1, 0, 0, 16)
        exHdr.Position = UDim2.new(0, 0, 0, 52)
        exHdr.Parent = panel

        local scroll = Instance.new("ScrollingFrame")
        scroll.BackgroundColor3 = T.BlobBg
        scroll.BackgroundTransparency = T.BlobAlpha
        scroll.BorderSizePixel = 0
        scroll.Size = UDim2.new(1, 0, 0, 160)
        scroll.Position = UDim2.new(0, 0, 0, 70)
        scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
        scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
        scroll.ScrollBarThickness = 6
        scroll.ZIndex = 201
        scroll.Parent = panel
        W.addCorner(scroll, UDim.new(0, 4))
        W.addPadding(scroll, 4, 4, 4, 4)
        local listLayout = Instance.new("UIListLayout")
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 2)
        listLayout.Parent = scroll

        local function renderList()
            for _, child in ipairs(scroll:GetChildren()) do
                if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
                    child:Destroy()
                end
            end
            local excludes = gatherExcludes(opts.items)
            if #excludes == 0 then
                local empty = Instance.new("TextLabel")
                empty.BackgroundTransparency = 1
                empty.Text = "(no excludes)"
                empty.TextColor3 = T.DarkGold
                empty.Font = T.Font
                empty.TextSize = 10
                empty.TextXAlignment = Enum.TextXAlignment.Left
                empty.Size = UDim2.new(1, 0, 0, 18)
                empty.LayoutOrder = 0
                empty.ZIndex = 202
                empty.Parent = scroll
                return
            end
            for i, inst in ipairs(excludes) do
                local row = Instance.new("Frame")
                row.BackgroundTransparency = 1
                row.Size = UDim2.new(1, 0, 0, 18)
                row.LayoutOrder = i
                row.ZIndex = 202
                row.Parent = scroll

                local pathLbl = Instance.new("TextLabel")
                pathLbl.BackgroundTransparency = 1
                pathLbl.Text = inst:GetFullName()
                pathLbl.TextColor3 = T.BrightGold
                pathLbl.Font = T.Font
                pathLbl.TextSize = 10
                pathLbl.TextXAlignment = Enum.TextXAlignment.Left
                pathLbl.TextTruncate = Enum.TextTruncate.AtEnd
                pathLbl.Size = UDim2.new(1, -24, 1, 0)
                pathLbl.Position = UDim2.new(0, 0, 0, 0)
                pathLbl.ZIndex = 203
                pathLbl.Parent = row

                local rmBtn = Instance.new("TextButton")
                rmBtn.BackgroundColor3 = T.BlobBg
                rmBtn.BackgroundTransparency = T.BlobAlpha
                rmBtn.Text = "X"
                rmBtn.TextColor3 = T.MutedGold
                rmBtn.Font = T.Font
                rmBtn.TextSize = 10
                rmBtn.Size = UDim2.new(0, 20, 1, 0)
                rmBtn.Position = UDim2.new(1, -20, 0, 0)
                rmBtn.BorderSizePixel = 0
                rmBtn.ZIndex = 203
                rmBtn.Parent = row
                W.addCorner(rmBtn, UDim.new(0, 3))
                rmBtn.Activated:Connect(function()
                    removeExcludeFromAll(opts.items, inst)
                    renderList()
                end)
            end
        end
        renderList()

        local addBtn = W.makeButton("AddExclude", panel, "+ Add Exclude", UDim2.new(1, 0, 0, 22), T.Gold)
        addBtn.Position = UDim2.new(0, 0, 1, -22)
        addBtn.ZIndex = 201
        addBtn.Activated:Connect(function()
            if not ConfigPanel or not ConfigPanel.openInstancePicker then
                return
            end
            ConfigPanel.openInstancePicker({
                title = "Add Exclude",
                label = "Pick an Instance the hit raycasts should ignore",
                context = (#opts.items == 1) and opts.items[1]:GetFullName() or (#opts.items .. " items"),
                excludeItems = opts.items,
                onSet = function(picked)
                    if picked then
                        addExcludeToAll(opts.items, picked)
                        renderList()
                    end
                end
            })
        end)

        closeBtn.Activated:Connect(function()
            closeActive()
        end)
    end

    local function close()
        closeActive()
    end

    local function isOpen()
        return _activePanel ~= nil
    end

    return {
        open = open,
        close = close,
        isOpen = isOpen
    }
end
