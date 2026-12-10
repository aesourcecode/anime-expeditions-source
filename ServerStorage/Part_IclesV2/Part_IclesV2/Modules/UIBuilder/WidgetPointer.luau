--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetPointer  -  whether the cursor can actually reach a GuiObject. Loaded by Widgets.luau; adds:
      Widgets.pointerBlocked(object, point) -> true when something else of this UI is drawn over
          `object` at the cursor: another panel, a popup, an open option list. `point` (screen
          pixels) stands in for the cursor, for checks; the plugin never passes it.
    The engine sends MouseEnter and wheel input to an object under the cursor even while something
    is drawn over it. Every hover and wheel reaction of the plugin asks this first: rows and fields
    (WidgetHover), dropdowns, menu items, deck tabs, resize handles, checklist rows, the toolbar and
    the Inventory's tiles (UIBuilder.pointerBlocked). A new hover handler must do the same.
    The order comes from the engine's own hit test, front to back. `object`, its descendants and its
    ancestors never block it; of the rest only what draws something counts.
]]

local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")

-- True when the object itself paints pixels (its children are hit-tested on their own).
local function drawsSomething(object)
    if object.BackgroundTransparency < 1 then
        return true
    end
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        return object.Text ~= "" and object.TextTransparency < 1
    end
    if object:IsA("ImageLabel") or object:IsA("ImageButton") then
        return object.Image ~= "" and object.ImageTransparency < 1
    end
    return object:IsA("ViewportFrame")
end

return function(Widgets)
    function Widgets.pointerBlocked(object, point)
        local gui = object:FindFirstAncestorOfClass("ScreenGui")
        if not gui then
            return false
        end
        local mouse = point or UserInputService:GetMouseLocation()
        local found, hits = pcall(CoreGui.GetGuiObjectsAtPosition, CoreGui, mouse.X, mouse.Y)
        if not found then
            return false
        end
        for _, hit in ipairs(hits) do
            if hit == object or hit:IsDescendantOf(object) then
                return false
            end
            if hit:IsDescendantOf(gui) and not object:IsDescendantOf(hit) and drawsSomething(hit) then
                return true
            end
        end
        return false
    end
end
