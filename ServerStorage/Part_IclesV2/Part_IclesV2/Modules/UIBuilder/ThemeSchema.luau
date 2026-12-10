--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeSchema  -  every setting a theme holds, once: the theme document's shape, what the export
    code carries, what the Theme Editor shows and what the engine reads.
    An entry is { id, path, kind, default, scope, part, layer, label, min, max, choices }:
      id       its number in the export code (ThemeCode), for good: never reused or moved. The lists
               ids are counted from (ROLES, STUDIO_COLORS, STRUCTURE, METRICS, IMAGE_FIELDS,
               SURFACE_FIELDS, SURFACES) and every choices list only grow at their end
      path     where it sits in the document ("background.anim.fps")
      kind     color ("#RRGGBB"), number, choice, toggle, asset (rbxassetid://), assets (a list),
               font (an Enum.Font name or a font family's asset id), sound ("" for none, a name in
               SOUNDS, or an audio asset id), text, placements (panel key -> { x, y, w, h }),
               propertyLayouts (type name -> { order, hidden, pinned })
      default  the value without the setting; nil: the mode decides (Custom falls back to its base)
      scope    "all" (every mode) or "custom" (the Custom mode only)
      part, layer, label   where the Theme Editor lists it
    A document stores only what differs from the defaults, so a code stays short.
      ThemeSchema.ENTRIES, ThemeSchema.byPath[path]
      ThemeSchema.SURFACE_LAYERS[surface]   the layers that surface draws
      ThemeSchema.hasPicture(image, source, frames)   whether an image setting shows anything
      ThemeSchema.imageLayerShows(doc, surface)       a Custom surface's image layer is on, with one
      ThemeSchema.backgroundPath(fieldPath)           where the background keeps an image field
      ThemeSchema.fontEnum(name) -> the Enum.Font of a listed font, or nil
      ThemeSchema.offered(kind) -> the names of a listed kind (font, sound) a theme is offered
      ThemeSchema.get(doc, path) -> the stored value or nil; ThemeSchema.value(doc, path) -> or the default
      ThemeSchema.set(doc, path, value)        nil removes it
      ThemeSchema.validate(entry, value) -> the value made valid, or nil
      ThemeSchema.clean(doc) -> a new document: only known, valid, non-default settings
    The version 3 keys (accent, bg, blob, slider, scrollBar, textAccent, font, bgImage, bgImageAlpha,
    panelAlpha, blobAlpha, mode, textSize) stay flat at the top, so older builds read a newer theme's
    base; everything else nests under background, motion, sound, studio and custom.
]]

local ThemeSchema = {}

local FONTS = {
    "Arial",
    "ArialBold",
    "Bangers",
    "BuilderSans",
    "BuilderSansBold",
    "BuilderSansExtraBold",
    "BuilderSansMedium",
    "Cartoon",
    "Code",
    "Creepster",
    "DenkOne",
    "Fantasy",
    "Fondamento",
    "FredokaOne",
    "GothamBlack",
    "GothamBold",
    "GothamMedium",
    "GothamSSm",
    "Greenhouse",
    "Highway",
    "IndieFlower",
    "JosefinSans",
    "Jura",
    "Kalam",
    "LuckiestGuy",
    "Merriweather",
    "Michroma",
    "Montserrat",
    "MontserratBold",
    "MontserratMedium",
    "Nunito",
    "Oswald",
    "PatrickHand",
    "PermanentMarker",
    "Roboto",
    "RobotoCondensed",
    "RobotoMono",
    "RobotoSlab",
    "SciFi",
    "SourceSans",
    "SourceSansBold",
    "SourceSansItalic",
    "SourceSansSemibold",
    "SpecialElite",
    "TitilliumWeb",
    "Ubuntu",
    "AmaticSC",
    "Antique",
    "Arcade",
    "Arimo",
    "Bodoni",
    "Garamond",
    "GrenzeGotisch",
    "Sarpanch"
}
ThemeSchema.FONTS = FONTS
-- A listed name Enum.Font calls otherwise. Greenhouse and RobotoSlab name no Enum.Font:
-- they keep their places, since a code packs a font by its place, and are not offered.
local FONT_ALIASES = { GothamSSm = "Gotham" }

