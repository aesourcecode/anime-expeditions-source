--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Workspaces  -  virtual screens for plugin UI drawn over the viewport.
    A workspace holds windows: another plugin's overlay (a ScreenGui in CoreGui, or in a plugin's
    Folder there) or one top-level panel of this plugin. Every showing window belongs to the active
    workspace. Leaving one records what is showing and slides it off to the side; entering one
    slides its members back. Default keys (rebound in the Shortcuts panel; Shortcuts/WorkspaceKeys):
      "/" next (wraps; makes one when there is only one), Shift + "/" send the hovered window to
      the next, "=" new after the current, "-" merge into the left one, "H" hide or show the bar
    One empty workspace may exist at a time. The bar at the top (UIBuilder/WorkspaceBar) lists them
    once there is more than one.
    Mutates OTHER plugins' LIVE ScreenGuis: Enabled, and their top-level GuiObjects' Position for
    the length of a slide (put back after). Mutates this plugin's LIVE panels' Position only: a panel
    on another workspace is parked off-screen and marked `_workspaceParked`; Visible is never
    touched, as it means "open" to the rest of the plugin. A parked panel something else moves is
    back on screen. stop() and Unloading put back everything hidden. Studio's own overlays, this
    plugin's helper GUIs and docked windows are never touched.
      start(plugin), stop(), setEnabled(on), bringHere(gui) -> boolean, goTo(index), next(), new(),
      mergeLeft(), sendHovered(), refreshTheme(), run(name) (a WorkspaceKeys action)
    Cross-file: init.server.lua calls start() once setup passes its auth gate, and bringHere() from
    the toolbar click; SettingsToggles drives setEnabled(). Widgets.resolveOverlap skips a
    `_workspaceParked` panel, or its clamp would pull it back. UIBuilder/PanelPush neither writes
    nor counts one (isParked tells it by Position). Widgets.attachPanelBackground's image
    (OWN_BACKGROUND) follows its panel and is never a window.
]]

local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local WorkspaceBar = require(script.Parent.UIBuilder.WorkspaceBar)
local Motion = require(script.Parent.UIBuilder.Motion)
local WorkspaceKeys = require(script.Parent.Shortcuts.WorkspaceKeys)

local Workspaces = {}

-- Overlays Studio itself owns (tool handles, view selector, annotations).
local STUDIO_OVERLAYS = {
    RobloxGui = true,
    ViewSelectorScreenGui = true,
    DraggerUI = true,
    TransformTempAdornments = true,
    LightGuides = true,
    PlaceAnnotations = true,
    Gen3d = true,
    PathEditFolder = true
}
-- Only the main UI's panels move between workspaces; banners and hosts stay put.
local OWN_PREFIX = "PartIcles"
local OWN_MAIN = "PartIclesUI"
local OWN_BACKGROUND = "PanelBackgroundImage"
local INDICATOR_NAME = WorkspaceBar.NAME
local PARKED_ATTRIBUTE = "_workspaceParked"
-- How many screens away a parked panel rests (one would let a wide panel peek in).
local PARKED_SCREENS = 3

