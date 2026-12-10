--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Skin  -  draws a theme's surfaces: the background image on every panel in every mode, and in the
    Custom mode each surface's layers from ThemeSchema's custom.surfaces (fill, image, gradient,
    shadow, outline, corner) on panels, title bars, fields, buttons, toggles and scroll bars.
    Surfaces come from the Widgets registries: `panels`, `blobs` (a GuiButton is a button, else a
    field), `toggles`, `scrollbars`, and `surfaces` ({ inst, surface }), which overrides the lists' guess.
      Skin.apply(themed)             every registered surface, after ThemeApply's registered repaint;
                                     a widget is skipped while the theme it was drawn with stands
      Skin.applyAside(themed)        the same for a build kept apart (Widgets.buildAside)
      Skin.watch(screenGui, themed)  draws widgets added later, once a frame at most; animations play
                                     while that UI is shown
      Skin.background(image, panel)  a panel's overlay image: the panel layer's in Custom, else the theme's
      Skin.dressLit(inst, lit)       a segment or tab chip, from its own paint: its layers while lit
      Skin.eachSurface(themed, fn)   fn(inst, surface) for every registered widget once
      Skin.outline(stroke), Skin.ownTextColor(text), Skin.invalidate(), Skin.reset()
    What it adds is named "_Skin..." and removed when its layer goes off; what it changes beyond
    colours (corner radius, outline thickness, a scroll bar's images) it remembers and gives back.
    Animations and gradient shimmer play on ThemeClock. Text on a title bar's, field's or button's
    layers keeps a colour reaching 3:1 there, or takes the theme text colour that reads best (over an
    image, the image layer's text colour if it names one).
    What it keeps about a widget lives in its attributes (`_skin...`, RESERVED_ATTRS.md), never in a
    weak table: Roblox drops an instance from a weak-keyed table once no variable holds it.
]]

local AssetService = game:GetService("AssetService")

local C = require(script.Parent.Constants)
local ThemeSchema = require(script.Parent.ThemeSchema)
local ThemeClock = require(script.Parent.ThemeClock)
local BuildPacer = require(script.Parent.BuildPacer)
local ColorMath = require(script.Parent.ThemeModes.ColorMath)
local Invert = require(script.Parent.ThemeModes.Invert)
local T = C.T

local Skin = {}

local LAYOUTS = { "UIListLayout", "UIGridLayout", "UITableLayout", "UIPageLayout" }

-- What a surface is painted as when its fill layer is off.
local BASE = {
    panel = { color = "PanelBg", alpha = "PanelAlpha" },
    titleBar = { color = "Header" },
    field = { color = "BlobBg", alpha = "BlobAlpha" },
    button = { color = "BlobBg", alpha = "BlobAlpha" }
}

-- What a text mirror copies from its widget (drawText).
local TEXT_PROPERTIES = {
    "Text",
    "FontFace",
    "TextSize",
    "TextColor3",
    "TextXAlignment",
    "TextYAlignment",
    "TextTruncate",
    "TextWrapped",
    "RichText",
    "LineHeight"
}
-- The contrast text on a widget's layers must reach, else it takes the theme colour that
-- reads best.
local TEXT_FLOOR = 3
local READABLE_ROLES = { "OnAccent", "TextPrimary", "PanelBg" }

local version = 0
local mirrorings = 0
local imageSizes = {}
local pendingSizes = {}
local watchConnection = nil
local applyQueued = false
local lastThemed = nil

function Skin.reset()
    version += 1
    ThemeClock.reset()
    if watchConnection then
        watchConnection:Disconnect()
        watchConnection = nil
    end
    applyQueued = false
    lastThemed = nil
end

-- How Invert turns a layer colour: fill, gradient and outline as fills; shadow and image
-- colours stay.
local INVERTED_AS =
    { ["fill.color"] = "fill", ["gradient.from"] = "fill", ["gradient.to"] = "fill", ["outline.color"] = "fill" }

-- A layer the surface does not draw (ThemeSchema.SURFACE_LAYERS) reads as off.
local function layersOf(surface)
    local doc = T.Doc
    local drawsLayer = {}
    for _, layer in ipairs(ThemeSchema.SURFACE_LAYERS[surface] or {}) do
        drawsLayer[layer] = true
    end
    local out = {}
    for _, field in ipairs(ThemeSchema.SURFACE_FIELDS) do
        local layer, key = string.match(field.path, "^(%a+)%.(.+)$")
        out[layer] = out[layer] or {}
        local value = ThemeSchema.value(doc, "custom.surfaces." .. surface .. "." .. field.path)
        if C.Inversion and value and INVERTED_AS[field.path] then
            value = C.color3ToHex(Invert.color(C.hexToColor3(value), C.Inversion, INVERTED_AS[field.path]))
        end
        -- The theme's hue turn reaches every colour of a layer, as it does the roles
        -- (Constants.refresh).
        if C.HueTurn and value and field.kind == "color" then
            value = C.color3ToHex(ColorMath.turnHue(C.hexToColor3(value), C.HueTurn))
        end
        out[layer][key] = value
    end
    for layer, values in pairs(out) do
        if not drawsLayer[layer] then
            values.on = false
        end
    end
    return out