-- The Enum.Font a listed name draws in, or nil when Roblox has none by that name.
function ThemeSchema.fontEnum(name)
    local ok, font = pcall(function()
        return Enum.Font[FONT_ALIASES[name] or name]
    end)
    if ok then
        return font
    end
    return nil
end

-- The names of a listed kind a theme is offered: every sound, the fonts Roblox still has.
local offeredFonts = nil
function ThemeSchema.offered(kind)
    if kind ~= "font" then
        return ThemeSchema.LISTED[kind]
    end
    if not offeredFonts then
        offeredFonts = {}
        for _, name in ipairs(FONTS) do
            if ThemeSchema.fontEnum(name) then
                table.insert(offeredFonts, name)
            end
        end
    end
    return offeredFonts
end
-- Studio's own short sounds, which load for anyone (UIBuilder/UISound); append-only.
ThemeSchema.SOUNDS = { "Click", "Switch", "Button", "Snap", "Ping" }
ThemeSchema.SOUND_FILES = {
    Click = "rbxasset://sounds/clickfast.wav",
    Switch = "rbxasset://sounds/switch.wav",
    Button = "rbxasset://sounds/button.wav",
    Snap = "rbxasset://sounds/snap.wav",
    Ping = "rbxasset://sounds/electronicpingshort.wav"
}
-- A font or a sound is a name from its list or an asset id (ThemeCode packs both alike).
ThemeSchema.LISTED = { font = FONTS, sound = ThemeSchema.SOUNDS }

ThemeSchema.MODES = { "Typo", "Slate", "Shannon", "Classic", "Custom" }
-- Classic draws through its own builders, so Custom is based on one of the others.
ThemeSchema.BASES = { "Typo", "Slate", "Shannon" }
ThemeSchema.SURFACES = { "panel", "titleBar", "field", "button", "toggle", "scrollBar" }
-- The layers each surface draws (Skin). A toggle's fill is its state, a title bar clips
-- its frame (no outline or shadow), and a scroll bar is a colour, a width and an image.
ThemeSchema.SURFACE_LAYERS = {
    panel = { "fill", "image", "gradient", "shadow", "outline", "corner" },
    titleBar = { "fill", "image", "gradient", "corner" },
    field = { "fill", "image", "gradient", "shadow", "outline", "corner" },
    button = { "fill", "image", "gradient", "shadow", "outline", "corner" },
    toggle = { "shadow", "outline", "corner" },
    scrollBar = { "fill", "outline", "image" }
}
ThemeSchema.ROLES = {
    "Panel",
    "Header",
    "Band",
    "Field",
    "FieldHover",
    "Selected",
    "Sunken",
    "TextPrimary",
    "TextHeading",
    "TextLabel",
    "TextSecondary",
    "TextDisabled",
    "Outline",
    "OutlineHover",
    "Focus",
    "Divider",
    "Rule",
    "PanelStroke",
    "Accent",
    "OnAccent",
    "ToggleOn",
    "ToggleOff",
    "KnobOn",
    "KnobOff",
    "Success",
    "Warning",
    "Danger",
    "SliderFill",
    "ScrollBar"
}
local WEIGHTS = { "Thin", "ExtraLight", "Light", "Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Heavy" }
ThemeSchema.WEIGHTS = WEIGHTS
-- The script editor colours a Studio theme sets (Modules/StudioTheme maps each to its
-- setting).
ThemeSchema.STUDIO_COLORS = {
    "Background",
    "Text",
    "Keyword",
    "LuauKeyword",
    "String",
    "Comment",
    "Number",
    "Operator",
    "Method",
    "Property",
    "FunctionName",
    "BuiltInFunction",
    "Bool",
    "Bracket",
    "Type",
    "Nil",
    "SelectionBackground",
    "Selection",
    "SelectedText",
    "CurrentLineHighlight",
    "Error",
    "Warning",
    "Hint",
    "Information",
    "FindSelectionBackground",
    "MatchingWordBackground",
    "Ruler",
    "Whitespace",
    "ScrollbarBackground",
    "ScrollbarHandle",
    "MenuItemBackground",
    "SelectedMenuItemBackground",
    "PrimaryText",
    "SecondaryText",
    "DebuggerCurrentLine",
    "DebuggerErrorLine"
}
local LONGEST_TEXT = 48
local MOST_ASSETS = 128
local MOST_PLACEMENTS = 32
local MOST_TYPES = 40
local MOST_LAYOUT_NAMES = 64

