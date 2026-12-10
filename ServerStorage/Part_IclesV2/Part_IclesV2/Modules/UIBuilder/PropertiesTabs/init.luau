--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PropertiesTabs  -  the Properties panel's second view, one section at a time under tabs. A header
    button switches between List (the scrolling list of type sections, with search) and Tabs: one
    type's sections as wrapping chips with the chosen section alone underneath, sliding in from the
    side. The header's two arrows (or the wheel over the chips or arrows) step to the previous / next
    section, on into the neighbouring type and round from the last to the first. With several types
    selected, a row of type chips sits above.
    PropertiesTabs.create(W, panel, parts) -> tabs
      parts = { header, searchWrap, searchBox, scroll, top, scrollbar }   top = y under the header;
        scrollbar = { thickness, gap } from PropertiesShell (nil in Classic)
      tabs.CollapseProbe      add it LAST to the header arrow's item list: the arrow hides and shows
                              it with the list, which is how this view follows a collapse
      tabs.Host               the ScrollingFrame the pages sit in
      tabs.attach()           once every type section exists under `scroll`
      tabs.bindStore(plugin)  restores the saved view (setting PropsViewMode), then saves changes
      tabs.setMode("list" | "tabs")
      tabs.step(direction)    the header arrows: -1 the previous section, 1 the next
    Type sections are `scroll`'s W.makeSection children (`Header/Title` + `Body`). LIVE list frames
    change through Pages alone, on a type's first opening; the list's Visible flags (SelectionHandler)
    decide which get a chip. In Tabs PanelFit sets the panel's height; List's comes back on return.
    Refreshed by a type or section's Visible / Title, the open section resizing, the panel resizing
    and theme changes.
    Cross-file: W.makeDropdown switches off its ScrollingFrame ancestor's ScrollingEnabled while the
    cursor rests on it. Host is that ancestor, and every page change switches it back on, because a
    dropdown can leave with its page.
]]

local UserInputService = game:GetService("UserInputService")
local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local ChipRow = require(script.ChipRow)
local Pages = require(script.Pages)
local PanelFit = require(script.PanelFit)
local T = C.T

local PropertiesTabs = {}

-- Between the type chips and the section chips.
local ROW_GAP = 8
-- Between the chips and the page, the divider in its middle; Classic has no divider and
-- less gap.
local PAGE_GAP = 12
local CLASSIC_PAGE_GAP = 4
local PAGE_BOTTOM = 4
local MIN_PAGE_HEIGHT = 40
local SCREEN_MARGIN = 8
-- The panel grows to fit a section up to this height until its edge is dragged; past it,
-- it scrolls.
local MAX_GROWN_HEIGHT = C.LAYOUT.PropsHeight
-- The header's step arrows: each one's width, and the first's place from the header's
-- right edge.
local ARROW_WIDTH = 18
local ARROWS_RIGHT = 100
local ARROW_DIMMED = 0.65
-- Chips roomier than a tool deck's, by the theme's row height. Classic keeps the deck's.
local CHIP_PADDING = 16
local CHIP_GAP = 6
local WHEEL_COOLDOWN_SECONDS = 0.12
local MODE_SETTING = "PropsViewMode"
-- QOLSearch restores the list 0.05 s after the search text changes; adoption waits for
-- it.
local SEARCH_SETTLE_SECONDS = 0.12

local function contains(guiObject, point)
    local origin = guiObject.AbsolutePosition
    local size = guiObject.AbsoluteSize
    return point.X >= origin.X and point.Y >= origin.Y and point.X <= origin.X + size.X and point.Y <= origin.Y + size.Y
end