end

-- Every layer off: what a widget is drawn with to give back all the skin did to it.
local function offLayers(surface)
    local layers = layersOf(surface)
    for _, values in pairs(layers) do
        values.on = false
    end
    return layers
end

local function anyOn(layers)
    for _, layer in pairs(layers) do
        if layer.on then
            return true
        end
    end
    return false
end

local function color(hex, fallback)
    return hex and C.hexToColor3(hex) or fallback
end

-- A property's value before the skin first changed it, kept on the instance.
local function remember(inst, key, value)
    if inst:GetAttribute("_skinWas" .. key) == nil then
        inst:SetAttribute("_skinWas" .. key, value)
    end
end

local function original(inst, key)
    return inst:GetAttribute("_skinWas" .. key)
end

local function restore(inst, key)
    local value = inst:GetAttribute("_skinWas" .. key)
    if value ~= nil then
        inst[key] = value
        inst:SetAttribute("_skinWas" .. key, nil)
    end
end

local function own(inst, className, name)
    local child = inst:FindFirstChild(name)
    if child and child.ClassName == className then
        return child
    end
    child = Instance.new(className)
    child.Name = name
    child.Parent = inst
    return child
end

local function drop(inst, name)
    local child = inst:FindFirstChild(name)
    if child then
        child:Destroy()
    end
end

-- The UICorner / UIStroke the widget had before the skin, or the skin's own one.
local function modifier(inst, className, name)
    for _, child in ipairs(inst:GetChildren()) do
        if child.ClassName == className and child.Name ~= name then
            return child, false
        end
    end
    return own(inst, className, name), true
end

-- A 9-slice or a sheet needs the image's pixel size: loaded once per image as an
-- EditableImage.

local function sizeOf(id, onKnown)
    if id == "" then
        return nil
    end
    local known = imageSizes[id]
    if known ~= nil then
        return known or nil
    end
    -- Every image waiting on one probe is told when it ends (a lit chip draws outside a
    -- full apply).
    local waiting = pendingSizes[id]
    if waiting then
        table.insert(waiting, onKnown)
        return nil
    end
    pendingSizes[id] = { onKnown }
    task.spawn(function()
        local ok, editable = pcall(function()
            return AssetService:CreateEditableImageAsync(Content.fromUri(id))
        end)
        imageSizes[id] = ok and editable and editable.Size or false
        if ok and editable then
            pcall(function()
                editable:Destroy()
            end)
        end
        local callbacks = pendingSizes[id]
        pendingSizes[id] = nil
        for _, callback in ipairs(callbacks) do
            callback()
        end
    end)
    return nil
end

-- A 9-slice takes no rounding: Roblox rounds each of its nine pieces, opening gaps
-- between them.
local function cornerOf(label, radius)
    if label.ScaleType == Enum.ScaleType.Slice then
        return UDim.new(0, 0)
    end
    return radius
end

local function laySlice(label, border, size)
    border = math.min(border, math.floor(math.min(size.X, size.Y) / 2) - 1)
    label.ScaleType = Enum.ScaleType.Slice
    label.SliceCenter = Rect.new(border, border, size.X - border, size.Y - border)
    local corner = label:FindFirstChildOfClass("UICorner")
    if corner then
        corner.CornerRadius = UDim.new(0, 0)
    end
end