ThemeSchema.ENTRIES = {}
ThemeSchema.byPath = {}

ThemeSchema.byId = {}

local function add(entry)
    assert(
        type(entry.id) == "number" and ThemeSchema.byId[entry.id] == nil,
        "ThemeSchema: id taken or missing: " .. entry.path
    )
    entry.scope = entry.scope or "all"
    table.insert(ThemeSchema.ENTRIES, entry)
    ThemeSchema.byPath[entry.path] = entry
    ThemeSchema.byId[entry.id] = entry
end

-- Identity and the mode (ids 1 to 31).
add({ id = 1, path = "name", kind = "text", default = "", part = "Theme", label = "Name" })
add({ id = 2, path = "author", kind = "text", default = "", part = "Theme", label = "Author" })
add({
    id = 3,
    path = "mode",
    kind = "choice",
    choices = ThemeSchema.MODES,
    default = "Shannon",
    part = "Theme",
    label = "Mode"
})
add({
    id = 4,
    path = "textSize",
    kind = "choice",
    choices = { 12, 16 },
    default = 16,
    part = "Theme",
    label = "Text size"
})
add({
    id = 5,
    path = "custom.base",
    kind = "choice",
    choices = ThemeSchema.BASES,
    default = "Shannon",
    scope = "custom",
    part = "Theme",
    label = "Based on"
})
-- The theme's other polarity, dark for light and back (ThemeModes/Invert); not in
-- Classic.
add({ id = 15, path = "invert", kind = "toggle", default = false, part = "Theme", label = "Invert" })
-- Every colour turned this many degrees round the hue circle (ThemeModes.turnHue); 0 is
-- as made.
add({ id = 16, path = "hue", kind = "number", min = 0, max = 359, default = 0, part = "Theme", label = "Hue" })

-- The six base colours, the title font and Classic's see-through (version 3's flat keys).
for index, spec in ipairs({
    { "accent", "#D97757", "Accent" },
    { "bg", "#262624", "Background" },
    { "blob", "#30302E", "Field" },
    { "slider", "#D97757", "Slider" },
    { "scrollBar", "#73726C", "Scroll bar" },
    { "textAccent", "#FAF9F5", "Text" }
}) do
    add({
        id = 5 + index,
        path = spec[1],
        kind = "color",
        default = spec[2],
        part = "Colours",
        layer = "Base",
        label = spec[3]
    })
end
add({ id = 12, path = "font", kind = "font", default = "Merriweather", part = "Text", label = "Title font" })
add({
    id = 13,
    path = "panelAlpha",
    kind = "number",
    min = 0,
    max = 100,
    default = 0,
    part = "Colours",
    layer = "Classic",
    label = "Panel see-through %"
})
add({
    id = 14,
    path = "blobAlpha",
    kind = "number",
    min = 0,
    max = 100,
    default = 0,
    part = "Colours",
    layer = "Classic",
    label = "Field see-through %"
})

