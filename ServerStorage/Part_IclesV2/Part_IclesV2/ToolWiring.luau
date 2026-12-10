--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The toolbar buttons (Emit, Transform, Insert Script, Forge Convert) and the "Transform as ..."
    menu, wired to their Actions. (ctx, UI, Connections, Actions, deps), from init.server.lua.
    Runs after ctx.doEmitOnce is set: Actions.EmitNow goes through it.
]]

return function(ctx, UI, Connections, Actions, deps)
    local insertScript = deps.insertScript
    local ForgeConverter = deps.ForgeConverter
    local Widgets = deps.Widgets

    Connections["Emit"] = UI.EmitButton.Activated:Connect(function()
        Actions.EmitNow.handler(ctx)
    end)

    Connections["Transform"] = UI.TransformButton.Activated:Connect(function()
        Actions.TransformSelection.handler(ctx)
    end)

    if UI.Insert then
        Connections["InsertScript"] = UI.Insert.Activated:Connect(function()
            insertScript()
        end)
    end

    require(script.Parent.ForgeConvertWiring)(ctx, { ForgeConverter = ForgeConverter, Widgets = Widgets })

    -- The caret toggles it, the backdrop closes it, its rows run the TransformAs actions.
    local menu = UI.TransformMenu
    if menu and UI.TransformMenuButton then
        local MENU_W = menu.Frame.Size.X.Offset
        local function hideMenu()
            menu.Frame.Visible = false
            menu.Backdrop.Visible = false
            UI.TransformMenuButton.Text = "\u{25BC}"
        end
        local function showMenu()
            local btn = UI.TransformMenuButton
            local scale = (UI.UIScale and UI.UIScale.Scale) or 1
            local x = btn.AbsolutePosition.X / scale
            local y = (btn.AbsolutePosition.Y + btn.AbsoluteSize.Y + 2) / scale
            local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
            if viewport then
                x = math.clamp(x, 0, viewport.X / scale - MENU_W)
                y = math.min(y, viewport.Y / scale - 120)
            end
            menu.Frame.Position = UDim2.new(0, x, 0, y)
            menu.Backdrop.Visible = true
            menu.Frame.Visible = true
            UI.TransformMenuButton.Text = "\u{25B2}"
        end
        Connections["TransformMenu"] = UI.TransformMenuButton.Activated:Connect(function()
            if menu.Frame.Visible then
                hideMenu()
            else
                showMenu()
            end
        end)
        Connections["TransformMenuBackdrop"] = menu.Backdrop.Activated:Connect(hideMenu)
        for kind, btn in pairs(menu.Items) do
            Connections["TransformAs" .. kind] = btn.Activated:Connect(function()
                hideMenu()
                local action = Actions["TransformSelectionAs" .. kind]
                if action then
                    action.handler(ctx)
                end
            end)
        end
        -- SelectionHandler calls this after it sets TransformButton.Visible. A row shows
        -- only for a type the selection could become (Actions/TransformAs appliesTo: an
        -- Attachment takes Container alone), the caret only when a row shows.
        ctx.updateTransformMenu = function()
            hideMenu()
            local visible = UI.TransformButton.Visible
            if UI.TransformRow then
                UI.TransformRow.Visible = visible
            end
            local anyApplies = false
            for kind, menuRow in pairs(menu.Items) do
                local action = Actions["TransformSelectionAs" .. kind]
                local applies = action ~= nil and action.appliesTo ~= nil and action.appliesTo(ctx)
                menuRow.Visible = applies
                if applies then
                    anyApplies = true
                end
            end
            UI.TransformMenuButton.Visible = visible and anyApplies
        end
    end
end