local function setImage(label, fields)
    local id = fields.image or ""
    local source = fields["anim.source"] or "None"
    local frames = fields["anim.frames"]
    if source == "List" and frames and frames[1] then
        id = frames[1]
    end
    label.Image = id
    label.ImageTransparency = 1 - (fields.opacity or 100) / 100
    label.ImageColor3 = color(fields.tint, Color3.new(1, 1, 1))
    -- ThemeSchema validates `scale` to its choices, each an Enum.ScaleType name.
    local scale = fields.scale or "Stretch"
    label.ScaleType = Enum.ScaleType[scale]
    label.ImageRectOffset = Vector2.zero
    label.ImageRectSize = Vector2.zero
    if scale == "Tile" then
        label.TileSize = UDim2.fromOffset(fields.tile or 128, fields.tile or 128)
    end
    -- A slice stretches until the probe has the image's size, then lays its slice if
    -- still shown.
    if scale == "Slice" then
        label.ScaleType = Enum.ScaleType.Stretch
        local border = fields.slice or 16
        local size = sizeOf(id, function()
            local measured = imageSizes[id]
            if measured and label.Image == id then
                laySlice(label, border, measured)
            end
        end)
        if size then
            laySlice(label, border, size)
        end
    end
    if source == "None" then
        ThemeClock.stop(label)
    else
        ThemeClock.image(label, {
            source = source,
            image = fields.image,
            frames = frames,
            cols = fields["anim.cols"],
            rows = fields["anim.rows"],
            count = fields["anim.count"],
            fps = fields["anim.fps"],
            loop = fields["anim.loop"]
        })
    end
end

local function imageFields(prefix)
    local fields = {}
    for _, field in ipairs(ThemeSchema.IMAGE_FIELDS) do
        local path = prefix and prefix .. field.path or ThemeSchema.backgroundPath(field.path)
        fields[field.path] = ThemeSchema.value(T.Doc, path)
    end
    return fields
end

-- A panel drawn by its image casts it from the overlay: on the clear panel a UIShadow
-- veils its inside.
local function castShadow(inst, shadow)
    if not shadow.on or inst:IsA("ScrollingFrame") then
        drop(inst, "_SkinShadow")
        return
    end
    local ui = own(inst, "UIShadow", "_SkinShadow")
    ui.Color = color(shadow.color, Color3.new(0, 0, 0))
    ui.Transparency = 1 - (shadow.opacity or 50) / 100
    ui.BlurRadius = UDim.new(0, shadow.blur or 12)
    ui.Spread = UDim2.fromOffset(shadow.spread or 0, shadow.spread or 0)
    ui.Offset = UDim2.fromOffset(shadow.x or 0, shadow.y or 4)
end

function Skin.background(image, panel)
    if T.Mode == "Custom" and ThemeSchema.imageLayerShows(T.Doc, "panel") then
        setImage(image, imageFields("custom.surfaces.panel.image."))
        castShadow(image, layersOf("panel").shadow)
    else
        drop(image, "_SkinShadow")
        -- The live image and see-through (a preview edits them before the document).
        local fields = imageFields(nil)
        fields.image = T.BgImage or ""
        fields.opacity = math.floor((1 - (T.BgImageTransparency or 1)) * 100 + 0.5)
        setImage(image, fields)
    end
    local corner = image:FindFirstChildOfClass("UICorner")
    local panelCorner = panel and panel:FindFirstChildOfClass("UICorner")
    if corner and panelCorner then
        corner.CornerRadius = cornerOf(image, panelCorner.CornerRadius)
    end
end

-- Whether nothing of the UI lies under a button or field (the Transform row over the
-- scene).
local function floating(inst)
    local panels = lastThemed and lastThemed.panels or {}
    local parent = inst.Parent
    while parent and parent:IsA("GuiObject") do
        if parent.BackgroundTransparency < 1 or table.find(panels, parent) then
            return false
        end
        parent = parent.Parent
    end
    return true
end

-- A button or field over the scene draws its see-through layers solid: they would show
-- the scene.
local function overScene(inst, surface)
    return (surface == "button" or surface == "field") and floating(inst)
end

-- The colour a surface's fill paints; its base colour while the fill layer is off.
local function fillColor(surface, layers)
    local base = BASE[surface]
    return if layers.fill.on then color(layers.fill.color, T[base.color]) else T[base.color]
end

local function drawFill(inst, surface, layers)
    if not BASE[surface] then
        return
    end
    local fill = layers.fill
    if fill.on then
        inst.BackgroundColor3 = fillColor(surface, layers)
        -- Modals stay solid as well.
        if not (inst:GetAttribute("_opaquePanel") or inst:GetAttribute("_opaqueBlob")) then
            local opacity = if overScene(inst, surface) then 100 else fill.opacity or 100
            inst.BackgroundTransparency = 1 - opacity / 100
        end
    end
end

-- A layer covers a widget: a gradient tints its text too and an image child lies over it.
-- Never on a text box (its caret) or a scrolling frame; a button's or label's text shows
-- through a mirror.
local function coverable(inst)
    return inst:IsA("GuiObject") and not inst:IsA("ScrollingFrame") and not inst:IsA("TextBox")
end