-- An image with its fit and, optionally, its animation, field by field: the background
-- (every mode, ids from 32) and each surface's image layer (Custom). Append-only.
local SCALES = { "Stretch", "Tile", "Crop", "Fit", "Slice" }
local LOOPS = { "Loop", "PingPong" }
ThemeSchema.IMAGE_FIELDS = {
    { path = "image", kind = "asset", default = "", layer = "Image", label = "Image" },
    { path = "opacity", kind = "number", min = 0, max = 100, default = 100, layer = "Image", label = "Opacity %" },
    { path = "scale", kind = "choice", choices = SCALES, default = "Stretch", layer = "Image", label = "Fit" },
    { path = "tile", kind = "number", min = 8, max = 1024, default = 128, layer = "Image", label = "Tile size" },
    { path = "slice", kind = "number", min = 0, max = 512, default = 16, layer = "Image", label = "Slice border" },
    { path = "tint", kind = "color", default = "#FFFFFF", layer = "Image", label = "Tint" },
    {
        path = "anim.source",
        kind = "choice",
        choices = { "None", "Sheet", "List" },
        default = "None",
        layer = "Animation",
        label = "Source"
    },
    { path = "anim.cols", kind = "number", min = 1, max = 16, default = 4, layer = "Animation", label = "Columns" },
    { path = "anim.rows", kind = "number", min = 1, max = 16, default = 4, layer = "Animation", label = "Rows" },
    {
        path = "anim.count",
        kind = "number",
        min = 0,
        max = 256,
        default = 0,
        layer = "Animation",
        label = "Frames (0: all)"
    },
    { path = "anim.frames", kind = "assets", default = nil, layer = "Animation", label = "Frame images" },
    {
        path = "anim.fps",
        kind = "number",
        min = 1,
        max = 60,
        default = 12,
        layer = "Animation",
        label = "Frames a second"
    },
    { path = "anim.loop", kind = "choice", choices = LOOPS, default = "Loop", layer = "Animation", label = "Play" }
}
-- One image field as an entry: `pathOf(field)` places it, `idBase + index` numbers it.
local function addImageField(index, field, pathOf, idBase, scope, part)
    local entry = table.clone(field)
    entry.id = idBase + index
    entry.path = pathOf(field)
    entry.scope = scope
    entry.part = part
    add(entry)
end
-- The background's path for an image field: version 3 kept its image and transparency
-- flat.
function ThemeSchema.backgroundPath(fieldPath)
    if fieldPath == "image" then
        return "bgImage"
    elseif fieldPath == "opacity" then
        return "bgImageAlpha"
    end
    return "background." .. fieldPath
end
for index, field in ipairs(ThemeSchema.IMAGE_FIELDS) do
    addImageField(index, field, function(f)
        return ThemeSchema.backgroundPath(f.path)
    end, 31, "all", "Background")
end
-- bgImageAlpha is version 3's see-through percentage: 100 shows nothing.
ThemeSchema.byPath.bgImageAlpha.label = "See-through %"

-- Motion and sound (every mode, ids 64 to 95).
add({
    id = 64,
    path = "motion.speed",
    kind = "number",
    min = 25,
    max = 300,
    default = 100,
    part = "Motion",
    label = "Speed %"
})
add({ id = 65, path = "motion.reduce", kind = "toggle", default = false, part = "Motion", label = "Reduce motion" })
-- "Default" keeps each tween's own curve; the others are Enum.EasingStyle names
-- (UIBuilder/Motion).
add({
    id = 66,
    path = "motion.easing",
    kind = "choice",
    choices = { "Default", "Sine", "Quad", "Quint", "Exponential", "Back" },
    default = "Default",
    part = "Motion",
    label = "Easing"
})
add({ id = 70, path = "sound.on", kind = "toggle", default = false, part = "Sound", label = "Sounds" })
add({
    id = 71,
    path = "sound.volume",
    kind = "number",
    min = 0,
    max = 100,
    default = 50,
    part = "Sound",
    label = "Volume %"
})
-- The UI events with a sound (UIBuilder/UISound), and what each plays once sounds are on.
ThemeSchema.SOUND_EVENTS = { "click", "toggle", "open", "close", "hover" }
local SOUND_DEFAULTS = { click = "Click", toggle = "Switch", open = "", close = "", hover = "" }
for index, event in ipairs(ThemeSchema.SOUND_EVENTS) do
    add({
        id = 71 + index,
        path = "sound." .. event,
        kind = "sound",
        default = SOUND_DEFAULTS[event],
        part = "Sound",
        label = event:sub(1, 1):upper() .. event:sub(2)
    })
end

