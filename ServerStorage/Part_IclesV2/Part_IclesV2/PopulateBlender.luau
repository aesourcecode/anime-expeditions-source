--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PopulateBlender: the Blender's state list (the GraphBlender folder of a Beam or Trail).
    (ctx, Populate) -> sets Populate.populateBlender(beams, opts) and Populate.populateTrailBlender(trails).
]]

local ClipSlots = require(script.Parent.Modules.ClipSlots)

return function(ctx, Populate)
    local UI = ctx.UI
    local UIBuilder = ctx.UIBuilder
    local ChangeHistoryService = ctx.ChangeHistoryService
    local util = ctx.util
    local populateGraphInput = util.populateGraphInput
    local populateColorInput = util.populateColorInput
    local parseRGB = util.parseRGB
    local color3ToRGB = util.color3ToRGB

    Populate.populateBlender = function(beams, opts)
        opts = opts or {}
        local includeWidth = opts.includeWidth == true
        local stateList = opts.stateListRef or (UI and UI.BlenderStateList)
        if not UI or not stateList then
            return
        end
        -- The swatches the hue preview refreshes: a Beam fill starts the list, a Trail
        -- fill adds to it.
        if not opts.appendColorRefs or UI._blenderColorRefs == nil then
            UI._blenderColorRefs = {}
        end
        for _, child in ipairs(stateList:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end
        if not beams then
            return
        end
        if type(beams) ~= "table" or beams.Name then
            beams = { beams }
        end
        if #beams == 0 then
            return
        end
        local beam = beams[1]
        -- The Clipboard and Shifter list as many states as the selection has (ClipSlots).
        if ctx.refreshClipShifterSlots then
            ctx.refreshClipShifterSlots()
        end
        local gb = beam:FindFirstChild("GraphBlender")
        if not gb then
            return
        end
        -- Every selected item's state config of that name.
        local function forAllConfigs(cfgName, fn)
            for _, b in ipairs(beams) do
                local g = b:FindFirstChild("GraphBlender")
                if not g then
                    continue
                end
                local c = g:FindFirstChild(cfgName)
                if c then
                    fn(c)
                end
            end
        end
        -- In the order the Clipboard lists them too (ClipSlots): its State 3 is this
        -- box's State 3.
        local states = {}
        for _, child in ipairs(ClipSlots.statesOf(beam)) do
            table.insert(states, {
                config = child,
                time = child:GetAttribute("Time") or 0,
                index = tonumber(child.Name) or 0
            })
        end

        local T = UIBuilder.Theme
        -- addStroke registers strokes for theme refresh.
        local Widgets = require(script.Parent.Modules.UIBuilder.Widgets)
        local addCorner = Widgets.addCorner
        local addStroke = Widgets.addStroke
        local addList = function(p, pad)
            local l = Instance.new("UIListLayout")
            l.Padding = UDim.new(0, pad or 3)
            l.SortOrder = Enum.SortOrder.LayoutOrder
            l.Parent = p
        end
        local addPad = function(p, l, r, t, b)
            local pd = Instance.new("UIPadding")
            pd.PaddingLeft = UDim.new(0, l)
            pd.PaddingRight = UDim.new(0, r)
            pd.PaddingTop = UDim.new(0, t)
            pd.PaddingBottom = UDim.new(0, b)
            pd.Parent = p
        end
        local LABEL_W = 78
        local CONTENT_OFF = 82
        local ROW_H = 22

        local function buildGraphRow(parent, labelText, order)
            local rowFrame = Instance.new("Frame")
            rowFrame.Name = labelText:gsub("%s+", "") .. "Row"
            rowFrame.BackgroundTransparency = 1
            rowFrame.Size = UDim2.new(1, 0, 0, ROW_H)
            rowFrame.LayoutOrder = order
            rowFrame.Parent = parent
            local lb = Instance.new("Frame")
            lb.Name = "LabelBlob"
            lb.BackgroundColor3 = T.BlobBg
            lb.BackgroundTransparency = T.BlobAlpha
            lb.BorderSizePixel = 0
            lb.Size = UDim2.new(0, LABEL_W, 1, 0)
            lb.Parent = rowFrame
            addCorner(lb)
            addStroke(lb)
            local ll = Instance.new("TextLabel")
            ll.BackgroundTransparency = 1
            ll.Text = labelText
            ll.TextColor3 = T.MutedGold
            ll.Font = T.Font
            ll.TextSize = 10
            ll.TextXAlignment = Enum.TextXAlignment.Left
            ll.Size = UDim2.new(1, -6, 1, 0)
            ll.Position = UDim2.new(0, 4, 0, 0)
            ll.Parent = lb
            local blob = Instance.new("Frame")
            blob.Name = "GraphBlob"
            blob.BackgroundColor3 = T.BlobBg
            blob.BackgroundTransparency = T.BlobAlpha
            blob.BorderSizePixel = 0
            blob.Size = UDim2.new(1, -CONTENT_OFF, 1, 0)
            blob.Position = UDim2.new(0, CONTENT_OFF, 0, 0)
            blob.Parent = rowFrame
            addCorner(blob)
            addStroke(blob)
            local tb = Instance.new("TextBox")
            tb.Name = "Input"
            tb.BackgroundTransparency = 1
            tb.Text = "0"
            tb.TextColor3 = T.BrightGold
            tb.PlaceholderColor3 = T.DarkGold
            tb.Font = T.Font
            tb.TextSize = 11
            tb.TextXAlignment = Enum.TextXAlignment.Left
            tb.ClearTextOnFocus = false
            -- The "more" button leads, as in Widgets.makeGraphRow.
            tb.Size = UDim2.new(1, -22, 1, 0)
            tb.Position = UDim2.new(0, 18, 0, 0)
            tb.BorderSizePixel = 0
            tb.Parent = blob
            local dotsBtn = Instance.new("TextButton")
            dotsBtn.Name = "DotsBtn"
            dotsBtn.BackgroundTransparency = 1
            dotsBtn.Text = "\u{22EF}"
            dotsBtn.TextColor3 = T.DarkGold
            dotsBtn.TextTransparency = 0.3
            dotsBtn.Font = T.Font
            dotsBtn.TextSize = 14
            dotsBtn.Size = UDim2.new(0, 18, 1, 0)
            dotsBtn.Position = UDim2.new(0, 0, 0, 0)
            dotsBtn.ZIndex = 3
            dotsBtn.Parent = blob
            return { input = tb, dotsBtn = dotsBtn, frame = blob }
        end

        local function buildColorRow(parent, labelText, order)
            local rowFrame = Instance.new("Frame")
            rowFrame.Name = labelText:gsub("%s+", "") .. "Row"
            rowFrame.BackgroundTransparency = 1
            rowFrame.Size = UDim2.new(1, 0, 0, ROW_H)
            rowFrame.LayoutOrder = order
            rowFrame.Parent = parent
            local lb = Instance.new("Frame")
            lb.Name = "LabelBlob"
            lb.BackgroundColor3 = T.BlobBg
            lb.BackgroundTransparency = T.BlobAlpha
            lb.BorderSizePixel = 0
            lb.Size = UDim2.new(0, LABEL_W, 1, 0)
            lb.Parent = rowFrame
            addCorner(lb)
            addStroke(lb)
            local ll = Instance.new("TextLabel")
            ll.BackgroundTransparency = 1
            ll.Text = labelText
            ll.TextColor3 = T.MutedGold
            ll.Font = T.Font
            ll.TextSize = 10
            ll.TextXAlignment = Enum.TextXAlignment.Left
            ll.Size = UDim2.new(1, -6, 1, 0)
            ll.Position = UDim2.new(0, 4, 0, 0)
            ll.Parent = lb
            local blob = Instance.new("Frame")
            blob.Name = "ColorBlob"
            blob.BackgroundColor3 = T.BlobBg
            blob.BackgroundTransparency = T.BlobAlpha
            blob.BorderSizePixel = 0
            blob.Size = UDim2.new(1, -CONTENT_OFF, 1, 0)
            blob.Position = UDim2.new(0, CONTENT_OFF, 0, 0)
            blob.Parent = rowFrame
            addCorner(blob)
            addStroke(blob)
            local swatch = Instance.new("Frame")
            swatch.Name = "Swatch"
            swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            swatch.BorderSizePixel = 0
            swatch.Size = UDim2.new(0, 14, 0, 14)
            swatch.Position = UDim2.new(0, 4, 0.5, -7)
            swatch.ZIndex = 2
            swatch.Parent = blob
            addCorner(swatch, UDim.new(0, 3))
            -- A user colour: the theme's recolouring pass leaves it alone.
            swatch:SetAttribute("_noColorRemap", true)
            local swatchBtn = Instance.new("TextButton")
            swatchBtn.Name = "SwatchBtn"
            swatchBtn.BackgroundTransparency = 1
            swatchBtn.Text = ""
            swatchBtn.Size = UDim2.new(0, 14, 0, 14)
            swatchBtn.Position = UDim2.new(0, 4, 0.5, -7)
            swatchBtn.ZIndex = 3
            swatchBtn.Parent = blob
            local tb = Instance.new("TextBox")
            tb.Name = "Input"
            tb.BackgroundTransparency = 1
            tb.Text = "255, 255, 255"
            tb.TextColor3 = T.BrightGold
            tb.PlaceholderColor3 = T.DarkGold
            tb.Font = T.Font
            tb.TextSize = 11
            tb.TextXAlignment = Enum.TextXAlignment.Left
            tb.ClearTextOnFocus = false
            tb.Size = UDim2.new(1, -40, 1, 0)
            tb.Position = UDim2.new(0, 22, 0, 0)
            tb.BorderSizePixel = 0
            tb.Parent = blob
            local dotsBtn = Instance.new("TextButton")
            dotsBtn.Name = "DotsBtn"
            dotsBtn.BackgroundTransparency = 1
            dotsBtn.Text = "\u{22EF}"
            dotsBtn.TextColor3 = T.DarkGold
            dotsBtn.TextTransparency = 0.3
            dotsBtn.Font = T.Font
            dotsBtn.TextSize = 14
            dotsBtn.Size = UDim2.new(0, 18, 1, 0)
            dotsBtn.Position = UDim2.new(1, -18, 0, 0)
            dotsBtn.ZIndex = 3
            dotsBtn.Parent = blob
            return { swatch = swatch, swatchBtn = swatchBtn, input = tb, dotsBtn = dotsBtn, frame = blob }
        end

        -- Edits reach states by name: when the selected items' states differ, only the
        -- first item is edited and a banner says to select one item to edit the others.
        local hasMismatch = false
        if #beams > 1 then
            for bi = 2, #beams do
                local og = beams[bi]:FindFirstChild("GraphBlender")
                if not og then
                    hasMismatch = true
                    break
                end
                local cnt = 0
                for _, c in ipairs(og:GetChildren()) do
                    if c:IsA("Configuration") then
                        cnt = cnt + 1
                        if not gb:FindFirstChild(c.Name) then
                            hasMismatch = true
                            break
                        end
                    end
                end
                if hasMismatch then
                    break
                end
                if cnt ~= #states then
                    hasMismatch = true
                    break
                end
            end
        end
        if hasMismatch then
            beams = { beams[1] }
            local banner = Instance.new("Frame")
            banner.Name = "MismatchBanner"
            banner.BackgroundColor3 = T.BlobBg
            banner.BackgroundTransparency = T.BlobAlpha
            banner.BorderSizePixel = 0
            banner.Size = UDim2.new(1, 0, 0, 20)
            banner.LayoutOrder = -1
            banner.Parent = stateList
            addCorner(banner)
            addStroke(banner)
            local lbl = Instance.new("TextLabel")
            lbl.BackgroundTransparency = 1
            lbl.Text = "Mixed blender states  -  editing first beam only"
            lbl.TextColor3 = T.MutedGold
            lbl.Font = T.Font
            lbl.TextSize = 9
            lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.Size = UDim2.new(1, -8, 1, 0)
            lbl.Position = UDim2.new(0, 4, 0, 0)
            lbl.Parent = banner
        end

        for i, state in ipairs(states) do
            local cfg = state.config
            local section = Instance.new("Frame")
            section.Name = "State" .. i .. "Section"
            section.BackgroundTransparency = 1
            section.Size = UDim2.new(1, 0, 0, 0)
            section.AutomaticSize = Enum.AutomaticSize.Y
            section.LayoutOrder = i
            section.Parent = stateList
            addList(section, 0)
            local head = Instance.new("Frame")
            head.Name = "Header"
            head.BackgroundColor3 = T.BlobBg
            head.BackgroundTransparency = T.BlobAlpha
            head.BorderSizePixel = 0
            head.Size = UDim2.new(1, 0, 0, 22)
            head.LayoutOrder = 0
            head.Parent = section
            addCorner(head)
            addStroke(head)
            local arrow = Instance.new("TextLabel")
            arrow.BackgroundTransparency = 1
            arrow.Text = "\u{25BC}"
            arrow.TextColor3 = T.DarkGold
            arrow.Font = T.Font
            arrow.TextSize = 8
            arrow.Size = UDim2.new(0, 14, 1, 0)
            arrow.Position = UDim2.new(0, 4, 0, 0)
            arrow.Parent = head
            local titleLbl = Instance.new("TextLabel")
            titleLbl.BackgroundTransparency = 1
            titleLbl.Text = "State " .. i
            titleLbl.TextColor3 = T.Gold
            titleLbl.Font = T.Font
            titleLbl.TextSize = 10
            titleLbl.TextXAlignment = Enum.TextXAlignment.Left
            titleLbl.Size = UDim2.new(0, 50, 1, 0)
            titleLbl.Position = UDim2.new(0, 18, 0, 0)
            titleLbl.Parent = head
            local timeLbl = Instance.new("TextLabel")
            timeLbl.BackgroundTransparency = 1
            timeLbl.Text = "Time:"
            timeLbl.TextColor3 = T.DarkGold
            timeLbl.Font = T.Font
            timeLbl.TextSize = 8
            timeLbl.Size = UDim2.new(0, 26, 1, 0)
            timeLbl.Position = UDim2.new(1, -76, 0, 0)
            timeLbl.Parent = head
            local timeBox = Instance.new("TextBox")
            timeBox.Name = "TimeBox"
            timeBox.BackgroundTransparency = 1
            timeBox.Text = string.format("%.2f", state.time)
            timeBox.TextColor3 = T.BrightGold
            timeBox.Font = T.Font
            timeBox.TextSize = 9
            timeBox.ClearTextOnFocus = false
            timeBox.Size = UDim2.new(0, 32, 1, 0)
            timeBox.Position = UDim2.new(1, -50, 0, 0)
            timeBox.BorderSizePixel = 0
            timeBox.Parent = head
            -- A failed parse restores the saved text.
            local timeSaved = timeBox.Text
            timeBox.Focused:Connect(function()
                timeSaved = timeBox.Text
            end)
            timeBox.FocusLost:Connect(function()
                local n = tonumber(timeBox.Text)
                if not n then
                    timeBox.Text = timeSaved
                    util.flashInvalid(timeBox)
                    return
                end
                -- Out of range flashes instead of clamping silently.
                if n < 0 or n > 1 then
                    timeBox.Text = timeSaved
                    util.flashInvalid(timeBox)
                    return
                end
                -- Two states at one Time blend ambiguously, so the edit is refused
                -- (within 0.001: shown as %.2f).
                for _, beam in ipairs(beams) do
                    local g = beam:FindFirstChild("GraphBlender")
                    if g then
                        for _, c in ipairs(g:GetChildren()) do
                            if c:IsA("Configuration") and c.Name ~= cfg.Name then
                                local ot = c:GetAttribute("Time")
                                if ot and math.abs(ot - n) < 0.001 then
                                    timeBox.Text = timeSaved
                                    util.flashInvalid(timeBox)
                                    return
                                end
                            end
                        end
                    end
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Time")
                forAllConfigs(cfg.Name, function(c)
                    c:SetAttribute("Time", n)
                    c:SetAttribute("_AutoTime", nil) -- set by hand: Add State no longer places it at the midpoint
                end)
                ChangeHistoryService:SetWaypoint("Part-Icles: Blender Time")
            end)
            -- State 1 (the first by Time) is never deleted, so the list never empties.
            local canDelete = (i > 1) and (#states > 1)
            local delBtn = Instance.new("TextButton")
            delBtn.Name = "Del"
            delBtn.BackgroundTransparency = 1
            delBtn.Text = "\u{00D7}"
            delBtn.TextColor3 = canDelete and T.Red or T.DarkGold
            delBtn.Font = T.Font
            delBtn.TextSize = 14
            delBtn.Size = UDim2.new(0, 16, 1, 0)
            delBtn.Position = UDim2.new(1, -18, 0, 0)
            delBtn.ZIndex = 3
            delBtn.BorderSizePixel = 0
            delBtn.Parent = head
            if canDelete then
                delBtn.Activated:Connect(function()
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Remove Blender State")
                    -- Taken out, not destroyed: Studio's undo gives back only what was
                    -- not destroyed.
                    forAllConfigs(cfg.Name, function(c)
                        c.Parent = nil
                    end)
                    for _, beam in ipairs(beams) do
                        util.renumberBlenderStates(beam)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Remove Blender State")
                    -- opts again, so a Trail refills its own list.
                    Populate.populateBlender(beams, opts)
                end)
            end
            local body = Instance.new("Frame")
            body.Name = "Body"
            body.BackgroundTransparency = 1
            body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y
            body.LayoutOrder = 1
            body.Parent = section
            addList(body, 3)
            addPad(body, 4, 4, 4, 4)
            local toggleBtn = Instance.new("TextButton")
            toggleBtn.Name = "Toggle"
            toggleBtn.BackgroundTransparency = 1
            toggleBtn.Text = ""
            toggleBtn.Size = UDim2.new(1, -36, 1, 0)
            toggleBtn.Parent = head
            toggleBtn.Activated:Connect(function()
                body.Visible = not body.Visible
                arrow.Text = body.Visible and "\u{25BC}" or "\u{25B6}"
            end)

            -- Wired even without a Transparency attribute: it defaults to an empty
            -- sequence.
            local transRefs = buildGraphRow(body, "Transparency", 1)
            local curTrans = cfg:GetAttribute("Transparency")
            if curTrans then
                populateGraphInput(transRefs, curTrans)
            end
            do
                transRefs.dotsBtn.Activated:Connect(function()
                    if not ctx.graphEditor then
                        return
                    end
                    local seq = cfg:GetAttribute("Transparency")
                    if typeof(seq) ~= "NumberSequence" then
                        seq = NumberSequence.new(0)
                    end
                    ctx.graphEditor:Open(seq, "Blender Trans #" .. i, function(newSeq)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Trans Edit")
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Transparency", newSeq)
                        end)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Trans Edit")
                        populateGraphInput(transRefs, newSeq)
                    end, function(prevSeq)
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Transparency", prevSeq)
                        end)
                    end)
                end)
                local transSaved = transRefs.input.Text
                transRefs.input.Focused:Connect(function()
                    transSaved = transRefs.input.Text
                    if transRefs.input.Text == "<NumberSequence>" then
                        transRefs.input.Text = ""
                    end
                end)
                transRefs.input.FocusLost:Connect(function()
                    local txt = transRefs.input.Text
                    if txt == "" or txt == "<NumberSequence>" then
                        transRefs.input.Text = transSaved
                        return
                    end
                    local n = tonumber(txt)
                    if n == nil then
                        transRefs.input.Text = transSaved
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Trans Inline")
                    forAllConfigs(cfg.Name, function(c)
                        c:SetAttribute("Transparency", NumberSequence.new(n))
                    end)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Blender Trans Inline")
                    transRefs.input.Text = string.format("%.4g", n)
                end)
            end

            -- Trail blender only.
            if includeWidth then
                local widthRefs = buildGraphRow(body, "Width", 0)
                local curWidth = cfg:GetAttribute("Width")
                if curWidth then
                    populateGraphInput(widthRefs, curWidth)
                end
                widthRefs.dotsBtn.Activated:Connect(function()
                    if not ctx.graphEditor then
                        return
                    end
                    local seq = cfg:GetAttribute("Width")
                    if typeof(seq) ~= "NumberSequence" then
                        seq = NumberSequence.new(1)
                    end
                    ctx.graphEditor:Open(seq, "Blender Width #" .. i, function(newSeq)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Width Edit")
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Width", newSeq)
                        end)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Width Edit")
                        populateGraphInput(widthRefs, newSeq)
                    end, function(prevSeq)
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Width", prevSeq)
                        end)
                    end)
                end)
                local widthSaved = widthRefs.input.Text
                widthRefs.input.Focused:Connect(function()
                    widthSaved = widthRefs.input.Text
                    if widthRefs.input.Text == "<NumberSequence>" then
                        widthRefs.input.Text = ""
                    end
                end)
                widthRefs.input.FocusLost:Connect(function()
                    local txt = widthRefs.input.Text
                    if txt == "" or txt == "<NumberSequence>" then
                        widthRefs.input.Text = widthSaved
                        return
                    end
                    local n = tonumber(txt)
                    if n == nil then
                        widthRefs.input.Text = widthSaved
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Width Inline")
                    forAllConfigs(cfg.Name, function(c)
                        c:SetAttribute("Width", NumberSequence.new(n))
                    end)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Blender Width Inline")
                    widthRefs.input.Text = string.format("%.4g", n)
                end)
            end

            -- States 2 and up: the ease of the blend into this state; absent is linear.
            if i > 1 then
                local transitionRefs = buildGraphRow(body, "Transition", 3)
                local function showTransition(seq)
                    if typeof(seq) == "NumberSequence" then
                        populateGraphInput(transitionRefs, seq)
                    else
                        transitionRefs.input.Text = "linear"
                    end
                end
                showTransition(cfg:GetAttribute("Transition"))
                transitionRefs.dotsBtn.Activated:Connect(function()
                    if not ctx.graphEditor then
                        return
                    end
                    local seq = cfg:GetAttribute("Transition")
                    if typeof(seq) ~= "NumberSequence" then
                        seq = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
                    end
                    ctx.graphEditor:Open(seq, "Blender Transition #" .. i, function(newSeq)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Transition Edit")
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Transition", newSeq)
                        end)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Transition Edit")
                        showTransition(newSeq)
                    end, function(prevSeq)
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Transition", prevSeq)
                        end)
                    end)
                end)
                -- Only "linear" (which clears the ease) is accepted as text.
                transitionRefs.input.FocusLost:Connect(function()
                    local txt = string.lower(transitionRefs.input.Text)
                    if txt == "linear" or txt == "none" then
                        ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Transition Clear")
                        forAllConfigs(cfg.Name, function(c)
                            c:SetAttribute("Transition", nil)
                        end)
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Transition Clear")
                    end
                    showTransition(cfg:GetAttribute("Transition"))
                end)
            end

            -- Wired even without a Color attribute: it defaults to a plain ColorSequence.
            local colorRefs = buildColorRow(body, "Color", 2)
            local curColor = cfg:GetAttribute("Color")
            table.insert(UI._blenderColorRefs, { refs = colorRefs, config = cfg })
            if curColor then
                populateColorInput(colorRefs, curColor)
            end
            do
                colorRefs.dotsBtn.Activated:Connect(function()
                    if not ctx.colorGradientEditor then
                        return
                    end
                    local cs = cfg:GetAttribute("Color")
                    if typeof(cs) ~= "ColorSequence" then
                        cs = ColorSequence.new(Color3.new(1, 1, 1))
                    end
                    local pos = nil
                    if UI and UI.ScreenGui then
                        local absPos = colorRefs.dotsBtn.AbsolutePosition
                        local uiScale = UI.ScreenGui:FindFirstChildOfClass("UIScale")
                        local scale = uiScale and uiScale.Scale or 1
                        local x = (absPos.X - 288) / scale
                        local y = absPos.Y / scale
                        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
                            or Vector2.new(1920, 1080)
                        x = math.max(4, x)
                        y = math.clamp(y, 4, vp.Y / scale - 170)
                        pos = UDim2.new(0, x, 0, y)
                    end
                    ctx.colorGradientEditor:Open(
                        cs,
                        "Blender Color #" .. i,
                        function(newCS)
                            ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Color Edit")
                            forAllConfigs(cfg.Name, function(c)
                                c:SetAttribute("Color", newCS)
                            end)
                            ChangeHistoryService:SetWaypoint("Part-Icles: Blender Color Edit")
                            populateColorInput(colorRefs, newCS)
                        end,
                        function(prevCS)
                            forAllConfigs(cfg.Name, function(c)
                                c:SetAttribute("Color", prevCS)
                            end)
                        end,
                        pos,
                        {
                            items = beams,
                            live = #beams,
                            anchor = colorRefs.dotsBtn,
                            title = "State " .. i .. " color"
                        }
                    )
                end)
                local colorSaved = colorRefs.input.Text
                colorRefs.input.Focused:Connect(function()
                    colorSaved = colorRefs.input.Text
                    if colorRefs.input.Text == "<ColorSequence>" then
                        colorRefs.input.Text = ""
                    end
                end)
                colorRefs.input.FocusLost:Connect(function()
                    local txt = colorRefs.input.Text
                    if txt == "" or txt == "<ColorSequence>" then
                        colorRefs.input.Text = colorSaved
                        return
                    end
                    local color = parseRGB(txt)
                    if not color then
                        colorRefs.input.Text = colorSaved
                        return
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Color Inline")
                    forAllConfigs(cfg.Name, function(c)
                        c:SetAttribute("Color", ColorSequence.new(color))
                    end)
                    ChangeHistoryService:SetWaypoint("Part-Icles: Blender Color Inline")
                    colorRefs.input.Text = color3ToRGB(color)
                    colorRefs.swatch.BackgroundColor3 = color
                end)
                colorRefs.swatchBtn.Activated:Connect(function()
                    if not ctx.colorPicker then
                        return
                    end
                    local cs = cfg:GetAttribute("Color")
                    if typeof(cs) ~= "ColorSequence" then
                        cs = ColorSequence.new(Color3.new(1, 1, 1))
                    end
                    local preCS = cs
                    local firstColor = cs.Keypoints[1].Value
                    ctx.colorPicker:SetOnColorChanged(function(newColor)
                        forAllConfigs(cfg.Name, function(c)
                            pcall(function()
                                c:SetAttribute("Color", ColorSequence.new(newColor))
                            end)
                        end)
                        colorRefs.swatch.BackgroundColor3 = newColor
                        colorRefs.input.Text = color3ToRGB(newColor)
                    end)
                    ctx.colorPicker:SetOnOK(function()
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Color Pick")
                    end)
                    ctx.colorPicker:SetOnCancel(function()
                        forAllConfigs(cfg.Name, function(c)
                            pcall(function()
                                c:SetAttribute("Color", preCS)
                            end)
                        end)
                        populateColorInput(colorRefs, preCS)
                        -- Closes the "Before" waypoint, so the undo stack stays balanced
                        -- (as Connectors.cColorSwatch).
                        ChangeHistoryService:SetWaypoint("Part-Icles: Blender Color Cancelled")
                    end)
                    -- Before Open, so the drag writes sit inside one undo step.
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Blender Color Pick")
                    ctx.colorPicker:Open(firstColor, "State " .. i .. " color", nil, {
                        items = beams,
                        live = #beams,
                        anchor = colorRefs.swatchBtn,
                        classicTitle = "Blender Color #" .. i
                    })
                end)
            end
        end
    end

    -- The Trail's own state list, with a Width row; its colour refs add to the Beam's.
    Populate.populateTrailBlender = function(trails)
        Populate.populateBlender(trails, {
            stateListRef = UI and UI.TrailBlenderStateList,
            includeWidth = true,
            appendColorRefs = true
        })
    end
end