-- The colours under a widget's text as drawn: its gradient's ends, else its fill, seen
-- over the panel; nil under an image.
local function groundOf(inst)
    if inst:FindFirstChild("_SkinImage") then
        return nil
    end
    local behind = inst.BackgroundTransparency
    local gradient = inst:FindFirstChild("_SkinGradient")
    if not gradient then
        return { ColorMath.mix(inst.BackgroundColor3, T.PanelBg, behind) }
    end
    local ground = {}
    local alphas = gradient.Transparency.Keypoints
    for index, keypoint in ipairs(gradient.Color.Keypoints) do
        local alpha = alphas[index] and alphas[index].Value or 0
        table.insert(ground, ColorMath.mix(keypoint.Value, T.PanelBg, 1 - (1 - behind) * (1 - alpha)))
    end
    return ground
end

-- The widget's own text colour while it reaches TEXT_FLOOR on `ground`, else the
-- best-reading one.
local function readable(textColor, ground)
    if not ground then
        return textColor
    end
    local best, bestContrast = textColor, ColorMath.minContrast(textColor, ground)
    if bestContrast >= TEXT_FLOOR then
        return textColor
    end
    for _, role in ipairs(READABLE_ROLES) do
        local contrast = ColorMath.minContrast(T[role], ground)
        if contrast > bestContrast then
            best, bestContrast = T[role], contrast
        end
    end
    return best
end

-- Copies a widget's text onto its mirror in a readable colour; a transparency the
-- widget's own code set (a disabled state) passes on.
local function copyText(inst)
    local label = inst:FindFirstChild("_SkinText")
    if not label then
        return
    end
    if inst.TextTransparency ~= 1 then
        inst:SetAttribute("_skinWasTextTransparency", inst.TextTransparency)
        inst.TextTransparency = 1
    end
    for _, property in ipairs(TEXT_PROPERTIES) do
        label[property] = inst[property]
    end
    label.TextColor3 = inst:GetAttribute("_skinTextColor") or readable(inst.TextColor3, groundOf(inst))
    label.TextTransparency = original(inst, "TextTransparency")
end

-- The colour an image layer gives text over it (an image's own colours are not known
-- here), or nil.
local function imageTextColor(layers)
    local image = layers.image
    if image.on and image.textColor then
        return C.hexToColor3(image.textColor)
    end
    return nil
end

-- fn for each clear-backed text on `root`, outside children with their own background or
-- the skin's.
local function eachTextOn(root, fn)
    for _, child in ipairs(root:GetChildren()) do
        if child:IsA("GuiObject") and string.sub(child.Name, 1, 5) ~= "_Skin" and child.BackgroundTransparency >= 1 then
            if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
                fn(child)
            end
            eachTextOn(child, fn)
        end
    end
end

-- Recolours text, keeping its own colour (`_skinTextWas`) and the given one
-- (`_skinTextSet`).
local function recolourText(text, colour)
    if colour == text.TextColor3 then
        return
    end
    if text:GetAttribute("_skinTextWas") == nil then
        text:SetAttribute("_skinTextWas", text.TextColor3)
    end
    text:SetAttribute("_skinTextSet", colour)
    text.TextColor3 = colour
end

-- Text whose ground changed takes the image layer's text colour, or one that reads there.
local function colourTextOn(root, ground, forced)
    eachTextOn(root, function(text)
        recolourText(text, forced or readable(text.TextColor3, ground))
    end)
end

-- Gives a text its own colour back while Skin's readable colour still shows. ThemeApply's
-- walk calls it first: a readable colour is no text role, so the walk alone would leave
-- it.
function Skin.ownTextColor(text)
    local was = text:GetAttribute("_skinTextWas")
    if was == nil then
        return text.TextColor3
    end
    local given = text:GetAttribute("_skinTextSet")
    text:SetAttribute("_skinTextWas", nil)
    text:SetAttribute("_skinTextSet", nil)
    if given == text.TextColor3 then
        text.TextColor3 = was
    end
    return text.TextColor3
end

-- A mirror's connections are numbered by `_skinMirror`; one of an earlier mirroring
-- disconnects itself.
local function mirrorText(inst)
    local label = inst:FindFirstChild("_SkinText")
    if not label then
        label = Instance.new("TextLabel")
        label.Name = "_SkinText"
        -- TypeScale skips `_Skin...` text, or it would scale the mirror's copied size
        -- again.
        label:SetAttribute("_typeRole", inst:GetAttribute("_typeRole") or "Mirror")
        label.Parent = inst
    end
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    remember(inst, "TextTransparency", inst.TextTransparency)
    copyText(inst)
    if inst:GetAttribute("_skinMirror") ~= nil then
        return
    end
    mirrorings += 1
    local mirroring = mirrorings
    inst:SetAttribute("_skinMirror", mirroring)
    local function follow(signal)
        local connection
        connection = signal:Connect(function()
            if inst:GetAttribute("_skinMirror") ~= mirroring then
                connection:Disconnect()
                return
            end
            copyText(inst)
        end)
    end
    for _, property in ipairs(TEXT_PROPERTIES) do
        follow(inst:GetPropertyChangedSignal(property))
    end
    follow(inst:GetPropertyChangedSignal("TextTransparency"))
