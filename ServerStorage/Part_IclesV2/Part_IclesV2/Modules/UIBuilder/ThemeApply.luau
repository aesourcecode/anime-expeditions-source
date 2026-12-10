--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeApply  -  live theme changes. Loaded by UIBuilder/init.luau; adds UpdateTheme, SnapshotTheme
    and RestoreTheme to UIBuilder.
    UpdateTheme takes the saved theme values (nil = unchanged), runs Constants.refresh(), lays a new
    layout in place (Relayout's slots, then TypeScale's roles), then repaints in two steps: a walk
    moves text and frames no registry knows from an old role colour to the new one, then the
    registered instances are painted from their roles. The order matters: the walk goes by colour
    alone, and a new panel colour can equal an old text colour, so the repaint puts right what the
    walk did to a registered instance. Image tints are never matched: a themed icon registers its own
    repaint (W.paint, or the repaints list). What no slot carries (Classic, a widget built otherwise
    in another structure) still needs a rebuild.
]]

local C = require(script.Parent.Constants)
local ThemeSchema = require(script.Parent.ThemeSchema)
local TypeScale = require(script.Parent.TypeScale)
local Skin = require(script.Parent.Skin)
local Relayout = require(script.Parent.Relayout)
local UISound = require(script.Parent.UISound)
local T = C.T

-- Roles the walk follows, by priority: text in a colour two roles shared follows the
-- earlier role.
local TEXT_ROLES = {
    "TextPrimary",
    "TextHeading",
    "TextLabel",
    "TextSecondary",
    "TextDisabled",
    "Accent",
    "Success",
    "Warning",
    "Danger"
}

-- Colours are stored at 8 bits; anything closer than half a step is the same colour.
local SAME_COLOR = 0.002

local function sameColor(first, second)
    return math.abs(first.R - second.R) < SAME_COLOR
        and math.abs(first.G - second.G) < SAME_COLOR
        and math.abs(first.B - second.B) < SAME_COLOR
end

-- Drops destroyed instances from a registry list; `key` names the instance field of table
-- entries.
local function sweepDead(list, key)
    local kept = 1
    for index = 1, #list do
        local entry = list[index]
        local inst = key and entry[key] or entry
        if inst and inst.Parent then
            list[kept] = entry
            kept += 1
        end
    end
    for index = kept, #list do
        list[index] = nil
    end
end

-- { old, new } pairs for the text roles whose colour changed.
local function changedTextRoles(before)
    local remap = {}
    for _, role in ipairs(TEXT_ROLES) do
        local old = before[role]
        local claimed = false
        for _, pair in ipairs(remap) do
            if sameColor(pair.old, old) then
                claimed = true
                break
            end
        end
        if not claimed and not sameColor(old, T[role]) then
            table.insert(remap, { old = old, new = T[role] })
        end
    end
    return remap
end

local function remapColor(color, remap)
    for _, pair in ipairs(remap) do
        if sameColor(color, pair.old) then
            return pair.new
        end
    end
    return nil
end

-- Moves every text and accent-coloured frame from an old role colour to the new one.
-- Skipped: `_noColorRemap` (a user colour, a compositing layer, white on a fill) and
-- frames under a UIGradient.
local function remapDescendants(screenGui, remap)
    for _, desc in ipairs(screenGui:GetDescendants()) do
        local isText = desc:IsA("TextLabel") or desc:IsA("TextButton") or desc:IsA("TextBox")
        -- Skin's readable colour goes before the walk reads the text's own.
        local own = isText and Skin.ownTextColor(desc)
        if desc:GetAttribute("_noColorRemap") then
            continue
        end
        if isText then
            local text = remapColor(own, remap)
            if text then
                desc.TextColor3 = text
            end
            if desc:IsA("TextBox") then
                local placeholder = remapColor(desc.PlaceholderColor3, remap)
                if placeholder then
                    desc.PlaceholderColor3 = placeholder
                end
            end
        elseif desc:IsA("Frame") or desc:IsA("ScrollingFrame") then
            local fill = remapColor(desc.BackgroundColor3, remap)
            if fill and not desc:FindFirstChildOfClass("UIGradient") then
                desc.BackgroundColor3 = fill
            end
        end
    end
end