-- The Studio theme (every mode, ids 96 to 191; opt-in, the user's own settings kept to
-- restore).
add({ id = 96, path = "studio.on", kind = "toggle", default = false, part = "Studio", label = "Theme Studio too" })
add({
    id = 97,
    path = "studio.base",
    kind = "choice",
    choices = { "Keep", "Light", "Dark" },
    default = "Keep",
    part = "Studio",
    label = "Studio theme"
})
add({
    id = 98,
    path = "studio.editor",
    kind = "choice",
    choices = { "FromTheme", "Own" },
    default = "FromTheme",
    part = "Studio",
    label = "Script editor"
})
add({ id = 99, path = "studio.select", kind = "color", default = nil, part = "Studio", label = "Selection" })
add({ id = 100, path = "studio.hover", kind = "color", default = nil, part = "Studio", label = "Hover" })
for index, key in ipairs(ThemeSchema.STUDIO_COLORS) do
    add({
        id = 127 + index,
        path = "studio.colors." .. key,
        kind = "color",
        default = nil,
        part = "Studio",
        layer = "Script editor",
        label = key
    })
end

-- Custom: every role (ids from 192), the structure (from 256) and metrics (from 320) of
-- its base mode, fonts (384). Append-only lists.
for index, role in ipairs(ThemeSchema.ROLES) do
    add({
        id = 191 + index,
        path = "custom.roles." .. role,
        kind = "color",
        default = nil,
        scope = "custom",
        part = "Colours",
        layer = "Roles",
        label = role
    })
end
ThemeSchema.STRUCTURE = {
    { "ChevronSide", "choice", { "Left", "Right" }, "Layouts" },
    { "TypeHeader", "choice", { "Plain", "Band" }, "Layouts" },
    { "FieldOutline", "choice", { "Always", "Hover" }, "Shape" },
    { "Toggle", "choice", { "Switch", "Check" }, "Shape" },
    { "NumberFont", "choice", { "Body", "Mono", "Theme" }, "Text" },
    { "TitleFont", "choice", { "Theme", "Body" }, "Text" },
    { "TypeFont", "choice", { "Theme", "Body" }, "Text" },
    { "LabelPosition", "choice", { "Beside", "Above" }, "Layouts" },
    { "ValueAlign", "choice", { "Left", "Right" }, "Layouts" },
    { "GroupDivider", "toggle", nil, "Shape" },
    { "TitleBarFill", "toggle", nil, "Shape" },
    { "AxisOutline", "toggle", nil, "Shape" },
    { "RowHover", "toggle", nil, "Shape" },
    { "Shadow", "toggle", nil, "Shape" },
    { "TypeRule", "number", { 0, 4 }, "Shape" },
    { "TitleWeight", "choice", WEIGHTS, "Text" },
    { "TypeWeight", "choice", WEIGHTS, "Text" },
    { "GroupWeight", "choice", WEIGHTS, "Text" },
    { "LabelWeight", "choice", WEIGHTS, "Text" },
    { "ValueWeight", "choice", WEIGHTS, "Text" },
    -- A table's look: lines on property rows, banded group headers, filled triangle
    -- chevrons.
    { "RowGrid", "toggle", nil, "Layouts" },
    { "GroupHeader", "choice", { "Plain", "Band" }, "Layouts" },
    { "Chevron", "choice", { "Line", "Triangle" }, "Layouts" }
}
for index, spec in ipairs(ThemeSchema.STRUCTURE) do
    local entry = {
        id = 255 + index,
        path = "custom.structure." .. spec[1],
        kind = spec[2],
        default = nil,
        scope = "custom",
        part = spec[4],
        label = spec[1]
    }
    if spec[2] == "choice" then
        entry.choices = spec[3]
    elseif spec[2] == "number" then
        entry.min, entry.max = spec[3][1], spec[3][2]
    end
    add(entry)
