--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ToolShell  -  the frame of a floating tool panel: fixed size, resizable from its edges, with a
    header carrying the title, minimize (folds the panel into the HUD tray) and close. Loaded by
    Widgets.luau; adds to W:
      makeToolPanel(sg, name, width, height) -> panel   the Classic shell: a boxed 18 px header in the
                                                        padding, content at absolute offsets from y = 22
                                                        (also a panel with no layout for the other modes)
      makeToolShell(sg, name, width, height) -> panel, chrome   the current mode's shell
      makeTitledPanel(sg, panelName, title) -> panel, bar   a modes' panel the caller sizes: padded, a
                                                        title bar with two icon slots, close, dragged by the bar
      toolChrome(panel) -> chrome of either:
        header, title, close, minimize
        body             parent for content: the panel in the Classic shell, else a frame under the title bar
        bodyTop          y in body where content starts (22 in the Classic shell, else 0)
        controlsWidth()  width the header's right buttons take now; grows with addButton
        addButton(name, text, onClick) -> button placed left of the header buttons already there
]]

local C = require(script.Parent.Constants)
local BuildPacer = require(script.Parent.BuildPacer)
local TypeScale = require(script.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

-- The Classic shell's content top.
local CLASSIC_BODY_TOP = 22
local CLASSIC_CONTROLS = 30
local CLASSIC_BUTTON = 18

return function(W)
    local addCorner, addStroke, addPadding = W.addCorner, W.addStroke, W.addPadding

    -- A bare text button for a header's right end (addButton places and paints it).
    local function headerButton(buttonName, text)
        local button = Instance.new("TextButton")
        button.Name = buttonName
        button.BackgroundTransparency = 1
        button.Text = text
        return button
    end

    -- Panel -> chrome. Weak keys: a destroyed panel drops its entry.
    local chromeOf = setmetatable({}, { __mode = "k" })

    function W.toolChrome(panel)
        return chromeOf[panel]
    end

    function W.makeToolPanel(sg, name, w, h)
        BuildPacer.step()
        local panel = Instance.new("Frame")
        panel.Name = name .. "Panel"
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = T.PanelAlpha
        panel.Size = UDim2.new(0, w, 0, h)
        panel.ClipsDescendants = true
        panel.Active = true
        panel.Visible = false
        panel.Parent = sg
        addCorner(panel, "Big")
        addStroke(panel)
        addPadding(panel, 5, 5, 5, 5)
        table.insert(W.getThemed().panels, panel)
        W.attachPanelBackground(panel)
        local hd = W.makeBlob("Hd", panel, UDim2.new(1, 0, 0, 18))
        hd.Position = UDim2.new(0, 0, 0, 0)
        hd.ZIndex = 10
        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Text = name
        t.TextColor3 = T.Gold
        t.Font = T.Font
        t.TextSize = 10
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.Size = UDim2.new(1, -30, 1, 0)
        t.Position = UDim2.new(0, 4, 0, 0)
        t.Parent = hd
        local cb = Instance.new("TextButton")
        cb.Name = "Close"
        cb.BackgroundTransparency = 1
        cb.Text = "X"
        cb.TextColor3 = T.DarkGold
        cb.Font = T.Font
        cb.TextSize = 9
        cb.Size = UDim2.new(0, 12, 1, 0)
        cb.Position = UDim2.new(1, -14, 0, 0)
        cb.ZIndex = 12
        cb.Parent = hd
        cb.Activated:Connect(function()
            panel.Visible = false
        end)
        -- Minimize folds the panel into the HUD tray (WidgetDeck.collapsePanel); its chip
        -- brings it back.
        local mb = Instance.new("TextButton")
        mb.Name = "Min"
        mb.BackgroundTransparency = 1
        mb.Text = "\u{2013}"
        mb.TextColor3 = T.DarkGold
        mb.Font = T.Font
        mb.TextSize = 9
        mb.Size = UDim2.new(0, 12, 1, 0)
        mb.Position = UDim2.new(1, -28, 0, 0)
        mb.ZIndex = 12
        mb.Parent = hd
        mb.Activated:Connect(function()
            if W.collapsePanel then
                W.collapsePanel(panel)
            end
        end)
        panel:SetAttribute("TrayTitle", name)
        local dg = Instance.new("TextButton")
        dg.BackgroundTransparency = 1
        dg.Text = ""
        dg.Size = UDim2.new(1, -30, 1, 0)
        dg.ZIndex = 11
        dg.Parent = hd
        W.makeDraggable(panel, dg)
        W.makeResizable(panel, math.max(w, 80), 40)

        -- added: the buttons addButton placed left of close and minimize.
        local chrome = {
            header = hd,
            title = t,
            close = cb,
            minimize = mb,
            body = panel,
            bodyTop = CLASSIC_BODY_TOP,
            added = 0
        }
        function chrome.controlsWidth()
            return CLASSIC_CONTROLS + chrome.added * CLASSIC_BUTTON
        end
        function chrome.addButton(buttonName, text, onClick)
            local button = headerButton(buttonName, text)
            button.TextColor3 = T.DarkGold
            button.Font = T.Font
            button.TextSize = 7
            button.Size = UDim2.new(0, CLASSIC_BUTTON, 1, 0)
            button.Position = UDim2.new(1, -(chrome.controlsWidth() + CLASSIC_BUTTON), 0, 0)
            button.ZIndex = 12
            button.Parent = hd
            button.Activated:Connect(onClick)
            table.insert(W.getThemed().repaints, function()
                button.TextColor3 = T.DarkGold
            end)
            chrome.added += 1
            return button
        end
        chromeOf[panel] = chrome
        return panel
    end

    function W.makeTitledPanel(sg, panelName, title)
        local panel = Instance.new("Frame")
        panel.Name = panelName
        panel.BackgroundColor3 = T.PanelBg
        panel.BackgroundTransparency = T.PanelAlpha
        panel.BorderSizePixel = 0
        panel.ClipsDescendants = true
        panel.Active = true
        panel.Visible = false
        panel.Parent = sg
        addCorner(panel, "Big")
        addStroke(panel)
        addPadding(panel, "PanelPad", "PanelPad", "PanelPad", "PanelPad")
        table.insert(W.getThemed().panels, panel)
        W.attachPanelBackground(panel)

        local bar = W.makeTitleBar(panel, title, 0)
        TypeScale.style(bar.title, "Group")
        W.lay(bar.title, "Size", function()
            return UDim2.new(1, -LAYOUT.IconSlot * 2, 1, 0)
        end)
        bar.close.Activated:Connect(function()
            panel.Visible = false
        end)
        W.makeDraggable(panel, bar.dragHandle)
        return panel, bar
    end

    -- Outside Classic: a full-width title bar and a body frame under it. width / height:
    -- numbers or layout functions.
    local function makeModernShell(sg, name, width, height)
        BuildPacer.step()
        local measure = W.measure

        local panel, bar = W.makeTitledPanel(sg, name .. "Panel", name)
        W.lay(panel, "Size", function()
            return UDim2.new(0, measure(width), 0, measure(height))
        end)
        panel:SetAttribute("TrayTitle", name)
        bar.header.Name = "Hd"

        local minimize = Instance.new("TextButton")
        minimize.Name = "Min"
        minimize.BackgroundTransparency = 1
        minimize.Text = "\u{2013}"
        W.layProps(minimize, function()
            return { Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0), Position = UDim2.new(1, -LAYOUT.IconSlot * 2, 0, 0) }
        end)
        minimize.ZIndex = 3
        TypeScale.style(minimize, "Glyph")
        W.paint(minimize, "TextColor3", "TextSecondary")
        minimize.Parent = bar.header
        minimize.Activated:Connect(function()
            if W.collapsePanel then
                W.collapsePanel(panel)
            end
        end)

        -- One panel padding below the title bar.
        local body = Instance.new("Frame")
        body.Name = "ToolBody"
        body.BackgroundTransparency = 1
        W.layProps(body, function()
            return { Position = UDim2.new(0, 0, 0, LAYOUT.TitleBar), Size = UDim2.new(1, 0, 1, -LAYOUT.TitleBar) }
        end)
        body.Parent = panel

        W.makeResizable(panel, math.max(measure(width), 80), LAYOUT.TitleBar + LAYOUT.PanelPad)

        -- controls: how many icon slots the header's right end holds (close and minimize
        -- first).
        local chrome = {
            header = bar.header,
            title = bar.title,
            close = bar.close,
            minimize = minimize,
            body = body,
            bodyTop = 0,
            controls = 2
        }
        -- The width of the header's controls (DeckSplit and decks lay chips beside them).
        function chrome.controlsWidth()
            return chrome.controls * LAYOUT.IconSlot
        end
        function chrome.addButton(buttonName, text, onClick)
            local button = headerButton(buttonName, text)
            local place = chrome.controls
            W.layProps(button, function()
                return {
                    Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0),
                    Position = UDim2.new(1, -(place + 1) * LAYOUT.IconSlot, 0, 0)
                }
            end)
            button.ZIndex = 3
            TypeScale.style(button, "Caption")
            W.paint(button, "TextColor3", "TextSecondary")
            button.Parent = bar.header
            button.Activated:Connect(onClick)
            chrome.controls += 1
            return button
        end
        chromeOf[panel] = chrome
        return panel
    end

    function W.makeToolShell(sg, name, width, height)
        local panel
        if C.MODE.Structure.Classic then
            panel = W.makeToolPanel(sg, name, W.measure(width), W.measure(height))
        else
            panel = makeModernShell(sg, name, width, height)
        end
        return panel, chromeOf[panel]
    end
end