end

local function unmirrorText(inst)
    inst:SetAttribute("_skinMirror", nil)
    drop(inst, "_SkinText")
    restore(inst, "TextTransparency")
end

-- A covered button or label shows its text through the mirror; uncovered, its own text is
-- back.
local function drawText(inst, covered)
    if covered and (inst:IsA("TextButton") or inst:IsA("TextLabel")) then
        mirrorText(inst)
    elseif inst:GetAttribute("_skinMirror") ~= nil or inst:FindFirstChild("_SkinText") then
        unmirrorText(inst)
    end
end

-- Where the part of `inst` its parent shows (its top `shown` pixels) lies along a
-- gradient's angle, as 0..1 of it. A UIGradient's ends snap to its widget's edges at its
-- angle, so it spans the corners projected on the direction: a w x h rectangle projects
-- onto [min(0, w dx) + min(0, h dy), max(0, w dx) + max(0, h dy)].
local function shownSpan(full, shown, rotation)
    local angle = math.rad(rotation)
    local dx, dy = math.cos(angle), math.sin(angle)
    local low = math.min(0, full.X * dx) + math.min(0, full.Y * dy)
    local high = math.max(0, full.X * dx) + math.max(0, full.Y * dy)
    local shownLow = math.min(0, full.X * dx) + math.min(0, shown * dy)
    local shownHigh = math.max(0, full.X * dx) + math.max(0, shown * dy)
    if high - low < 1e-6 or shownHigh - shownLow < 1e-6 then
        return 0, 1
    end
    return (shownLow - low) / (high - low), (shownHigh - low) / (high - low)
end

-- Two ends laid at `first` and `last` (0..1) and held flat outside them.
local function between(first, last, keypoint, from, to)
    local points = {}
    if first > 0 then
        table.insert(points, keypoint(0, from))
    end
    table.insert(points, keypoint(first, from))
    table.insert(points, keypoint(last, to))
    if last < 1 then
        table.insert(points, keypoint(1, to))
    end
    return points
end

-- Lays a gradient layer on `inst`; on a title bar's frame over the shown part only (the
-- bar clips it). `under`: a colour to lay the gradient over, solid (a widget over the
-- scene); nil lays it see-through.
local function layGradient(inst, gradient, under)
    local ui = inst:FindFirstChild("_SkinGradient")
    if not ui then
        return
    end
    local rotation = gradient.rotation or 90
    local first, last = 0, 1
    if inst.Name == "_SkinTitle" and inst.Parent then
        first, last = shownSpan(inst.AbsoluteSize, math.min(inst.Parent.AbsoluteSize.Y, inst.AbsoluteSize.Y), rotation)
    end
    local fromColor = color(gradient.from, Color3.new(1, 1, 1))
    local toColor = color(gradient.to, Color3.new(0, 0, 0))
    local fromAlpha = 1 - (gradient.fromOpacity or 100) / 100
    local toAlpha = 1 - (gradient.toOpacity or 100) / 100
    if under then
        fromColor = ColorMath.mix(fromColor, under, fromAlpha)
        toColor = ColorMath.mix(toColor, under, toAlpha)
        fromAlpha, toAlpha = 0, 0
    end
    ui.Color = ColorSequence.new(between(first, last, ColorSequenceKeypoint.new, fromColor, toColor))
    ui.Transparency = NumberSequence.new(between(first, last, NumberSequenceKeypoint.new, fromAlpha, toAlpha))
    ui.Rotation = rotation
end

-- `under`: see layGradient.
local function drawGradient(inst, layers, under)
    local gradient = layers.gradient
    local foreign = false
    for _, child in ipairs(inst:GetChildren()) do
        if child:IsA("UIGradient") and child.Name ~= "_SkinGradient" then
            foreign = true
        end
    end
    if not gradient.on or foreign or not coverable(inst) then
        local old = inst:FindFirstChild("_SkinGradient")
        if old then
            ThemeClock.stop(old)
            old:Destroy()
        end
        return false
    end
    -- A UIGradient multiplies the background colour: white lets its own colours show.
    inst.BackgroundColor3 = Color3.new(1, 1, 1)
    local ui = own(inst, "UIGradient", "_SkinGradient")
    layGradient(inst, gradient, under)
    if under then
        inst.BackgroundTransparency = 0
    end
    ThemeClock.shimmer(ui, gradient.shimmer or 0, gradient.rotation or 90)
    return true
