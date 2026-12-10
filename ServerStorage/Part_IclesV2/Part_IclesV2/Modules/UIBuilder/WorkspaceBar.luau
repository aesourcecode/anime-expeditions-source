--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WorkspaceBar  -  the small bar at the top of the viewport that lists the workspaces of
    Modules/Workspaces: one clickable number per workspace, the active one lit.
      WorkspaceBar.NAME                      the ScreenGui's name; Workspaces never treats it as a window
      WorkspaceBar.build() -> ScreenGui      in CoreGui, replacing one an earlier load left behind
      WorkspaceBar.refresh(gui, count, activeIndex, shown, onPick)
          rebuilds the numbers in the current theme colours; the bar shows only when `shown`
          and there is more than one workspace; onPick(index) runs on a click
    Modules/Workspaces owns the ScreenGui and destroys it in stop().
]]

local CoreGui = game:GetService("CoreGui")

-- The shared theme table; UIBuilder:UpdateTheme rewrites its colours in place.
local T = require(script.Parent.Constants).T

local WorkspaceBar = {}

WorkspaceBar.NAME = "PartIclesWorkspaces"

function WorkspaceBar.build()
    local stale = CoreGui:FindFirstChild(WorkspaceBar.NAME)
    if stale then
        stale:Destroy()
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = WorkspaceBar.NAME
    gui.DisplayOrder = 50
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local bar = Instance.new("Frame")
    bar.Name = "Bar"
    bar.AnchorPoint = Vector2.new(0.5, 0)
    bar.Position = UDim2.new(0.5, 0, 0, 6)
    bar.Size = UDim2.fromOffset(0, 22)
    bar.AutomaticSize = Enum.AutomaticSize.X
    bar.BackgroundColor3 = T.PanelBg
    bar.BackgroundTransparency = 0.25
    bar.BorderSizePixel = 0
    bar.Visible = false
    bar.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = bar
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 6)
    padding.PaddingRight = UDim.new(0, 6)
    padding.PaddingTop = UDim.new(0, 2)
    padding.Parent = bar
    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 2)
    layout.Parent = bar
    gui.Parent = CoreGui
    return gui
end

function WorkspaceBar.refresh(gui, count, activeIndex, shown, onPick)
    local bar = gui.Bar
    for _, child in ipairs(bar:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end
    bar.Visible = count > 1 and shown
    bar.BackgroundColor3 = T.PanelBg
    for index = 1, count do
        local button = Instance.new("TextButton")
        button.Name = tostring(index)
        button.BackgroundTransparency = 1
        button.Size = UDim2.fromOffset(18, 18)
        button.Font = index == activeIndex and Enum.Font.GothamBold or Enum.Font.Gotham
        button.TextSize = 12
        button.Text = tostring(index)
        button.TextColor3 = index == activeIndex and T.BrightGold or T.MutedGold
        button.LayoutOrder = index
        button.Parent = bar
        button.Activated:Connect(function()
            onPick(index)
        end)
    end
end

return WorkspaceBar