local SLIDE_SECONDS = 0.22
local function slideInfo()
    return Motion.info(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end
local DRAW_SCAN_LIMIT = 300

local workspaces = { { members = {} } }
local activeIndex = 1
-- Windows this module has put away. An overlay maps to true; a panel maps to its record {
-- home, parked, settled, tween } (home = its Position on screen, parked = where it
-- rests).
local hidden = {}
local busy = false
local enabled = true
local started = false
local inputConnection = nil
local indicator = nil
local barHidden = false

local function drawsItself(object)
    if object.BackgroundTransparency < 1 then
        return true
    end
    if object:IsA("ImageLabel") or object:IsA("ImageButton") then
        return object.Image ~= "" and object.ImageTransparency < 1
    end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        return object.Text ~= "" and object.TextTransparency < 1
    end
    return object:IsA("ViewportFrame")
end

local function drawsAnything(parent, budget)
    for _, child in ipairs(parent:GetChildren()) do
        if budget.left <= 0 then
            return false
        end
        budget.left -= 1
        if child:IsA("GuiObject") and child.Visible then
            if drawsItself(child) or drawsAnything(child, budget) then
                return true
            end
        end
    end
    return false
end

local function isShowing(gui)
    if not gui.Enabled then
        return false
    end
    return drawsAnything(gui, { left = DRAW_SCAN_LIMIT })
end

-- Parked only while it rests where this module left it; moved by anything else, it is
-- back.
local function isParked(panel)
    local record = hidden[panel]
    if not record then
        return false
    end
    if not record.settled or panel.Position == record.parked then
        return true
    end
    hidden[panel] = nil
    panel:SetAttribute(PARKED_ATTRIBUTE, nil)
    return false
end

local function isShowingPanel(panel)
    if not panel:IsA("GuiObject") or panel.Name == OWN_BACKGROUND then
        return false
    end
    if not panel.Visible or isParked(panel) then
        return false
    end
    return drawsItself(panel) or drawsAnything(panel, { left = DRAW_SCAN_LIMIT })
end

local function isManageable(gui)
    local name = gui.Name
    if name == INDICATOR_NAME then
        return false
    end
    if string.sub(name, 1, #OWN_PREFIX) == OWN_PREFIX then
        return name == OWN_MAIN
    end
    return true
end

-- Overlays, and this plugin's panels one by one; protected instances fail the pcall.
local function showingWindows()
    local found = {}
    local function consider(gui)
        if not gui:IsA("ScreenGui") or not isManageable(gui) then
            return
        end
        if gui.Name ~= OWN_MAIN then
            if isShowing(gui) then
                table.insert(found, gui)
            end
            return
        end
        if not gui.Enabled then
            return
        end
        for _, panel in ipairs(gui:GetChildren()) do
            if isShowingPanel(panel) then
                table.insert(found, panel)
            end
        end
    end
    for _, child in ipairs(CoreGui:GetChildren()) do
        pcall(function()
            if STUDIO_OVERLAYS[child.Name] then
                return
            end
            if child:IsA("ScreenGui") then
                consider(child)
            elseif child:IsA("Folder") then
                for _, inner in ipairs(child:GetDescendants()) do
                    consider(inner)
                end
            end
        end)
    end
    return found
end

-- Offset that carries a ScreenGui's content one full screen sideways, in its own units.
local function slideDistance(gui)
    local scale = 1
    local uiScale = gui:FindFirstChildOfClass("UIScale")
    if uiScale and uiScale.Scale > 0 then
        scale = uiScale.Scale
    end
    return gui.AbsoluteSize.X / scale
end

local function topLevelObjects(gui)
    local objects = {}
    for _, child in ipairs(gui:GetChildren()) do
        if child:IsA("GuiObject") then
            table.insert(objects, child)
        end
    end
    return objects
end

-- Mutates the LIVE panel's Position.
local function parkPanel(panel, direction)
    local gui = panel:FindFirstAncestorOfClass("ScreenGui")
    if not gui then
        return
    end
    local home = panel.Position
    local step = slideDistance(gui) * direction
    local record =
        { home = home, parked = home + UDim2.fromOffset(step * PARKED_SCREENS, 0), settled = false, tween = nil }
    hidden[panel] = record
    panel:SetAttribute(PARKED_ATTRIBUTE, true)
    record.tween = TweenService:Create(panel, slideInfo(), { Position = home + UDim2.fromOffset(step, 0) })
    record.tween:Play()
    task.delay(Motion.seconds(SLIDE_SECONDS) + 0.03, function()
        if hidden[panel] ~= record then
            return
        end
        panel.Position = record.parked
        -- Kept as stored (whole pixels), so isParked compares it with itself, not a
        -- UI-scaled value.
        record.parked = panel.Position
        record.settled = true
    end)
end

local function unparkPanel(panel, direction)
    local record = hidden[panel]
    if not isParked(panel) then
        return
    end
    hidden[panel] = nil
    panel:SetAttribute(PARKED_ATTRIBUTE, nil)
    if record.tween then
        record.tween:Cancel()
    end
    local gui = panel:FindFirstAncestorOfClass("ScreenGui")
    if not gui then
        return
    end
    panel.Position = record.home + UDim2.fromOffset(slideDistance(gui) * direction, 0)
    TweenService:Create(panel, slideInfo(), { Position = record.home }):Play()
end

-- direction: -1 left, 1 right. An overlay's objects slide, then it is disabled and their
-- Positions put back; a panel is parked.
local function slideOut(gui, direction)
    if not gui:IsA("ScreenGui") then
        parkPanel(gui, direction)
        return
    end
    pcall(function()
        local objects = topLevelObjects(gui)
        local distance = slideDistance(gui) * direction
        local home = {}
        for _, object in ipairs(objects) do
            home[object] = object.Position
            TweenService:Create(object, slideInfo(), { Position = object.Position + UDim2.fromOffset(distance, 0) })
                :Play()
        end
        hidden[gui] = true
        task.delay(Motion.seconds(SLIDE_SECONDS) + 0.03, function()
            pcall(function()
                if hidden[gui] then
                    gui.Enabled = false
                end
                for object, position in pairs(home) do
                    if object.Parent then
                        object.Position = position
                    end
                end
            end)
        end)
    end)
end

-- An overlay is enabled with its objects off to that side, then they slide home.
local function slideIn(gui, direction)
    if not gui:IsA("ScreenGui") then
        unparkPanel(gui, direction)
        return
    end
    pcall(function()
        local objects = topLevelObjects(gui)
        local distance = slideDistance(gui) * direction
        hidden[gui] = nil
        for _, object in ipairs(objects) do
            local home = object.Position
            object.Position = home + UDim2.fromOffset(distance, 0)
            TweenService:Create(object, slideInfo(), { Position = home }):Play()
        end
        gui.Enabled = true
    end)
end

local function removeMember(gui, exceptWorkspace)
    for _, workspaceEntry in ipairs(workspaces) do
        if workspaceEntry ~= exceptWorkspace then
            local index = table.find(workspaceEntry.members, gui)
            if index then
                table.remove(workspaceEntry.members, index)
            end
        end
    end
end

local function refreshIndicator()
    if not indicator then
        return
    end
    WorkspaceBar.refresh(indicator, #workspaces, activeIndex, not barHidden, Workspaces.goTo)
end

-- In the themed repaints of every UI build (UIBuilder/init), so a theme change repaints
-- the bar.
function Workspaces.refreshTheme()
    refreshIndicator()
end

local function captureActive()
    local showing = showingWindows()
    local current = workspaces[activeIndex]
    current.members = showing
    for _, gui in ipairs(showing) do
        hidden[gui] = nil
        removeMember(gui, current)
    end
    return showing
end

-- direction 1 moves to the right-hand screen (content exits left), -1 to the left.
local function travel(targetIndex, direction, showing)
    busy = true
    for _, gui in ipairs(showing) do
        slideOut(gui, -direction)
    end
    activeIndex = targetIndex
    for _, gui in ipairs(workspaces[targetIndex].members) do
        if gui.Parent and hidden[gui] then
            slideIn(gui, direction)
        end
    end
    refreshIndicator()
    task.delay(Motion.seconds(SLIDE_SECONDS) + 0.06, function()
        busy = false
    end)
end

-- True when none of a parked workspace's overlays is still waiting to come back.
local function isParkedEmpty(entry)
    for _, gui in ipairs(entry.members) do
        if gui.Parent and hidden[gui] then
            return false
        end
    end
    return true
end

local function otherEmptyIndex()
    for index, entry in ipairs(workspaces) do
        if index ~= activeIndex and isParkedEmpty(entry) then
            return index
        end
    end
    return nil
end

-- One empty workspace may stay behind; if another exists, the active one is dropped as it
-- is left, shifting later indexes down by one.
local function leaveFor(targetIndex, direction)
    local showing = captureActive()
    if #showing == 0 and otherEmptyIndex() then
        table.remove(workspaces, activeIndex)
        if targetIndex > activeIndex then
            targetIndex -= 1
        end
    end
    travel(targetIndex, direction, showing)
end

function Workspaces.goTo(targetIndex)
    if busy or not enabled then
        return
    end
    if targetIndex == activeIndex or not workspaces[targetIndex] then
        return
    end
    leaveFor(targetIndex, targetIndex > activeIndex and 1 or -1)
end

-- Wraps to the first, sliding the same way; with one workspace, makes a new one.
function Workspaces.next()
    if busy or not enabled then
        return
    end
    if #workspaces < 2 then
        Workspaces.new()
        return
    end
    leaveFor(activeIndex % #workspaces + 1, 1)
end

-- Adds an empty workspace after the active one and moves to it; nothing to do when
-- nothing is showing. Another empty workspace is removed first.
function Workspaces.new()
    if busy or not enabled then
        return
    end
    local showing = captureActive()
    if #showing == 0 then
        return
    end
    local staleIndex = otherEmptyIndex()
    if staleIndex then
        table.remove(workspaces, staleIndex)
        if staleIndex < activeIndex then
            activeIndex -= 1
        end
    end
    table.insert(workspaces, activeIndex + 1, { members = {} })
    travel(activeIndex + 1, 1, showing)
end

-- Merges the active workspace into the left one: what shows stays, the left one's
-- overlays slide in, and the emptied one is removed.
function Workspaces.mergeLeft()
    if busy or not enabled or activeIndex <= 1 then
        return
    end
    local showing = captureActive()
    local target = workspaces[activeIndex - 1]
    busy = true
    for _, gui in ipairs(target.members) do
        if gui.Parent and hidden[gui] then
            slideIn(gui, -1)
        end
    end
    for _, gui in ipairs(showing) do
        table.insert(target.members, gui)
    end
    table.remove(workspaces, activeIndex)
    activeIndex -= 1
    refreshIndicator()
    task.delay(Motion.seconds(SLIDE_SECONDS) + 0.06, function()
        busy = false
    end)
end

-- Brings an overlay hidden on another workspace here; false when this module did not hide
-- it. For this plugin's UI with no panel here, every parked panel comes, true if an open
-- one did.
function Workspaces.bringHere(gui)
    if not gui then
        return false
    end
    if gui.Name ~= OWN_MAIN then
        if not hidden[gui] then
            return false
        end
        removeMember(gui, nil)
        slideIn(gui, 1)
        return true
    end

    local parked = {}
    local anyOpen = false
    for _, panel in ipairs(gui:GetChildren()) do
        if panel:IsA("GuiObject") then
            if isShowingPanel(panel) then
                return false
            end
            if isParked(panel) then
                table.insert(parked, panel)
                if panel.Visible then
                    anyOpen = true
                end
            end
        end
    end
    for _, panel in ipairs(parked) do
        removeMember(panel, nil)
        slideIn(panel, 1)
    end
    return anyOpen
end

local function contains(object, point)
    local origin = object.AbsolutePosition
    local size = object.AbsoluteSize
    return point.X >= origin.X and point.Y >= origin.Y and point.X <= origin.X + size.X and point.Y <= origin.Y + size.Y
end

local function drawsAt(parent, point, budget)
    for _, child in ipairs(parent:GetChildren()) do
        if budget.left <= 0 then
            return false
        end
        budget.left -= 1
        if child:IsA("GuiObject") and child.Visible then
            if drawsItself(child) and contains(child, point) then
                return true
            end
            if drawsAt(child, point, budget) then
                return true
            end
        end
    end
    return false
end

-- This plugin's topmost panel at `point`, else the drawing overlay with the highest
-- DisplayOrder.
local function windowAt(point)
    local best = nil
    for _, window in ipairs(showingWindows()) do
        if window:IsA("ScreenGui") then
            local better = best == nil or (best:IsA("ScreenGui") and window.DisplayOrder > best.DisplayOrder)
            if better and drawsAt(window, point, { left = DRAW_SCAN_LIMIT }) then
                best = window
            end
        elseif contains(window, point) then
            local better = best == nil or best:IsA("ScreenGui") or window.ZIndex >= best.ZIndex
            if better then
                best = window
            end
        end
    end
    return best
end

function Workspaces.sendHovered()
    if busy or not enabled then
        return
    end
    local window = windowAt(UserInputService:GetMouseLocation())
    if not window then
        return
    end
    if #workspaces < 2 then
        table.insert(workspaces, { members = {} })
    end
    local target = workspaces[activeIndex % #workspaces + 1]
    busy = true
    removeMember(window, nil)
    table.insert(target.members, window)
    slideOut(window, 1)
    refreshIndicator()
    task.delay(Motion.seconds(SLIDE_SECONDS) + 0.06, function()
        busy = false
    end)
end

local function restoreAll()
    for window, record in pairs(hidden) do
        pcall(function()
            if window:IsA("ScreenGui") then
                window.Enabled = true
                return
            end
            if record.tween then
                record.tween:Cancel()
            end
            window:SetAttribute(PARKED_ATTRIBUTE, nil)
            if not record.settled or window.Position == record.parked then
                window.Position = record.home
            end
        end)
    end
    hidden = {}
    workspaces = { { members = {} } }
    activeIndex = 1
    busy = false
    refreshIndicator()
end

function Workspaces.setEnabled(on)
    enabled = on == true
    if not enabled then
        restoreAll()
    end
end

local function toggleBar()
    if not enabled then
        return
    end
    barHidden = not barHidden
    refreshIndicator()
end

-- By the names of Shortcuts/WorkspaceKeys, which the Workspace actions in Modules/Actions
-- share.
local KEY_ACTIONS = {
    next = Workspaces.next,
    send = Workspaces.sendHovered,
    new = Workspaces.new,
    merge = Workspaces.mergeLeft,
    bar = toggleBar
}

function Workspaces.run(name)
    local action = KEY_ACTIONS[name]
    if action then
        action()
    end
end

local function onInput(input, processed)
    if processed or not enabled then
        return
    end
    local name = WorkspaceKeys.match(input)
    if name then
        Workspaces.run(name)
    end
end

function Workspaces.start(pluginRef)
    if started then
        return
    end
    started = true
    indicator = WorkspaceBar.build()
    inputConnection = UserInputService.InputBegan:Connect(onInput)
    pluginRef.Unloading:Connect(Workspaces.stop)
end

function Workspaces.stop()
    if not started then
        return
    end
    started = false
    restoreAll()
    if inputConnection then
        inputConnection:Disconnect()
        inputConnection = nil
    end
    if indicator then
        indicator:Destroy()
        indicator = nil
    end
end

return Workspaces