end

-- A panel drawn by its image casts its shadow from that image (Skin.background).
local function drawShadow(inst, surface, layers)
    if surface == "panel" and ThemeSchema.imageLayerShows(T.Doc, "panel") then
        drop(inst, "_SkinShadow")
        return
    end
    castShadow(inst, layers.shadow)
end

local function drawOutline(inst, surface, layers)
    local outline = layers.outline
    if inst:IsA("ScrollingFrame") then
        return
    end
    local stroke, isOwn = modifier(inst, "UIStroke", "_SkinStroke")
    if not outline.on then
        stroke:SetAttribute("_skinRestSurface", nil)
        if isOwn then
            stroke:Destroy()
        else
            restore(stroke, "Thickness")
        end
        return
    end
    if not isOwn then
        remember(stroke, "Thickness", stroke.Thickness)
    end
    stroke.Color = color(outline.color, T.Outline)
    stroke.Transparency = 1 - (outline.opacity or 100) / 100
    stroke.Thickness = outline.thickness or 1
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke:SetAttribute("_skinRestSurface", surface)
end

-- A stroke's resting outline as the theme in force draws it, or nil; hover, focus and
-- state paints start from it. ThemeApply's repaint runs before Skin draws a new theme, so
-- it is never kept.
function Skin.outline(stroke)
    local surface = stroke:GetAttribute("_skinRestSurface")
    if surface == nil or T.Mode ~= "Custom" then
        return nil
    end
    local outline = layersOf(surface).outline
    if not outline.on then
        return nil
    end
    return {
        color = color(outline.color, T.Outline),
        thickness = outline.thickness or 1,
        transparency = 1 - (outline.opacity or 100) / 100
    }
end

local function drawCorner(inst, layers)
    local corner = layers.corner
    if inst:IsA("ScrollingFrame") then
        return
    end
    local ui, isOwn = modifier(inst, "UICorner", "_SkinCorner")
    if not corner.on then
        if isOwn then
            ui:Destroy()
        else
            restore(ui, "CornerRadius")
        end
        return
    end
    if not isOwn then
        remember(ui, "CornerRadius", ui.CornerRadius)
    end
    ui.CornerRadius = UDim.new(0, corner.radius or 8)
end

-- An image under a widget's content; list-laid widgets keep none (it would become a row).
local function drawImage(inst, surface, layers)
    local image = layers.image
    local laysOut = false
    for _, className in ipairs(LAYOUTS) do
        if inst:FindFirstChildOfClass(className) then
            laysOut = true
        end
    end
    if
        surface == "panel"
        or not image.on
        or laysOut
        or not coverable(inst)
        or not ThemeSchema.hasPicture(image.image, image["anim.source"], image["anim.frames"])
    then
        local old = inst:FindFirstChild("_SkinImage")
        if old then
            ThemeClock.stop(old)
            old:Destroy()
        end
        return false
    end
    local label = own(inst, "ImageLabel", "_SkinImage")
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.Size = UDim2.fromScale(1, 1)
    label.ZIndex = 0
    local fields = {}
    for key, value in pairs(image) do
        fields[key] = value
    end
    setImage(label, fields)
    -- The image takes the widget's rounding, or it would show square corners past it.
    local corner = inst:FindFirstChildOfClass("UICorner")
    if corner then
        own(label, "UICorner", "_SkinCorner").CornerRadius = cornerOf(label, corner.CornerRadius)
    else
        drop(label, "_SkinCorner")
    end
    return true
end

-- A scroll bar: its fill is the bar's colour, its outline thickness the bar's, its image
-- the bar's.
local function drawScrollBar(inst, layers)
    local fill, outline, image = layers.fill, layers.outline, layers.image
    if fill.on then
        inst.ScrollBarImageColor3 = color(fill.color, T.ScrollBar)
        remember(inst, "ScrollBarImageTransparency", inst.ScrollBarImageTransparency)
        inst.ScrollBarImageTransparency = 1 - (fill.opacity or 100) / 100
    else
        restore(inst, "ScrollBarImageTransparency")
    end
    if outline.on then
        remember(inst, "ScrollBarThickness", inst.ScrollBarThickness)
        inst.ScrollBarThickness = outline.thickness or 1
    else
        restore(inst, "ScrollBarThickness")
    end
    local id = image.on and image.image or ""
    for _, key in ipairs({ "TopImage", "MidImage", "BottomImage" }) do
        if id ~= "" then
            remember(inst, key, inst[key])
            inst[key] = id
        else
            restore(inst, key)
        end
    end
