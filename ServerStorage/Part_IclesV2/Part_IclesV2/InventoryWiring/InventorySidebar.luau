--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The list picker: Inventory (the library) and Local Inventory (the user's own), each
-- with Textures, MeshFlipbooks, Assets and (local only) MeshFrames.
return function(ctx, callbacks)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder

    local _elements = {}
    local _activeMode = "remote_textures"
    local _modeButtons = {}
    -- nil in Classic; otherwise the builder shows the lists as a group switch and tabs
    -- and reports the one picked.
    local skin = UI.InvSkin

    local SKIN_GROUPS = {
        {
            title = "Library",
            modes = {
                { "remote_textures", "Textures" },
                { "remote_flipbooks", "MeshFlipbooks" },
                { "remote_assets", "Assets" }
            }
        },
        {
            title = "Local",
            modes = {
                { "local_textures", "Textures" },
                { "local_flipbooks", "MeshFlipbooks" },
                { "local_assets", "Assets" },
                { "local_meshframes", "MeshFrames" }
            }
        }
    }

    local function _getThemed()
        return UIBuilder.getThemed and UIBuilder.getThemed()
    end

    local function makeCatBtn(parent, text, lo, Th)
        local b = Instance.new("TextButton")
        b.Name = text
        b.BackgroundColor3 = Th.BlobBg
        b.BackgroundTransparency = 0.4
        b.Text = text
        b.TextColor3 = Th.MutedGold
        b.Font = Th.Font
        b.TextSize = 10
        b.Size = UDim2.new(1, 0, 0, 18)
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.LayoutOrder = lo
        b.BorderSizePixel = 0
        b.Parent = parent
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 4)
        c.Parent = b
        local s = Instance.new("UIStroke")
        s.Color = Th.Border
        s.Transparency = 0.85
        s.Thickness = 1
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.Parent = b
        local p = Instance.new("UIPadding")
        p.PaddingLeft = UDim.new(0, 6)
        p.Parent = b
        local themed = _getThemed()
        if themed then
            table.insert(themed.blobs, b)
            table.insert(themed.strokes, s)
        end
        table.insert(_elements, b)
        return b
    end

    local function makeSection(parent, groupName, order, startCollapsed, Th)
        local container = Instance.new("Frame")
        container.Name = groupName:gsub("%s+", "") .. "Sec"
        container.BackgroundTransparency = 1
        container.Size = UDim2.new(1, 0, 0, 0)
        container.AutomaticSize = Enum.AutomaticSize.Y
        container.LayoutOrder = order
        container.Parent = parent
        local cl = Instance.new("UIListLayout")
        cl.Padding = UDim.new(0, 1)
        cl.SortOrder = Enum.SortOrder.LayoutOrder
        cl.Parent = container
        local head = Instance.new("TextButton")
        head.Name = "Head"
        head.Text = ""
        head.BackgroundColor3 = Th.BlobBg
        head.BackgroundTransparency = Th.BlobAlpha
        head.Size = UDim2.new(1, 0, 0, 20)
        head.LayoutOrder = 0
        head.Parent = container
        head.BorderSizePixel = 0
        local hc = Instance.new("UICorner")
        hc.CornerRadius = UDim.new(0, 5)
        hc.Parent = head
        local hs = Instance.new("UIStroke")
        hs.Color = Th.Border
        hs.Transparency = Th.BorderAlpha
        hs.Thickness = 1
        hs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        hs.Parent = head
        local arrow = Instance.new("TextLabel")
        arrow.BackgroundTransparency = 1
        arrow.Text = startCollapsed and "\u{25B6}" or "\u{25BC}"
        arrow.TextColor3 = Th.DarkGold
        arrow.Font = Th.Font
        arrow.TextSize = 8
        arrow.Size = UDim2.new(0, 14, 1, 0)
        arrow.Position = UDim2.new(0, 3, 0, 0)
        arrow.Parent = head
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Text = groupName
        lbl.TextColor3 = Th.Gold
        lbl.Font = Th.Font
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Size = UDim2.new(1, -18, 1, 0)
        lbl.Position = UDim2.new(0, 16, 0, 0)
        lbl.Parent = head
        local body = Instance.new("Frame")
        body.Name = "Body"
        body.BackgroundTransparency = 1
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.LayoutOrder = 1
        body.Visible = not startCollapsed
        body.Parent = container
        local bl = Instance.new("UIListLayout")
        bl.Padding = UDim.new(0, 1)
        bl.SortOrder = Enum.SortOrder.LayoutOrder
        bl.Parent = body
        local bp = Instance.new("UIPadding")
        bp.PaddingLeft = UDim.new(0, 8)
        bp.PaddingRight = UDim.new(0, 4)
        bp.PaddingTop = UDim.new(0, 2)
        bp.PaddingBottom = UDim.new(0, 2)
        bp.Parent = body
        head.Activated:Connect(function()
            body.Visible = not body.Visible
            arrow.Text = body.Visible and "\u{25BC}" or "\u{25B6}"
        end)
        local themed = _getThemed()
        if themed then
            table.insert(themed.blobs, head)
            table.insert(themed.strokes, hs)
        end
        table.insert(_elements, container)
        return body
    end

    local function highlightActive()
        if skin then
            skin.setActiveList(_activeMode)
            return
        end
        local Th = UIBuilder.Theme
        for mode, btn in pairs(_modeButtons) do
            btn.TextColor3 = (mode == _activeMode) and Th.Gold or Th.MutedGold
        end
    end

    -- Only the library textures have categories; coming back to them clears that filter.
    local function pick(mode)
        _activeMode = mode
        highlightActive()
        callbacks.onModeChange(mode)
        if mode == "remote_textures" then
            callbacks.onCategorySelect(nil)
        end
    end

    -- The same seven lists as the Classic build below, in two groups.
    local function buildWithSkin()
        skin.buildLists(SKIN_GROUPS, pick)
        highlightActive()
    end

    local function build()
        Connections:removePrefix("InvSB_")
        for _, el in ipairs(_elements) do
            el:Destroy()
        end
        _elements = {}
        _modeButtons = {}
        if skin then
            buildWithSkin()
            return
        end
        local Th = UIBuilder.Theme
        local sb = UI.InvSidebar

        local invBody = makeSection(sb, "Inventory", 0, false, Th)

        local texBtn = makeCatBtn(invBody, "Textures", 0, Th)
        _modeButtons["remote_textures"] = texBtn
        Connections["InvSB_CatAll"] = texBtn.Activated:Connect(function()
            pick("remote_textures")
        end)
        local rmfBtn = makeCatBtn(invBody, "MeshFlipbooks", 1, Th)
        _modeButtons["remote_flipbooks"] = rmfBtn
        Connections["InvSB_RMF"] = rmfBtn.Activated:Connect(function()
            pick("remote_flipbooks")
        end)
        local raBtn = makeCatBtn(invBody, "Assets", 2, Th)
        _modeButtons["remote_assets"] = raBtn
        Connections["InvSB_RA"] = raBtn.Activated:Connect(function()
            pick("remote_assets")
        end)

        local localBody = makeSection(sb, "Local Inventory", 1, false, Th)

        local ltBtn = makeCatBtn(localBody, "Textures", 0, Th)
        _modeButtons["local_textures"] = ltBtn
        Connections["InvSB_LT"] = ltBtn.Activated:Connect(function()
            pick("local_textures")
        end)
        local lmfBtn = makeCatBtn(localBody, "MeshFlipbooks", 1, Th)
        _modeButtons["local_flipbooks"] = lmfBtn
        Connections["InvSB_LMF"] = lmfBtn.Activated:Connect(function()
            pick("local_flipbooks")
        end)
        local meshFramesBtn = makeCatBtn(localBody, "MeshFrames", 3, Th)
        _modeButtons["local_meshframes"] = meshFramesBtn
        Connections["InvSB_LMFR"] = meshFramesBtn.Activated:Connect(function()
            pick("local_meshframes")
        end)
        local laBtn = makeCatBtn(localBody, "Assets", 2, Th)
        _modeButtons["local_assets"] = laBtn
        Connections["InvSB_LA"] = laBtn.Activated:Connect(function()
            pick("local_assets")
        end)

        highlightActive()
    end

    return {
        build = build,
        rebuild = build,
        pick = pick,
        getActiveMode = function()
            return _activeMode
        end
    }
end
