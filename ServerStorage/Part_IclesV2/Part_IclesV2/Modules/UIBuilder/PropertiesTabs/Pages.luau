--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Pages  -  the section pages of the Properties tabs view. Each child of a type's list Body (its
    sections, and blocks such as the Blender box) rides in a `Page` holder, one page showing at a
    time, sliding in from the side. The frames are the LIVE ones the list uses: adopt() takes them out
    of their Body and release() puts them back, so every ref in UI.<Type> works in both views.
    adopt() opens a section's Body and hides its header's Arrow and Toggle; release() restores them.
    The list's stored collapse state is not touched.
    Pages.new(W, host, callbacks) -> pages
      callbacks.onHeight(height)          the open page's height in view units, on open and when measured
      callbacks.onShownChanged(typeKey)   the list's owner showed or hid a section of that type
      .active                             the open page or nil (read only)
      :adopt(typeKey, body)               no-op for a type already adopted
      :release()
      :shown(typeKey) -> { page, ... }    pages whose section is visible, in section order
      :open(page, direction, animate)     1 slides in from the right, -1 from the left; nil closes
      page = { typeKey, key, title, index, ... }   index = place among its type's pages
    Cross-file: a frame with `Header/Toggle` and `Body` is a W.makeSection section.
]]

local TweenService = game:GetService("TweenService")

local Pages = {}
Pages.__index = Pages

local ORIGIN = UDim2.new(0, 0, 0, 0)

-- Arrow, Body and Toggle of a W.makeSection section; nil for any other frame.
local function sectionParts(frame)
    local header = frame:FindFirstChild("Header")
    local body = frame:FindFirstChild("Body")
    local toggle = header and header:FindFirstChild("Toggle")
    if not body or not toggle then
        return nil, nil, nil
    end
    return header:FindFirstChild("Arrow"), body, toggle
end

local function titleOf(frame)
    local header = frame:FindFirstChild("Header")
    local title = header and header:FindFirstChild("Title")
    if title and title:IsA("TextLabel") then
        return title.Text
    end
    local label = frame:FindFirstChild("Label", true)
    if label and label:IsA("TextLabel") then
        return label.Text
    end
    return frame.Name
end

function Pages.new(W, host, callbacks)
    local self = setmetatable({}, Pages)
    self._W = W
    self._host = host
    self._callbacks = callbacks
    self._types = {}
    self._slides = {}
    self.active = nil
    return self
end

function Pages:_screenScale()
    local screenGui = self._host:FindFirstAncestorOfClass("ScreenGui")
    local uiScale = screenGui and screenGui:FindFirstChildOfClass("UIScale")
    return uiScale and uiScale.Scale or 1
end

-- Reads the open page's height. A hidden page is not measured: its layout may be stale.
function Pages:_measure(page)
    if page ~= self.active then
        return
    end
    local height = page.frame.AbsoluteSize.Y / self:_screenScale()
    if height < 1 then
        return
    end
    if page.height and math.abs(height - page.height) < 0.5 then
        return
    end
    page.height = height
    self._callbacks.onHeight(height)
end

function Pages:_makePage(typeKey, frame)
    local holder = Instance.new("Frame")
    holder.Name = "Page"
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, 0, 0, 0)
    holder.Visible = false
    holder.Parent = self._host

    local arrow, body, toggle = sectionParts(frame)
    local page = {
        typeKey = typeKey,
        key = frame.Name,
        title = titleOf(frame),
        index = 0,
        frame = frame,
        holder = holder,
        arrow = arrow,
        body = body,
        toggle = toggle,
        bodyWasOpen = body ~= nil and body.Visible,
        height = nil,
        connections = {}
    }

    if body then
        body.Visible = true
        toggle.Visible = false
        if arrow then
            arrow.Visible = false
        end
    end
    frame.Parent = holder

    table.insert(
        page.connections,
        frame:GetPropertyChangedSignal("Visible"):Connect(function()
            self._callbacks.onShownChanged(typeKey)
        end)
    )
    table.insert(
        page.connections,
        frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            self:_measure(page)
        end)
    )
    return page
end

-- Moves every GuiObject child of `body` (LIVE list frames) into a page holder.
function Pages:adopt(typeKey, body)
    if self._types[typeKey] then
        return
    end
    local entry = { body = body, pages = {} }
    self._types[typeKey] = entry
    for _, child in ipairs(body:GetChildren()) do
        if child:IsA("GuiObject") then
            table.insert(entry.pages, self:_makePage(typeKey, child))
        end
    end
    table.sort(entry.pages, function(a, b)
        return a.frame.LayoutOrder < b.frame.LayoutOrder
    end)
    for index, page in ipairs(entry.pages) do
        page.index = index
    end
end

-- Returns every adopted frame to its list Body as it was, and drops the holders.
function Pages:release()
    self:_finishSlides()
    for _, entry in pairs(self._types) do
        for _, page in ipairs(entry.pages) do
            for _, connection in ipairs(page.connections) do
                connection:Disconnect()
            end
            if page.body then
                page.body.Visible = page.bodyWasOpen
                page.toggle.Visible = true
                if page.arrow then
                    page.arrow.Visible = true
                end
            end
            page.frame.Parent = entry.body
            page.holder:Destroy()
        end
    end
    self._types = {}
    self.active = nil
end

function Pages:shown(typeKey)
    local shown = {}
    local entry = self._types[typeKey]
    if not entry then
        return shown
    end
    for _, page in ipairs(entry.pages) do
        if page.frame.Visible then
            table.insert(shown, page)
        end
    end
    return shown
end

-- Ends any running slide: every holder back at the origin, a leaving page hidden.
function Pages:_finishSlides()
    for _, slide in ipairs(self._slides) do
        slide.tween:Cancel()
        slide.holder.Position = ORIGIN
        if slide.leaving then
            slide.holder.Visible = false
        end
    end
    self._slides = {}
end

function Pages:_slide(holder, target, leaving)
    local tween = TweenService:Create(holder, self._W.deckSlide(), { Position = target })
    table.insert(self._slides, { tween = tween, holder = holder, leaving = leaving })
    if leaving then
        tween.Completed:Connect(function(playbackState)
            if playbackState ~= Enum.PlaybackState.Completed then
                return
            end
            holder.Visible = false
            holder.Position = ORIGIN
        end)
    end
    tween:Play()
end

function Pages:open(page, direction, animate)
    local outgoing = self.active
    if outgoing == page then
        return
    end
    self:_finishSlides()
    self.active = page

    local slides = animate and outgoing ~= nil and page ~= nil
    if outgoing then
        if slides then
            self:_slide(outgoing.holder, UDim2.new(-direction, 0, 0, 0), true)
        else
            outgoing.holder.Visible = false
        end
    end
    if not page then
        return
    end

    page.holder.Visible = true
    if slides then
        page.holder.Position = UDim2.new(direction, 0, 0, 0)
        self:_slide(page.holder, ORIGIN, false)
    else
        page.holder.Position = ORIGIN
    end

    if page.height then
        self._callbacks.onHeight(page.height)
    end
    -- Read once here too: the AbsoluteSize signal stays silent when the hidden size was
    -- already right.
    task.spawn(function()
        task.wait()
        self:_measure(page)
    end)
end

return Pages
