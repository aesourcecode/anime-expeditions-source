--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ConfigPanel  -  small modal popups for a property's advanced settings.
      openInstancePicker(opts)  picks an Instance from Studio's Selection: title, context, label,
        onSet(inst), onCancel(), allowClear + onClear, excludeItems, validate(picked)
      openAxisLinkPanel(opts)   links the axes of one row (SizeX / SizeY / SizeZ ...)
      openApplyPanel(opts)      the kinds of thing a Container property acts on: title, context,
        kinds ({ { key, label } }), applies ({ [key] = boolean }, missing = true), onSet(applies)
      closeActive(), isOpen()
]]

local Log = require(script.Parent.Parent.Part.Log)

local Selection = game:GetService("Selection")
local UserInputService = game:GetService("UserInputService")

return function(deps)
    local W = deps.W
    local T = deps.T

    local _activePanel = nil

    local function closeActive()
        if _activePanel then
            pcall(function()
                _activePanel:close()
            end)
            _activePanel = nil
        end
    end

    local function openInstancePicker(opts)
        closeActive()

        local screenGui = W.getScreenGui and W.getScreenGui() or deps.screenGui
        if not screenGui then
            Log.warn("[Part-Icles] ConfigPanel: missing ScreenGui  -  cannot open picker")
            return
        end

        local panel = Instance.new("Frame")
        panel.Name = "ConfigPanel_InstancePicker"
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = 0
        -- Tall enough for the title, context line, prompt, instance line and buttons.
        panel.Size = UDim2.new(0, 280, 0, 138)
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

        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Text = opts.title or "Configure"
        title.TextColor3 = T.Gold
        title.Font = T.Font
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 201
        title.Size = UDim2.new(1, -20, 0, 16)
        title.Position = UDim2.new(0, 0, 0, 0)
        title.Parent = panel

        -- Which items this panel edits; it stays while the user changes Studio's
        -- Selection.
        if opts.context and opts.context ~= "" then
            local contextLine = Instance.new("TextLabel")
            contextLine.BackgroundTransparency = 1
            contextLine.Text = "for: " .. opts.context
            contextLine.TextColor3 = T.MutedGold
            contextLine.Font = T.Font
            contextLine.TextSize = 10
            contextLine.TextXAlignment = Enum.TextXAlignment.Left
            contextLine.TextTruncate = Enum.TextTruncate.AtEnd
            contextLine.ZIndex = 201
            contextLine.Size = UDim2.new(1, 0, 0, 14)
            contextLine.Position = UDim2.new(0, 0, 0, 18)
            contextLine.Parent = panel
        end

        local hasContext = opts.context and opts.context ~= ""
        local promptY = hasContext and 40 or 22
        local instanceY = hasContext and 58 or 40

        local prompt = Instance.new("TextLabel")
        prompt.BackgroundTransparency = 1
        prompt.Text = opts.label or "Select an instance:"
        prompt.TextColor3 = T.MutedGold
        prompt.Font = T.Font
        prompt.TextSize = 10
        prompt.TextXAlignment = Enum.TextXAlignment.Left
        prompt.ZIndex = 201
        prompt.Size = UDim2.new(1, 0, 0, 14)
        prompt.Position = UDim2.new(0, 0, 0, promptY)
        prompt.Parent = panel

        local instanceLine = Instance.new("TextLabel")
        instanceLine.BackgroundColor3 = T.BlobBg
        instanceLine.BackgroundTransparency = T.BlobAlpha
        instanceLine.Text = "Instance: <nil>"
        instanceLine.TextColor3 = T.BrightGold
        instanceLine.Font = T.Font
        instanceLine.TextSize = 11
        instanceLine.TextXAlignment = Enum.TextXAlignment.Left
        instanceLine.TextTruncate = Enum.TextTruncate.AtEnd
        instanceLine.ZIndex = 201
        instanceLine.Size = UDim2.new(1, 0, 0, 22)
        instanceLine.Position = UDim2.new(0, 0, 0, instanceY)
        instanceLine.BorderSizePixel = 0
        instanceLine.Parent = panel
        W.addCorner(instanceLine, UDim.new(0, 4))
        W.addPadding(instanceLine, 6, 6, 0, 0)

        local function makeBtn(text, col, x)
            local b = Instance.new("TextButton")
            b.BackgroundColor3 = col
            b.BackgroundTransparency = T.BlobAlpha
            b.Text = text
            b.TextColor3 = T.BrightGold
            b.Font = T.Font
            b.TextSize = 11
            b.Size = UDim2.new(0.5, -3, 0, 22)
            b.Position = UDim2.new(x, x == 0 and 0 or 3, 1, -22)
            b.BorderSizePixel = 0
            b.ZIndex = 201
            b.Parent = panel
            W.addCorner(b, UDim.new(0, 4))
            W.addStroke(b)
            return b
        end
        -- A Clear button with opts.allowClear: it writes nil through opts.onClear.
        local setBtn, clearBtn, cancelBtn
        if opts.allowClear then
            local function makeBtn3(text, col, x)
                local b = Instance.new("TextButton")
                b.BackgroundColor3 = col
                b.BackgroundTransparency = T.BlobAlpha
                b.Text = text
                b.TextColor3 = T.BrightGold
                b.Font = T.Font
                b.TextSize = 11
                b.Size = UDim2.new(1 / 3, -3, 0, 22)
                b.Position = UDim2.new(x, x == 0 and 0 or 3, 1, -22)
                b.BorderSizePixel = 0
                b.ZIndex = 201
                b.Parent = panel
                W.addCorner(b, UDim.new(0, 4))
                W.addStroke(b)
                return b
            end
            setBtn = makeBtn3("Set", T.BlobBg, 0)
            clearBtn = makeBtn3("Clear", T.BlobBg, 1 / 3)
            cancelBtn = makeBtn3("Cancel", T.BlobBg, 2 / 3)
        else
            setBtn = makeBtn("Set", T.BlobBg, 0)
            cancelBtn = makeBtn("Cancel", T.BlobBg, 0.5)
        end

        local _selected = nil
        -- The last pick seen. Clicking Set can move focus to the plugin GUI, and Studio
        -- then reports an empty Selection mid-click.
        local _selectedCache = nil
        -- The items the picker was opened for cannot be their own target.
        local excludeSet = {}
        if opts.excludeItems then
            for _, ex in ipairs(opts.excludeItems) do
                excludeSet[ex] = true
            end
        end
        local function refreshFromSelection()
            local sel = Selection:Get()
            local picked = sel and sel[1] or nil
            if picked and excludeSet[picked] then
                picked = nil
            end
            _selected = picked
            if picked then
                _selectedCache = picked
            end
            instanceLine.Text = _selected and ("Instance: " .. _selected:GetFullName())
                or (_selectedCache and ("Instance: " .. _selectedCache:GetFullName() .. " (cached)"))
                or "Instance: <nil>"
        end
        refreshFromSelection()
        -- In Connections too, so teardown disconnects it if the panel never closes.
        local conn = Selection.SelectionChanged:Connect(refreshFromSelection)
        if deps.Connections then
            deps.Connections["ConfigPanelInstancePicker"] = conn
        end

        -- A 0.2 s poll catches picks that never fire SelectionChanged (deferred signals
        -- can drop them under load). Ends when the panel closes.
        local _alive = true
        task.spawn(function()
            while _alive do
                task.wait(0.2)
                if not _alive then
                    return
                end
                local sel = Selection:Get()
                local picked = sel and sel[1] or nil
                if picked and excludeSet[picked] then
                    picked = nil
                end
                if picked then
                    _selectedCache = picked
                end
            end
        end)

        local function close(commit)
            _alive = false
            if conn then
                conn:Disconnect()
                conn = nil
            end
            panel:Destroy()
            if _activePanel and _activePanel.frame == panel then
                _activePanel = nil
            end
            -- Live Selection first, else the cached pick.
            local commitTarget = _selected or _selectedCache
            if commit and opts.onSet then
                opts.onSet(commitTarget)
            end
            if not commit and opts.onCancel then
                opts.onCancel()
            end
        end

        -- On mouse down, before Studio's focus shift empties Selection (it reads empty by
        -- Activated); anywhere on the panel, not just Set.
        local function snapshotSelectionNow()
            local sel = Selection:Get()
            local picked = sel and sel[1] or nil
            if picked and excludeSet[picked] then
                picked = nil
            end
            if picked then
                _selectedCache = picked
                _selected = picked
                instanceLine.Text = "Instance: " .. picked:GetFullName()
            end
        end
        setBtn.MouseButton1Down:Connect(snapshotSelectionNow)
        panel.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                snapshotSelectionNow()
            end
        end)

        -- opts.validate runs before closing: a rejected pick keeps the panel open and
        -- flashes a hint.
        setBtn.Activated:Connect(function()
            -- Read Selection again: with deferred signals Set can fire before the
            -- SelectionChanged listener.
            refreshFromSelection()
            local target = _selected or _selectedCache
            if not target then
                instanceLine.Text = "No instance selected  -  click one in Studio first"
                instanceLine.TextColor3 = T.Red or Color3.fromRGB(220, 80, 80)
                return
            end
            if opts.validate then
                local okValid, msg = opts.validate(target)
                if not okValid then
                    instanceLine.Text = msg or "Invalid selection  -  pick a different instance"
                    instanceLine.TextColor3 = T.Red or Color3.fromRGB(220, 80, 80)
                    return
                end
            end
            _selected = target
            close(true)
        end)
        cancelBtn.Activated:Connect(function()
            close(false)
        end)
        if clearBtn then
            clearBtn.Activated:Connect(function()
                if conn then
                    conn:Disconnect()
                    conn = nil
                end
                panel:Destroy()
                if _activePanel and _activePanel.frame == panel then
                    _activePanel = nil
                end
                if opts.onClear then
                    opts.onClear()
                end
            end)
        end

        _activePanel = {
            frame = panel,
            close = function()
                close(false)
            end
        }
        return _activePanel
    end

    -- opts.axes: full keys ({"SizeX","SizeY","SizeZ"}). opts.current and the linkMap
    -- given to onSet: { [axisKey] = primaryKey or nil }.
    local function openAxisLinkPanel(opts)
        closeActive()
        local screenGui = W.getScreenGui and W.getScreenGui() or deps.screenGui
        if not screenGui then
            Log.warn("[Part-Icles] ConfigPanel: missing ScreenGui")
            return
        end
        local axes = opts.axes or {}
        if #axes == 0 then
            return
        end

        local panel = Instance.new("Frame")
        panel.Name = "ConfigPanel_AxisLink"
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = 0
        panel.Size = UDim2.new(0, 280, 0, 158)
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

        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Text = opts.title or "Link axes"
        title.TextColor3 = T.Gold
        title.Font = T.Font
        title.TextSize = 12
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.ZIndex = 201
        title.Size = UDim2.new(1, 0, 0, 16)
        title.Position = UDim2.new(0, 0, 0, 0)
        title.Parent = panel

        if opts.context and opts.context ~= "" then
            local ctxLine = Instance.new("TextLabel")
            ctxLine.BackgroundTransparency = 1
            ctxLine.Text = "for: " .. opts.context
            ctxLine.TextColor3 = T.MutedGold
            ctxLine.Font = T.Font
            ctxLine.TextSize = 10
            ctxLine.TextXAlignment = Enum.TextXAlignment.Left
            ctxLine.TextTruncate = Enum.TextTruncate.AtEnd
            ctxLine.ZIndex = 201
            ctxLine.Size = UDim2.new(1, 0, 0, 14)
            ctxLine.Position = UDim2.new(0, 0, 0, 18)
            ctxLine.Parent = panel
        end

        local axisSet = {}
        for _, a in ipairs(axes) do
            axisSet[a] = true
        end
        -- Drops self-links and links outside this row's axes, so bad stored values do not
        -- round-trip.
        local linkMap = {}
        for _, a in ipairs(axes) do
            local v = opts.current and opts.current[a] or nil
            if v == a or (v ~= nil and not axisSet[v]) then
                v = nil
            end
            linkMap[a] = v
        end
        local primary
        for _, a in ipairs(axes) do
            if linkMap[a] == nil then
                local hasFollower = false
                for _, b in ipairs(axes) do
                    if b ~= a and linkMap[b] == a then
                        hasFollower = true
                        break
                    end
                end
                if hasFollower then
                    primary = a
                    break
                end
            end
        end
        if not primary then
            primary = axes[1]
        end
        if linkMap[primary] then
            linkMap[primary] = nil
        end

        local prompt = Instance.new("TextLabel")
        prompt.BackgroundTransparency = 1
        prompt.Text = "Primary axis (others can link to it):"
        prompt.TextColor3 = T.MutedGold
        prompt.Font = T.Font
        prompt.TextSize = 10
        prompt.TextXAlignment = Enum.TextXAlignment.Left
        prompt.ZIndex = 201
        prompt.Size = UDim2.new(1, 0, 0, 14)
        prompt.Position = UDim2.new(0, 0, 0, 38)
        prompt.Parent = panel

        local pillW = math.floor((280 - 16 - (#axes - 1) * 4) / #axes)
        local pills = {}
        -- Button -> axisKey: an Instance takes no custom fields.
        local pillAxes = {}
        -- onSet writes only the axes touched, so a mixed selection keeps the rest.
        local dirtyAxes = {}
        local function refreshPills()
            for _, p in ipairs(pills) do
                local axisKey = pillAxes[p]
                if axisKey == primary then
                    p.BackgroundColor3 = T.BrightGold
                    p.BackgroundTransparency = 0
                    p.TextColor3 = T.PanelBg
                    p.Text = axisKey .. " *"
                elseif linkMap[axisKey] == primary then
                    p.BackgroundColor3 = T.BlobBg
                    p.BackgroundTransparency = T.BlobAlpha
                    p.TextColor3 = T.BrightGold
                    p.Text = axisKey .. " ->"
                else
                    p.BackgroundColor3 = T.BlobBg
                    p.BackgroundTransparency = T.BlobAlpha
                    p.TextColor3 = T.MutedGold
                    p.Text = axisKey
                end
            end
        end
        for i, axisKey in ipairs(axes) do
            local b = Instance.new("TextButton")
            b.Name = axisKey .. "Pill"
            b.Font = T.Font
            b.TextSize = 11
            b.BorderSizePixel = 0
            b.ZIndex = 201
            b.Size = UDim2.new(0, pillW, 0, 22)
            b.Position = UDim2.new(0, (i - 1) * (pillW + 4), 0, 56)
            b.Parent = panel
            W.addCorner(b, UDim.new(0, 4))
            W.addStroke(b)
            pillAxes[b] = axisKey
            pills[#pills + 1] = b
            -- Shift-click makes the axis the primary (followers re-anchor); a plain click
            -- toggles its link.
            b.InputBegan:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                    return
                end
                local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
                    or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
                if shift then
                    primary = axisKey
                    linkMap[axisKey] = nil
                    for _, other in ipairs(axes) do
                        if other ~= primary and linkMap[other] ~= nil then
                            linkMap[other] = primary
                        end
                        dirtyAxes[other] = true
                    end
                elseif axisKey ~= primary then
                    if linkMap[axisKey] == primary then
                        linkMap[axisKey] = nil
                    else
                        linkMap[axisKey] = primary
                    end
                    dirtyAxes[axisKey] = true
                end
                refreshPills()
            end)
        end
        refreshPills()

        local primaryHint = Instance.new("TextLabel")
        primaryHint.BackgroundTransparency = 1
        primaryHint.Text = "(shift-click an axis to make it primary)"
        primaryHint.TextColor3 = T.DarkGold
        primaryHint.Font = T.Font
        primaryHint.TextSize = 9
        primaryHint.TextXAlignment = Enum.TextXAlignment.Left
        primaryHint.ZIndex = 201
        primaryHint.Size = UDim2.new(1, 0, 0, 12)
        primaryHint.Position = UDim2.new(0, 0, 0, 84)
        primaryHint.Parent = panel

        local function makeBtn(text, x)
            local b = Instance.new("TextButton")
            b.BackgroundColor3 = T.BlobBg
            b.BackgroundTransparency = T.BlobAlpha
            b.Text = text
            b.TextColor3 = T.BrightGold
            b.Font = T.Font
            b.TextSize = 11
            b.Size = UDim2.new(0.5, -3, 0, 22)
            b.Position = UDim2.new(x, x == 0 and 0 or 3, 1, -22)
            b.BorderSizePixel = 0
            b.ZIndex = 201
            b.Parent = panel
            W.addCorner(b, UDim.new(0, 4))
            W.addStroke(b)
            return b
        end
        local setBtn = makeBtn("Set", 0)
        local cancelBtn = makeBtn("Cancel", 0.5)

        local function close(commit)
            panel:Destroy()
            if _activePanel and _activePanel.frame == panel then
                _activePanel = nil
            end
            if commit and opts.onSet then
                opts.onSet(linkMap, dirtyAxes)
            end
            if not commit and opts.onCancel then
                opts.onCancel()
            end
        end
        setBtn.Activated:Connect(function()
            close(true)
        end)
        cancelBtn.Activated:Connect(function()
            close(false)
        end)
        _activePanel = {
            frame = panel,
            close = function()
                close(false)
            end
        }
        return _activePanel
    end

    -- One pill per kind: lit = the property acts on that kind. A click flips it.
    local function openApplyPanel(opts)
        closeActive()
        local screenGui = W.getScreenGui and W.getScreenGui() or deps.screenGui
        if not screenGui then
            Log.warn("[Part-Icles] ConfigPanel: missing ScreenGui")
            return
        end
        local kinds = opts.kinds or {}
        if #kinds == 0 then
            return
        end

        local PANEL_WIDTH = 280
        local PILL_HEIGHT = 22
        local MOST_PER_ROW = 4
        local pillGap = 4
        -- More kinds than fit one row are split evenly over two.
        local perRow = #kinds
        if perRow > MOST_PER_ROW then
            perRow = math.ceil(#kinds / 2)
        end
        local pillRows = math.ceil(#kinds / perRow)
        local panel = Instance.new("Frame")
        panel.Name = "ConfigPanel_ApplyTo"
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = 0
        panel.Size = UDim2.new(0, PANEL_WIDTH, 0, 122 + (pillRows - 1) * (PILL_HEIGHT + pillGap))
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

        local function makeLine(text, color, textSize, top, height)
            local line = Instance.new("TextLabel")
            line.BackgroundTransparency = 1
            line.Text = text
            line.TextColor3 = color
            line.Font = T.Font
            line.TextSize = textSize
            line.TextXAlignment = Enum.TextXAlignment.Left
            line.TextTruncate = Enum.TextTruncate.AtEnd
            line.ZIndex = 201
            line.Size = UDim2.new(1, 0, 0, height)
            line.Position = UDim2.new(0, 0, 0, top)
            line.Parent = panel
            return line
        end
        makeLine(opts.title or "Apply to", T.Gold, 12, 0, 16)
        makeLine("for: " .. tostring(opts.context or ""), T.MutedGold, 10, 18, 14)
        makeLine("Lit = this property acts on it. Click to switch.", T.DarkGold, 9, 36, 12)

        local applies = {}
        for _, kind in ipairs(kinds) do
            applies[kind.key] = not (opts.applies and opts.applies[kind.key] == false)
        end

        local pillWidth = math.floor((PANEL_WIDTH - 16 - (perRow - 1) * pillGap) / perRow)
        for index, kind in ipairs(kinds) do
            local column = (index - 1) % perRow
            local row = math.floor((index - 1) / perRow)
            local pill = Instance.new("TextButton")
            pill.Name = kind.key .. "Pill"
            pill.Font = T.Font
            pill.TextSize = 11
            pill.Text = kind.label
            pill.BorderSizePixel = 0
            pill.ZIndex = 201
            pill.Size = UDim2.new(0, pillWidth, 0, PILL_HEIGHT)
            pill.Position = UDim2.new(0, column * (pillWidth + pillGap), 0, 54 + row * (PILL_HEIGHT + pillGap))
            pill.Parent = panel
            W.addCorner(pill, UDim.new(0, 4))
            W.addStroke(pill)
            local function paint()
                if applies[kind.key] then
                    pill.BackgroundColor3 = T.BrightGold
                    pill.BackgroundTransparency = 0
                    pill.TextColor3 = T.PanelBg
                else
                    pill.BackgroundColor3 = T.BlobBg
                    pill.BackgroundTransparency = T.BlobAlpha
                    pill.TextColor3 = T.MutedGold
                end
            end
            paint()
            pill.Activated:Connect(function()
                applies[kind.key] = not applies[kind.key]
                paint()
            end)
        end

        local function makeButton(text, scaleX)
            local button = Instance.new("TextButton")
            button.BackgroundColor3 = T.BlobBg
            button.BackgroundTransparency = T.BlobAlpha
            button.Text = text
            button.TextColor3 = T.BrightGold
            button.Font = T.Font
            button.TextSize = 11
            button.Size = UDim2.new(0.5, -3, 0, 22)
            button.Position = UDim2.new(scaleX, scaleX == 0 and 0 or 3, 1, -22)
            button.BorderSizePixel = 0
            button.ZIndex = 201
            button.Parent = panel
            W.addCorner(button, UDim.new(0, 4))
            W.addStroke(button)
            return button
        end
        local setButton = makeButton("Set", 0)
        local cancelButton = makeButton("Cancel", 0.5)

        local function close(commit)
            panel:Destroy()
            if _activePanel and _activePanel.frame == panel then
                _activePanel = nil
            end
            if commit and opts.onSet then
                opts.onSet(applies)
            end
            if not commit and opts.onCancel then
                opts.onCancel()
            end
        end
        setButton.Activated:Connect(function()
            close(true)
        end)
        cancelButton.Activated:Connect(function()
            close(false)
        end)
        _activePanel = {
            frame = panel,
            close = function()
                close(false)
            end
        }
        return _activePanel
    end

    -- init.server.lua's SelectionChanged hook skips handleSelection while this is true:
    -- the picker reads Selection for its target while the Properties panel stays on the
    -- items being configured.
    local function isOpen()
        return _activePanel ~= nil
    end

    return {
        openInstancePicker = openInstancePicker,
        openAxisLinkPanel = openAxisLinkPanel,
        openApplyPanel = openApplyPanel,
        closeActive = closeActive,
        isOpen = isOpen
    }
end