return function(UIBuilder, W)
    local function repaintRegistered(themed)
        for _, stroke in ipairs(themed.strokes) do
            stroke.Color = T.Border
            stroke.Transparency = T.BorderAlpha
        end
        for _, panel in ipairs(themed.panels) do
            panel.BackgroundColor3 = T.PanelBg
            -- Modal dialogs stay solid whatever the theme's see-through.
            if not panel:GetAttribute("_opaquePanel") then
                panel.BackgroundTransparency = T.PanelAlpha
            end
        end
        for _, blob in ipairs(themed.blobs) do
            blob.BackgroundColor3 = T.BlobBg
            blob.BackgroundTransparency = T.BlobAlpha
        end
        for _, fill in ipairs(themed.fills) do
            fill.BackgroundColor3 = T.SliderFill
        end
        for _, scrollbar in ipairs(themed.scrollbars) do
            scrollbar.ScrollBarImageColor3 = T.ScrollBar
        end
        for _, entry in ipairs(themed.roles) do
            entry.inst[entry.prop] = T[entry.role]
        end
        -- After strokes: a toggle's outline depends on its state.
        for _, toggle in ipairs(themed.toggles) do
            W.paintToggle(toggle)
        end

        -- WidgetAxis.trackAxis registers { btn, color, selBg }; the button's `_selected`
        -- picks the selected paint.
        for _, entry in ipairs(themed.axisButtons) do
            local button = entry.btn
            if button.Parent then
                W.paintAxisButton(button, entry.color, entry.selBg, button:GetAttribute("_selected") == true)
            end
        end
        for _, entry in ipairs(themed.axisColored) do
            if entry.inst and entry.inst.Parent then
                local color = T["Axis" .. (entry.axis or "X")]
                if color then
                    entry.inst[entry.prop] = color
                end
            end
        end
        for _, dot in ipairs(themed.evenDots) do
            dot.BackgroundColor3 = dot:GetAttribute("_even") and T.BrightGold or T.DarkGold
        end
        -- Widgets that paint from T themselves (deck tabs, tray chips, the workspace
        -- bar).
        for _, repaint in ipairs(themed.repaints) do
            pcall(repaint)
        end
        -- Last: the background images and Custom's layers draw over the colours just put
        -- back.
        Skin.invalidate()
        Skin.apply(themed)
        UISound.refresh()
    end

    -- panelAlpha and blobAlpha are saved with the theme and drawn by the Classic mode
    -- only. Argument 10 (font scale) is accepted and ignored: text sizes come from the
    -- theme's text size.
    function UIBuilder:UpdateTheme(
        accent,
        background,
        slider,
        panelAlpha,
        blobAlpha,
        fontName,
        textAccent,
        blobColor,
        scrollBarColor,
        _fontScale,
        bgImage,
        bgImageTransparency
    )
        local themed = W.getThemed()
        for _, name in ipairs({
            "strokes",
            "panels",
            "blobs",
            "fills",
            "scrollbars",
            "toggles",
            "panelImages",
            "evenDots"
        }) do
            sweepDead(themed[name])
        end
        sweepDead(themed.roles, "inst")
        sweepDead(themed.surfaces, "inst")
        for overlay in pairs(themed.overlayPanel) do
            if not overlay.Parent then
                themed.overlayPanel[overlay] = nil
            end
        end

        local before = {}
        for _, role in ipairs(TEXT_ROLES) do
            before[role] = T[role]
        end

        if accent then
            T.InputAccent = accent
        end
        if background then
            T.InputBg = background
        end
        if slider then
            T.InputSlider = slider
        end
        if blobColor then
            T.InputBlob = blobColor
        end
        if scrollBarColor then
            T.InputScrollBar = scrollBarColor
        end
        if textAccent then
            T.TextAccent = textAccent
        end
        if panelAlpha ~= nil then
            T.InputPanelAlpha = panelAlpha
        end
        if blobAlpha ~= nil then
            T.InputBlobAlpha = blobAlpha
        end
        if bgImage ~= nil then
            T.BgImage = bgImage
        end
        if bgImageTransparency ~= nil then
            T.BgImageTransparency = bgImageTransparency
        end

        local fontChanged = false
        if fontName and fontName ~= T.Font.Name then
            local font = ThemeSchema.fontEnum(fontName)
            if font then
                T.Font = font
                fontChanged = true
            end
        end

        C.refresh()

        -- A new layout is laid before the colours, so Skin draws on the new sizes.
        -- Compared with the layout last laid, not the one before this call: a caller may
        -- have refreshed Constants (ThemeStore.apply).
        local screenGui = self._screenGui
        local relaidOut = false
        if screenGui and C.layoutKey() ~= self._laidKey then
            Relayout.run()
            TypeScale.reapply(screenGui)
            self._laidKey = C.layoutKey()
            relaidOut = true
        end

        -- Before the registered repaint, never after it: see the header.
        if screenGui then
            local remap = changedTextRoles(before)
            if #remap > 0 then
                remapDescendants(screenGui, remap)
            end
        end
        repaintRegistered(themed)
        if fontChanged and screenGui and not relaidOut then
            TypeScale.reapply(screenGui)
        end
    end

    function UIBuilder:SnapshotTheme()
        return {
            Accent = T.InputAccent,
            Background = T.InputBg,
            Slider = T.InputSlider,
            Blob = T.InputBlob,
            ScrollBar = T.InputScrollBar,
            TextAccent = T.TextAccent,
            PanelAlpha = T.InputPanelAlpha,
            BlobAlpha = T.InputBlobAlpha,
            Font = T.Font,
            BgImage = T.BgImage,
            BgImageTransparency = T.BgImageTransparency,
            -- The rest of the theme (ThemeSchema); documents are replaced whole, never
            -- edited in place.
            Doc = T.Doc
        }
    end

    function UIBuilder:RestoreTheme(snapshot)
        T.Doc = snapshot.Doc or T.Doc
        self:UpdateTheme(
            snapshot.Accent,
            snapshot.Background,
            snapshot.Slider,
            snapshot.PanelAlpha,
            snapshot.BlobAlpha,
            snapshot.Font.Name,
            snapshot.TextAccent,
            snapshot.Blob,
            snapshot.ScrollBar,
            nil,
            snapshot.BgImage or "",
            snapshot.BgImageTransparency or 1
        )
    end
end