end
ThemeSchema.METRICS = {
    { "Corner", 0, 32, "Shape" },
    { "BigCorner", 0, 48, "Shape" },
    { "Row", 16, 64, "Layouts" },
    { "RowGap", 0, 24, "Layouts" },
    { "LabelWidth", 40, 240, "Layouts" },
    { "LabelGap", 0, 32, "Layouts" },
    { "PanelPad", 0, 48, "Layouts" },
    { "FieldPad", 0, 32, "Layouts" },
    { "TitleBar", 24, 96, "Layouts" },
    { "TypeHead", 20, 80, "Layouts" },
    { "GroupHead", 16, 64, "Layouts" },
    { "GroupGap", 0, 48, "Layouts" },
    { "TypeGap", 0, 64, "Layouts" },
    { "Search", 20, 64, "Layouts" },
    { "Swatch", 8, 40, "Shape" },
    { "ToggleWidth", 16, 64, "Shape" },
    { "ToggleHeight", 8, 40, "Shape" },
    { "Knob", 6, 36, "Shape" },
    { "TitleText", 8, 40, "Text" },
    { "TypeText", 8, 40, "Text" },
    { "GroupText", 8, 32, "Text" },
    { "RowIndent", 0, 48, "Layouts" }
}
for index, spec in ipairs(ThemeSchema.METRICS) do
    add({
        id = 319 + index,
        path = "custom.metrics." .. spec[1],
        kind = "number",
        min = spec[2],
        max = spec[3],
        default = nil,
        scope = "custom",
        part = spec[4],
        label = spec[1]
    })
end
-- Custom: a font family a text role (TypeScale) draws in; the body font stands for every
-- role without one of its own except the title and type names, which follow the mode's
-- structure.
add({
    id = 384,
    path = "custom.fonts.body",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Body font"
})
add({
    id = 385,
    path = "custom.fonts.number",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Number font"
})
add({
    id = 386,
    path = "custom.fonts.title",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Title font"
})
add({
    id = 387,
    path = "custom.fonts.type",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Type name font"
})
add({
    id = 388,
    path = "custom.fonts.group",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Group font"
})
add({
    id = 389,
    path = "custom.fonts.label",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Label font"
})
add({
    id = 390,
    path = "custom.fonts.value",
    kind = "font",
    default = nil,
    scope = "custom",
    part = "Text",
    label = "Value font"
})
ThemeSchema.FONT_ROLES = { "body", "number", "title", "type", "group", "label", "value" }

-- Custom layouts: which properties show and in what order, and where panels sit.
add({
    id = 400,
    path = "custom.layouts.properties",
    kind = "propertyLayouts",
    default = nil,
    scope = "custom",
    part = "Layouts",
    layer = "Properties",
    label = "Properties"
})
add({
    id = 401,
    path = "custom.layouts.panels",
    kind = "placements",
    default = nil,
    scope = "custom",
    part = "Layouts",
    layer = "Panels",
    label = "Panels"
})

-- Custom: each surface's layers. Surface s, field f has id 1024 + (s - 1) * 64 + f.
-- Append-only.
local SURFACE_FIELDS = {
    { path = "fill.on", kind = "toggle", default = false, label = "On" },
    { path = "fill.color", kind = "color", default = nil, label = "Colour" },
    { path = "fill.opacity", kind = "number", min = 0, max = 100, default = 100, label = "Opacity %" },
    { path = "image.on", kind = "toggle", default = false, label = "On" }
}
for _, field in ipairs(ThemeSchema.IMAGE_FIELDS) do
    local copy = table.clone(field)
    copy.path = "image." .. field.path
    table.insert(SURFACE_FIELDS, copy)