end

-- The radius of the panel a title bar tops: its nearest ancestor with a corner.
local function panelRadius(bar)
    local node = bar.Parent
    while node do
        local corner = node:FindFirstChildOfClass("UICorner")
        if corner then
            return corner.CornerRadius.Offset
        end
        node = node.Parent
    end
    return T.BigCorner.Offset
end

-- Layers go on a frame of the skin's own, rounded and taller than the bar by its radius,
-- which the bar clips: its bottom corners fall outside and a gradient or an image is one
-- piece.
local function drawTitleBar(bar, layers)
    local square = bar:FindFirstChild("SquareBottom")
    if not (layers.fill.on or layers.gradient.on or layers.image.on) then
        local header = bar.Parent and bar.Parent:FindFirstChild("Header")
        if header then
            eachTextOn(header, Skin.ownTextColor)
        end
        drop(bar, "_SkinTitle")
        restore(bar, "BackgroundTransparency")
        restore(bar, "ClipsDescendants")
        if square then
            restore(square, "Visible")
        end
        return
    end
    remember(bar, "BackgroundTransparency", bar.BackgroundTransparency)
    remember(bar, "ClipsDescendants", bar.ClipsDescendants)
    bar.ClipsDescendants = true
    if square then
        remember(square, "Visible", square.Visible)
        square.Visible = false
    end
    local radius = layers.corner.on and (layers.corner.radius or 8) or panelRadius(bar)
    local fresh = bar:FindFirstChild("_SkinTitle") == nil
    local frame = own(bar, "Frame", "_SkinTitle")
    frame.BorderSizePixel = 0
    frame.ZIndex = 0
    frame.Size = UDim2.new(1, 0, 1, radius)
    frame.BackgroundColor3 = T.Header
    frame.BackgroundTransparency = original(bar, "BackgroundTransparency")
    -- A gradient tints a background: a bar the theme leaves clear takes a solid one under
    -- it.
    if layers.gradient.on and frame.BackgroundTransparency >= 1 then
        frame.BackgroundTransparency = 0
    end
    bar.BackgroundTransparency = 1
    own(frame, "UICorner", "_SkinCorner").CornerRadius = UDim.new(0, radius)
    if fresh then
        -- The span shown changes with the bar's width: the gradient is laid again from
        -- the theme.
        frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            layGradient(frame, layersOf("titleBar").gradient)
        end)
    end
    local header = bar.Parent and bar.Parent:FindFirstChild("Header")
    if header then
        eachTextOn(header, Skin.ownTextColor)
    end
    drawFill(frame, "titleBar", layers)
    drawGradient(frame, layers)
    drawImage(frame, "titleBar", layers)
    -- The title and controls sit in the Header beside the bar, never the bar's parent: on
    -- the Properties panel that is the panel itself.
    if header then
        colourTextOn(header, groundOf(frame), imageTextColor(layers))
    end
end

local function draw(inst, surface, layers)
    if surface == "scrollBar" then
        drawScrollBar(inst, layers)
        return
    elseif surface == "titleBar" then
        drawTitleBar(inst, layers)
        return
    end
    -- Readable colours are worked out afresh from each text's own.
    if surface ~= "panel" then
        if inst:IsA("TextButton") or inst:IsA("TextLabel") or inst:IsA("TextBox") then
            Skin.ownTextColor(inst)
        end
        eachTextOn(inst, Skin.ownTextColor)
    end
    drawFill(inst, surface, layers)
    local tinted = drawGradient(inst, layers, if overScene(inst, surface) then fillColor(surface, layers) else nil)
    drawShadow(inst, surface, layers)
    drawOutline(inst, surface, layers)
    drawCorner(inst, layers)
    local covered = drawImage(inst, surface, layers)
    local forced = covered and imageTextColor(layers) or nil
    inst:SetAttribute("_skinTextColor", forced)
    drawText(inst, tinted or covered)
    -- A panel's text is left to its roles: a walk of every label in it on each draw costs
    -- too much.
    if surface == "panel" or not (layers.fill.on or tinted or covered) then
        return
    end
    -- A widget's own text shows as is (a covered one through its mirror), as does the
    -- text lying on it.
    local ground = groundOf(inst)
    if not (tinted or covered) and (inst:IsA("TextButton") or inst:IsA("TextLabel") or inst:IsA("TextBox")) then
        recolourText(inst, readable(inst.TextColor3, ground))
    end
    colourTextOn(inst, ground, forced)
