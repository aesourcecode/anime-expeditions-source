--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    TransformMenu  -  the "Transform as ..." popup beside the HUD Transform button: one row per rig
    type plus a full-screen transparent backdrop that closes it. ToolWiring positions it under the
    caret and dispatches Actions.TransformSelectionAs<Kind>.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T

local TransformMenu = {}

local KINDS = {
    { kind = "Lightning", label = "Transform as Lightning" },
    { kind = "CameraShake", label = "Transform as Camera Shake" },
    { kind = "Rocks", label = "Transform as Rocks" },
    { kind = "Rope", label = "Transform as Rope" },
    { kind = "Distortion", label = "Transform as Distortion" },
    { kind = "Container", label = "Transform as Container" },
    { kind = "Matte", label = "Transform as Matte" },
    { kind = "Force", label = "Transform as Force" },
    { kind = "Reactor", label = "Transform as Reactor" }
}

function TransformMenu.build(screenGui)
    local backdrop = Instance.new("TextButton")
    backdrop.Name = "TransformMenuBackdrop"
    backdrop.BackgroundTransparency = 1
    backdrop.Text = ""
    backdrop.Size = UDim2.new(1, 0, 1, 0)
    backdrop.ZIndex = 29
    backdrop.Visible = false
    backdrop.Parent = screenGui
    local items = {}
    if not C.MODE.Structure.Classic then
        -- ToolWiring reads the menu's width from its Size when it places it.
        local menu = W.makeMenu(screenGui, "TransformMenu", PanelSizes.of("TransformMenu"))
        menu.ZIndex = 30
        for index, entry in ipairs(KINDS) do
            local item = W.makeMenuItem(menu, "TransformAs" .. entry.kind, entry.label, index)
            item.ZIndex = 31
            items[entry.kind] = item
        end
        return { Frame = menu, Backdrop = backdrop, Items = items }
    end
    local frame = Instance.new("Frame")
    frame.Name = "TransformMenu"
    frame.BackgroundColor3 = T.BlobBg
    frame.BackgroundTransparency = 0
    frame:SetAttribute("_opaqueBlob", true)
    frame.Size = UDim2.new(0, 170, 0, 0)
    frame.AutomaticSize = Enum.AutomaticSize.Y
    frame.ZIndex = 30
    frame.Visible = false
    frame.Parent = screenGui
    W.addCorner(frame)
    W.addStroke(frame)
    W.addPadding(frame, 4, 4, 4, 4)
    W.addListLayout(frame, 2)
    table.insert(W.getThemed().blobs, frame)
    for i, entry in ipairs(KINDS) do
        local btn = W.makeButton("TransformAs" .. entry.kind, frame, entry.label, UDim2.new(1, 0, 0, 20), T.MutedGold)
        btn.TextSize = 10
        btn.LayoutOrder = i
        btn.ZIndex = 31
        items[entry.kind] = btn
    end
    return { Frame = frame, Backdrop = backdrop, Items = items }
end

return TransformMenu