end
for _, field in ipairs({
    { path = "gradient.on", kind = "toggle", default = false, label = "On" },
    { path = "gradient.from", kind = "color", default = "#FFFFFF", label = "From" },
    { path = "gradient.to", kind = "color", default = "#000000", label = "To" },
    { path = "gradient.fromOpacity", kind = "number", min = 0, max = 100, default = 100, label = "From opacity %" },
    { path = "gradient.toOpacity", kind = "number", min = 0, max = 100, default = 100, label = "To opacity %" },
    { path = "gradient.rotation", kind = "number", min = 0, max = 359, default = 90, label = "Angle" },
    { path = "gradient.shimmer", kind = "number", min = 0, max = 100, default = 0, label = "Shimmer speed" },
    { path = "shadow.on", kind = "toggle", default = false, label = "On" },
    { path = "shadow.color", kind = "color", default = "#000000", label = "Colour" },
    { path = "shadow.opacity", kind = "number", min = 0, max = 100, default = 50, label = "Opacity %" },
    { path = "shadow.blur", kind = "number", min = 0, max = 64, default = 12, label = "Blur" },
    { path = "shadow.spread", kind = "number", min = 0, max = 32, default = 0, label = "Spread" },
    { path = "shadow.x", kind = "number", min = -32, max = 32, default = 0, label = "Offset X" },
    { path = "shadow.y", kind = "number", min = -32, max = 32, default = 4, label = "Offset Y" },
    { path = "outline.on", kind = "toggle", default = false, label = "On" },
    { path = "outline.color", kind = "color", default = nil, label = "Colour" },
    { path = "outline.opacity", kind = "number", min = 0, max = 100, default = 100, label = "Opacity %" },
    { path = "outline.thickness", kind = "number", min = 0, max = 8, default = 1, label = "Thickness" },
    { path = "corner.on", kind = "toggle", default = false, label = "On" },
    { path = "corner.radius", kind = "number", min = 0, max = 48, default = 8, label = "Radius" },
    -- Text colour over the image (Skin cannot read an image's colours); unset, text keeps
    -- its own.
    { path = "image.textColor", kind = "color", default = nil, label = "Text colour" }
}) do
    table.insert(SURFACE_FIELDS, field)
end
ThemeSchema.SURFACE_FIELDS = SURFACE_FIELDS
for surfaceIndex, surface in ipairs(ThemeSchema.SURFACES) do
    for fieldIndex, field in ipairs(SURFACE_FIELDS) do
        local entry = table.clone(field)
        entry.id = 1024 + (surfaceIndex - 1) * 64 + fieldIndex
        entry.path = "custom.surfaces." .. surface .. "." .. field.path
        entry.scope = "custom"
        entry.part = surface
        entry.layer = entry.layer or string.match(field.path, "^(%a+)")
        add(entry)
    end
end

function ThemeSchema.hasPicture(image, source, frames)
    return (image or "") ~= "" or source == "List" and type(frames) == "table" and frames[1] ~= nil
end

function ThemeSchema.imageLayerShows(doc, surface)
    local prefix = "custom.surfaces." .. surface .. ".image."
    return ThemeSchema.value(doc, prefix .. "on") == true
        and ThemeSchema.hasPicture(
            ThemeSchema.value(doc, prefix .. "image"),
            ThemeSchema.value(doc, prefix .. "anim.source"),
            ThemeSchema.value(doc, prefix .. "anim.frames")
        )
end

local function split(path)
    local parts = {}
    for piece in string.gmatch(path, "[^%.]+") do
        table.insert(parts, piece)
    end
    return parts
end

function ThemeSchema.get(doc, path)
    local node = doc
    for _, piece in ipairs(split(path)) do
        if type(node) ~= "table" then
            return nil
        end
        node = node[piece]
    end
    return node
end

function ThemeSchema.value(doc, path)
    local stored = ThemeSchema.get(doc, path)
    if stored ~= nil then
        return stored
    end
    local entry = ThemeSchema.byPath[path]
    return entry and entry.default
end

function ThemeSchema.set(doc, path, value)
    local parts = split(path)
    local node = doc
    for index = 1, #parts - 1 do
        local piece = parts[index]
        if type(node[piece]) ~= "table" then
            if value == nil then
                return
            end
            node[piece] = {}
        end
        node = node[piece]
    end
    node[parts[#parts]] = value
end

-- Validation: a value from a code is untrusted; each kind is made valid or dropped.

local function hexColor(value)
    if type(value) ~= "string" then
        return nil
    end
    local hex = string.match(value, "^#?(%x%x%x%x%x%x)$")
    return hex and ("#" .. string.upper(hex)) or nil
end

local function assetId(value)
    if type(value) ~= "string" then
        return nil
    end
    local trimmed = string.match(value, "^%s*(.-)%s*$")
    if trimmed == "" then
        return ""
    end
    local number = string.match(trimmed, "^(%d+)$")
        or string.match(trimmed, "^rbxassetid://(%d+)$")
        or string.match(trimmed, "^https?://www%.roblox%.com/asset/%?id=(%d+)$")
    return number and ("rbxassetid://" .. number) or nil
end

local function shortName(value)
    if type(value) ~= "string" or #value == 0 or #value > LONGEST_TEXT then
        return nil
    end
    return value
end

local function nameList(value)
    if type(value) ~= "table" then
        return nil
    end
    local out = {}
    for _, item in ipairs(value) do
        local name = shortName(item)
        if name and #out < MOST_LAYOUT_NAMES then
            table.insert(out, name)
        end
    end
    return out
end

local VALIDATORS = {
    color = function(_, value)
        return hexColor(value)
    end,
    number = function(entry, value)
        if type(value) ~= "number" or value ~= value then
            return nil
        end
        return math.clamp(math.floor(value + 0.5), entry.min, entry.max)
    end,
    choice = function(entry, value)
        return table.find(entry.choices, value) and value or nil
    end,
    toggle = function(_, value)
        if type(value) == "boolean" then
            return value
        end
        return nil
    end,
    asset = function(_, value)
        return assetId(value)
    end,
    assets = function(_, value)
        if type(value) ~= "table" then
            return nil
        end
        local out = {}
        for _, item in ipairs(value) do
            local id = assetId(item)
            if id and id ~= "" and #out < MOST_ASSETS then
                table.insert(out, id)
            end
        end
        return #out > 0 and out or nil
    end,
    font = function(_, value)
        if table.find(FONTS, value) then
            return value
        end
        local id = assetId(value)
        return id ~= "" and id or nil
    end,
    sound = function(_, value)
        if value == "" or table.find(ThemeSchema.SOUNDS, value) then
            return value
        end
        return assetId(value)
    end,
    text = function(_, value)
        if type(value) ~= "string" then
            return nil
        end
        return string.sub(value, 1, LONGEST_TEXT)
    end,
    placements = function(_, value)
        if type(value) ~= "table" then
            return nil
        end
        local out, count = {}, 0
        for key, place in pairs(value) do
            if shortName(key) and type(place) == "table" and count < MOST_PLACEMENTS then
                local x, y, w, h = place.x, place.y, place.w, place.h
                if type(x) == "number" and type(y) == "number" and type(w) == "number" and type(h) == "number" then
                    out[key] = {
                        x = math.clamp(math.floor(x), -4000, 8000),
                        y = math.clamp(math.floor(y), -4000, 8000),
                        w = math.clamp(math.floor(w), 40, 4000),
                        h = math.clamp(math.floor(h), 24, 4000)
                    }
                    count += 1
                end
            end
        end
        return next(out) and out or nil
    end,
    propertyLayouts = function(_, value)
        if type(value) ~= "table" then
            return nil
        end
        local out, count = {}, 0
        for typeName, layout in pairs(value) do
            if shortName(typeName) and type(layout) == "table" and count < MOST_TYPES then
                local cleaned = {
                    order = nameList(layout.order),
                    hidden = nameList(layout.hidden),
                    pinned = nameList(layout.pinned)
                }
                if next(cleaned) then
                    out[typeName] = cleaned
                    count += 1
                end
            end
        end
        return next(out) and out or nil
    end
}

function ThemeSchema.validate(entry, value)
    if value == nil then
        return nil
    end
    return VALIDATORS[entry.kind](entry, value)
end

local function equal(first, second)
    if type(first) ~= "table" or type(second) ~= "table" then
        return first == second
    end
    for key, value in pairs(first) do
        if not equal(value, second[key]) then
            return false
        end
    end
    for key in pairs(second) do
        if first[key] == nil then
            return false
        end
    end
    return true
end

function ThemeSchema.clean(doc)
    local out = { v = 4 }
    if type(doc) ~= "table" then
        return out
    end
    for _, entry in ipairs(ThemeSchema.ENTRIES) do
        local value = ThemeSchema.validate(entry, ThemeSchema.get(doc, entry.path))
        if value ~= nil and not equal(value, entry.default) then
            ThemeSchema.set(out, entry.path, value)
        end
    end
    return out
end

return ThemeSchema