end

-- Every registered widget once, with its surface (`surfaces` first, else its list); Pick
-- uses it too.
function Skin.eachSurface(themed, fn)
    local named = {}
    for _, entry in ipairs(themed.surfaces or {}) do
        named[entry.inst] = entry.surface
    end
    local function visit(inst, guess)
        if named[inst] == nil then
            fn(inst, guess)
        end
    end
    -- Panels first: a title bar takes its panel's corner as drawn.
    for _, panel in ipairs(themed.panels or {}) do
        visit(panel, "panel")
    end
    for inst, surface in pairs(named) do
        fn(inst, surface)
    end
    for _, blob in ipairs(themed.blobs or {}) do
        visit(blob, blob:IsA("GuiButton") and "button" or "field")
    end
    for _, toggle in ipairs(themed.toggles or {}) do
        visit(toggle, "toggle")
    end
    for _, scrollbar in ipairs(themed.scrollbars or {}) do
        visit(scrollbar, "scrollBar")
    end
end

local drawThemed

function Skin.apply(themed)
    lastThemed = themed
    drawThemed(themed)
end

-- Draws a build kept apart (Widgets.buildAside) without making it where new widgets are
-- drawn.
function Skin.applyAside(themed)
    drawThemed(themed)
end

function drawThemed(themed)
    local custom = T.Mode == "Custom"
    local stamp = tostring(version) .. ":" .. tostring(T.Doc)
    local layersBySurface = {}
    if custom then
        for _, surface in ipairs(ThemeSchema.SURFACES) do
            local layers = layersOf(surface)
            layersBySurface[surface] = anyOn(layers) and layers or nil
        end
    end
    -- Per surface, a widget keeps the stamp of the theme it was drawn with, and
    -- `_skinned_<surface>` while it holds anything to give back; with neither (every
    -- widget outside Custom) it is skipped.
    Skin.eachSurface(themed, function(inst, surface)
        local layers = layersBySurface[surface]
        local skinnedKey = "_skinned_" .. surface
        if not layers and not inst:GetAttribute(skinnedKey) then
            return
        end
        -- The start-up build draws a Custom theme over frames like the rest of the build;
        -- anywhere else (a theme change, a rebuild) this does nothing.
        BuildPacer.step()
        local stampKey = "_skinDrawn_" .. surface
        if not inst.Parent or inst:GetAttribute(stampKey) == stamp then
            return
        end
        inst:SetAttribute(stampKey, stamp)
        if layers then
            inst:SetAttribute(skinnedKey, true)
            draw(inst, surface, layers)
        elseif inst:GetAttribute(skinnedKey) then
            draw(inst, surface, offLayers(surface))
            inst:SetAttribute(skinnedKey, nil)
        end
    end)
    for _, image in ipairs(themed.panelImages or {}) do
        if image.Parent and image:GetAttribute("_skinDrawn_overlay") ~= stamp then
            image:SetAttribute("_skinDrawn_overlay", stamp)
            Skin.background(image, themed.overlayPanel and themed.overlayPanel[image])
        end
    end
end

-- A lit segment or chip takes a button's see-through and layers; an unlit one keeps its
-- plain look in the button's shape, so a row's chips match the theme's buttons.
function Skin.dressLit(inst, lit)
    local layers = T.Mode == "Custom" and layersOf("button") or nil
    if lit and layers and anyOn(layers) then
        inst.BackgroundTransparency = T.BlobAlpha
        inst:SetAttribute("_skinned_button", true)
        draw(inst, "button", layers)
    elseif layers and layers.corner.on then
        local shape = offLayers("button")
        shape.corner = layers.corner
        inst:SetAttribute("_skinned_button", true)
        draw(inst, "button", shape)
    elseif inst:GetAttribute("_skinned_button") then
        draw(inst, "button", offLayers("button"))
        inst:SetAttribute("_skinned_button", nil)
    end
end

-- The theme changed: everything is drawn again on the next apply.
function Skin.invalidate()
    version += 1
end

function Skin.watch(screenGui, themed)
    ThemeClock.watch(screenGui)
    if watchConnection then
        watchConnection:Disconnect()
    end
    watchConnection = screenGui.DescendantAdded:Connect(function()
        if applyQueued then
            return
        end
        applyQueued = true
        task.defer(function()
            applyQueued = false
            if screenGui.Parent then
                Skin.apply(themed)
            end
        end)
    end)
end

return Skin