function PropertiesTabs.create(W, panel, parts)
    local scroll = parts.scroll
    local mode = "list"
    local collapsed = false
    local switching = false
    local store = nil
    local types = {}
    local typesByKey = {}
    local activeType = nil
    local listHeight = panel.Size.Y.Offset
    local pageHeight = MIN_PAGE_HEIGHT
    local chipsBottom = 0
    local lastWheel = 0

    local area = Instance.new("Frame")
    area.Name = "TabsView"
    area.BackgroundTransparency = 1
    area.Visible = false
    area.Parent = panel

    -- Scrolls so a section taller than the screen is reachable, and dropdowns find it as
    -- their ancestor.
    local host = Instance.new("ScrollingFrame")
    host.Name = "Pages"
    host.BackgroundTransparency = 1
    host.BorderSizePixel = 0
    host.CanvasSize = UDim2.new(0, 0, 0, 0)
    host.ScrollingDirection = Enum.ScrollingDirection.Y
    host.ScrollBarThickness = 3
    host.ScrollBarImageColor3 = T.ScrollBar
    host.Parent = area
    table.insert(W.getThemed().scrollbars, host)
    -- As the list's (PropertiesShell): reaches into the right padding so a field's
    -- outline is not clipped.
    local hostReach = 0
    if parts.scrollbar then
        hostReach = parts.scrollbar.gap + parts.scrollbar.thickness
        host.ScrollBarThickness = parts.scrollbar.thickness
        host.VerticalScrollBarInset = Enum.ScrollBarInset.Always
        W.addPadding(host, 0, parts.scrollbar.gap, 0, 0)
    end

    local divider = Instance.new("Frame")
    divider.Name = "Divider"
    divider.BorderSizePixel = 0
    divider.Size = UDim2.new(1, 0, 0, 1)
    divider.Visible = not C.MODE.Structure.Classic
    W.paint(divider, "BackgroundColor3", "Divider")
    divider.Parent = area
    local pageGap = C.MODE.Structure.Classic and CLASSIC_PAGE_GAP or PAGE_GAP

    local function makeArrow(name, glyph, fromRight)
        local arrow = Instance.new("TextButton")
        arrow.Name = name
        arrow.BackgroundTransparency = 1
        arrow.AutoButtonColor = false
        arrow.Font = T.Font
        arrow.TextSize = 11
        arrow.TextColor3 = T.MutedGold
        arrow.Text = glyph
        -- Drawn like the header's collapse chevron beside them.
        if not C.MODE.Structure.Classic then
            TypeScale.style(arrow, "Chevron")
        end
        arrow.AnchorPoint = Vector2.new(1, 0)
        arrow.Position = UDim2.new(1, -fromRight, 0, 0)
        arrow.Size = UDim2.new(0, ARROW_WIDTH, 1, 0)
        arrow.ZIndex = 3
        arrow.Visible = false
        arrow.Parent = parts.header
        arrow.MouseEnter:Connect(function()
            if W.pointerBlocked(arrow) then
                return
            end
            arrow.TextColor3 = T.Gold
        end)
        arrow.MouseLeave:Connect(function()
            arrow.TextColor3 = T.MutedGold
        end)
        return arrow
    end
    local previousArrow = makeArrow("PreviousSection", "\u{2039}", ARROWS_RIGHT + ARROW_WIDTH)
    local nextArrow = makeArrow("NextSection", "\u{203A}", ARROWS_RIGHT)

    local probe = Instance.new("Frame")
    probe.Name = "CollapseProbe"
    probe.BackgroundTransparency = 1
    probe.Size = UDim2.new(0, 0, 0, 0)
    probe.Parent = panel

    local viewButton = Instance.new("TextButton")
    viewButton.Name = "ViewMode"
    viewButton.BackgroundTransparency = 1
    viewButton.Font = T.Font
    viewButton.TextSize = 9
    viewButton.TextColor3 = T.MutedGold
    viewButton.Text = "List"
    viewButton.AnchorPoint = Vector2.new(1, 0)
    viewButton.Position = UDim2.new(1, -54, 0, 0)
    viewButton.Size = UDim2.new(0, 44, 1, 0)
    viewButton.ZIndex = 3
    viewButton.Parent = parts.header

    local metrics = {
        top = 0,
        padding = 0,
        pageBottom = PAGE_BOTTOM,
        minPage = MIN_PAGE_HEIGHT,
        screenMargin = SCREEN_MARGIN,
        ceiling = MAX_GROWN_HEIGHT
    }
    W.layEach(area, function()
        metrics.top = W.measure(parts.top)
        metrics.padding = C.LAYOUT.PanelPad * 2
        area.Position = UDim2.new(0, 0, 0, metrics.top)
        area.Size = UDim2.new(1, 0, 1, -metrics.top)
    end)
    local fit = PanelFit.new(W, panel, host, metrics)

    local function applyHeight(animate)
        if mode ~= "tabs" or collapsed then
            return
        end
        fit:apply(chipsBottom, pageHeight, animate)
    end

    local typeRow
    local sectionRow

    local refreshArrows

    -- Stacks the chip rows, divider and page host for the panel's width, then resizes the
    -- panel.
    local function relayout(animate)
        local width = panel.Size.X.Offset - metrics.padding
        local y = 0
        if typeRow.frame.Visible then
            typeRow.frame.Position = UDim2.new(0, 0, 0, 0)
            y = typeRow:layout(width) + ROW_GAP
        end
        sectionRow.frame.Position = UDim2.new(0, 0, 0, y)
        y += sectionRow:layout(width)
        divider.Position = UDim2.new(0, 0, 0, y + pageGap / 2)
        y += pageGap
        chipsBottom = y
        host.Position = UDim2.new(0, 0, 0, y)
        host.Size = UDim2.new(1, hostReach, 1, -y)
        refreshArrows()
        applyHeight(animate)
    end

    local pages
    local refreshSections

    pages = Pages.new(W, host, {
        onHeight = function(height)
            pageHeight = height
            applyHeight(true)
        end,
        onShownChanged = function(typeKey)
            if mode == "tabs" and activeType and activeType.key == typeKey then
                refreshSections()
            end
        end
    })

    -- Pages are ordered by type, then by section, which gives a slide its direction.
    local function rankOf(page)
        return typesByKey[page.typeKey].rank * 1000 + page.index
    end

    -- stepDirection: a step that wraps round keeps sliding its way instead of following
    -- page order.
    local function openPage(page, animate, stepDirection)
        local direction = 1
        local current = pages.active
        if page and current and rankOf(page) < rankOf(current) then
            direction = -1
        end
        if stepDirection then
            direction = stepDirection
        end
        host.CanvasPosition = Vector2.new(0, 0)
        -- A dropdown that left with its page never saw the cursor leave it.
        host.ScrollingEnabled = true
        pages:open(page, direction, animate)
        refreshArrows()
        if page then
            typesByKey[page.typeKey].lastKey = page.key
            sectionRow:setActive(page.key)
            return
        end
        sectionRow:setActive(nil)
        pageHeight = MIN_PAGE_HEIGHT
        applyHeight(animate)
    end

    local function shownTypes()
        local shown = {}
        for _, entry in ipairs(types) do
            if entry.frame.Visible then
                table.insert(shown, entry)
            end
        end
        return shown
    end

    -- Fills the active type's section chips; returns its shown pages.
    local function fillSectionChips()
        local shown = {}
        if activeType then
            shown = pages:shown(activeType.key)
        end
        local chips = {}
        for _, page in ipairs(shown) do
            table.insert(chips, { key = page.key, text = page.title })
        end
        sectionRow:setChips(chips)
        return shown
    end

    -- A section of the active type was shown or hidden: the open page changes only if it
    -- went away.
    function refreshSections()
        local shown = fillSectionChips()
        local current = pages.active
        if current and table.find(shown, current) then
            sectionRow:setActive(current.key)
        else
            openPage(shown[1], false)
        end
        relayout(false)
    end

    -- Opens `entry`'s sections, adopting them on first use. which: "remembered", "first"
    -- or "last".
    local function openType(entry, which, animate, stepDirection)
        activeType = entry
        if not entry then
            typeRow:setActive(nil)
            fillSectionChips()
            openPage(nil, false)
            relayout(false)
            return
        end
        typeRow:setActive(entry.key)
        pages:adopt(entry.key, entry.body)
        local shown = fillSectionChips()
        local target = shown[1]
        if which == "last" then
            target = shown[#shown]
        elseif which == "remembered" then
            for _, page in ipairs(shown) do
                if page.key == entry.lastKey then
                    target = page
                end
            end
        end
        openPage(target, animate, stepDirection)
        relayout(animate)
    end

    local function refreshTypes()
        local shown = shownTypes()
        local chips = {}
        for _, entry in ipairs(shown) do
            table.insert(chips, { key = entry.key, text = entry.title.Text })
        end
        typeRow:setChips(chips)
        typeRow.frame.Visible = #shown > 1
        if mode ~= "tabs" then
            return
        end
        if not activeType or not activeType.frame.Visible then
            openType(shown[1], "remembered", false)
        else
            typeRow:setActive(activeType.key)
            relayout(false)
        end
    end

    -- What lies `step` from the open page: a page of the active type, else the next type
    -- on. Ends wrap round; nil, nil when there is nowhere to go.
    local function neighbourOf(step)
        if not activeType then
            return nil, nil
        end
        local shown = pages:shown(activeType.key)
        local index = table.find(shown, pages.active) or 0
        local page = shown[index + step]
        if page then
            return page, nil
        end

        local shownList = shownTypes()
        local typeAt = table.find(shownList, activeType)
        if typeAt and #shownList > 1 then
            return nil, shownList[(typeAt + step - 1) % #shownList + 1]
        end

        if #shown < 2 then
            return nil, nil
        end
        if step > 0 then
            return shown[1], nil
        end
        return shown[#shown], nil
    end

    local function stepSection(step)
        local page, entry = neighbourOf(step)
        if page then
            openPage(page, true, step)
        elseif entry and step > 0 then
            openType(entry, "first", true, step)
        elseif entry then
            openType(entry, "last", true, step)
        end
    end

    function refreshArrows()
        local previousPage, previousType = neighbourOf(-1)
        local nextPage, nextType = neighbourOf(1)
        previousArrow.TextTransparency = (previousPage or previousType) and 0 or ARROW_DIMMED
        nextArrow.TextTransparency = (nextPage or nextType) and 0 or ARROW_DIMMED
    end

    -- The chips' height follows the row height; the theme's repaint lays them out again.
    local chipMetrics = nil
    if not C.MODE.Structure.Classic then
        chipMetrics = { Height = 0, Padding = CHIP_PADDING, Gap = CHIP_GAP, Justify = true }
        W.layEach(area, function()
            chipMetrics.Height = C.LAYOUT.Row - 4
        end)
    end
    typeRow = ChipRow.new(W, area, function(key)
        local entry = typesByKey[key]
        if entry and entry ~= activeType then
            openType(entry, "remembered", true)
        end
    end, chipMetrics)
    typeRow.frame.Name = "TypeChips"
    typeRow.frame.Visible = false
    sectionRow = ChipRow.new(W, area, function(key)
        if not activeType then
            return
        end
        for _, page in ipairs(pages:shown(activeType.key)) do
            if page.key == key then
                openPage(page, true)
            end
        end
    end, chipMetrics)
    sectionRow.frame.Name = "SectionChips"

    local function applyVisibility()
        area.Visible = mode == "tabs" and not collapsed
        viewButton.Visible = not collapsed
        previousArrow.Visible = area.Visible
        nextArrow.Visible = area.Visible
        if mode == "tabs" then
            scroll.Visible = false
            parts.searchWrap.Visible = false
        elseif not collapsed then
            scroll.Visible = true
            parts.searchWrap.Visible = true
        end
        viewButton.Text = mode == "tabs" and "Tabs" or "List"
    end

    -- Whether another top-level frame (a floating editor, an open dropdown) covers the
    -- panel at `point`.
    local function coveredAt(point)
        local screenGui = panel.Parent
        if not screenGui then
            return false
        end
        local pastPanel = false
        for _, sibling in ipairs(screenGui:GetChildren()) do
            if sibling == panel then
                pastPanel = true
            elseif sibling:IsA("GuiObject") and sibling.Visible then
                local above = sibling.ZIndex > panel.ZIndex or (sibling.ZIndex == panel.ZIndex and pastPanel)
                if above and contains(sibling, point) then
                    return true
                end
            end
        end
        return false
    end

    local tabs = {}

    function tabs.setMode(nextMode)
        if nextMode == mode or collapsed or switching then
            return
        end
        switching = true
        if nextMode == "tabs" then
            if parts.searchBox.Text ~= "" then
                parts.searchBox.Text = ""
                task.wait(SEARCH_SETTLE_SECONDS)
            end
            listHeight = W.restingSize(panel).Y.Offset
            fit:enter()
            mode = "tabs"
            applyVisibility()
            activeType = nil
            refreshTypes()
        else
            mode = "list"
            pages:release()
            activeType = nil
            applyVisibility()
            fit:leave(listHeight)
        end
        switching = false
        if store then
            pcall(function()
                store:SetSetting(MODE_SETTING, mode)
            end)
        end
    end

    function tabs.attach()
        for _, frame in ipairs(scroll:GetChildren()) do
            local header = frame:IsA("Frame") and frame:FindFirstChild("Header")
            local title = header and header:FindFirstChild("Title")
            local body = frame:FindFirstChild("Body")
            if title and body then
                -- lastKey: the section last open in this type. rank: its place in type
                -- order.
                local entry = { key = frame.Name, frame = frame, body = body, title = title, lastKey = nil, rank = 0 }
                table.insert(types, entry)
                typesByKey[entry.key] = entry
                frame:GetPropertyChangedSignal("Visible"):Connect(refreshTypes)
                title:GetPropertyChangedSignal("Text"):Connect(refreshTypes)
            end
        end
        table.sort(types, function(a, b)
            return a.frame.LayoutOrder < b.frame.LayoutOrder
        end)
        for index, entry in ipairs(types) do
            entry.rank = index
        end
        refreshTypes()
    end

    function tabs.bindStore(pluginRef)
        store = pluginRef
        local okMode, savedMode = pcall(function()
            return pluginRef:GetSetting(MODE_SETTING)
        end)
        if okMode and savedMode == "tabs" then
            task.defer(tabs.setMode, "tabs")
        end
    end

    function tabs.step(direction)
        if mode ~= "tabs" or collapsed then
            return
        end
        stepSection(direction)
    end

    viewButton.Activated:Connect(function()
        tabs.setMode(mode == "tabs" and "list" or "tabs")
    end)
    previousArrow.Activated:Connect(function()
        stepSection(-1)
    end)
    nextArrow.Activated:Connect(function()
        stepSection(1)
    end)

    probe:GetPropertyChangedSignal("Visible"):Connect(function()
        collapsed = not probe.Visible
        applyVisibility()
    end)

    -- An outside resize re-wraps the chips and refits the panel; a height set by hand
    -- becomes the ceiling.
    panel:GetPropertyChangedSignal("Size"):Connect(function()
        if mode ~= "tabs" or collapsed then
            return
        end
        if fit:resized() then
            return
        end
        relayout(false)
    end)

    -- The end of a resize by hand: the panel returns to the height of its section.
    table.insert(
        W.getUISConnections(),
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            if mode ~= "tabs" or collapsed then
                return
            end
            if fit:released() then
                relayout(true)
            end
        end)
    )

    table.insert(
        W.getUISConnections(),
        UserInputService.InputChanged:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseWheel then
                return
            end
            if mode ~= "tabs" or collapsed or not panel.Visible or not activeType then
                return
            end
            -- Only over the chips or arrows: over the page the wheel scrolls a tall
            -- section or cycles a dropdown.
            local mouse = UserInputService:GetMouseLocation()
            local overChips = contains(sectionRow.frame, mouse)
                or (typeRow.frame.Visible and contains(typeRow.frame, mouse))
            if not overChips and not contains(previousArrow, mouse) and not contains(nextArrow, mouse) then
                return
            end
            if coveredAt(mouse) then
                return
            end
            local now = os.clock()
            if now - lastWheel < WHEEL_COOLDOWN_SECONDS then
                return
            end
            lastWheel = now
            if input.Position.Z < 0 then
                stepSection(1)
            else
                stepSection(-1)
            end
        end)
    )

    table.insert(W.getThemed().repaints, function()
        viewButton.TextColor3 = T.MutedGold
        previousArrow.TextColor3 = T.MutedGold
        nextArrow.TextColor3 = T.MutedGold
        typeRow:repaint()
        sectionRow:repaint()
        if mode == "tabs" and not collapsed then
            relayout(false)
        end
    end)

    tabs.CollapseProbe = probe
    tabs.Host = host
    return tabs
end

return PropertiesTabs
