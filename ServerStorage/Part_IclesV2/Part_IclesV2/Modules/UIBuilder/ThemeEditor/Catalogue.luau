--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Catalogue  -  what the Theme Editor lists: its parts by mode, and each part's page as sections of
    ThemeSchema entries, built from the schema's own `part` and `layer` so a new setting shows where
    its entry says.
      Catalogue.parts(mode) -> { { key, label, group, locked } }: every part in Custom; in a built-in
        mode its own parts, then Custom's locked (greyed, to show what Custom adds)
      Catalogue.page(key, mode) -> { title, note, sections = { { key, title, toggle, follows, entries } } }
        or nil for a part the mode does not list. `toggle`: the section's `.on` entry for a layer that
        can be off; `follows`: the `.on` entry it shows only with (an image's animation, its image)
      Catalogue.partOfSurface(surface) -> the part a Skin surface is edited under (Pick)
      Catalogue.rebuilds(entry) -> whether a change changes which widgets exist, so only a rebuild
        previews it; the rest, sizes and structure included, preview live (Relayout)
      Catalogue.label(entry) -> its label in words ("TitleBarFill" -> "Title bar fill")
    Not listed while nothing reads them: the Studio theme, a label above its value, value alignment,
    per-type property layouts and panel placements; nor a setting its surface does not use (UNUSED).
]]

local ThemeSchema = require(script.Parent.Parent.ThemeSchema)

local Catalogue = {}

local NOT_YET = {
    ["custom.structure.LabelPosition"] = true,
    ["custom.structure.ValueAlign"] = true,
    ["custom.layouts.properties"] = true,
    ["custom.layouts.panels"] = true
}
-- Settings a surface has but does not use: a panel's and a scroll bar's image hold no
-- text (Skin colours the text on title bars, fields and buttons).
local UNUSED = {
    ["custom.surfaces.panel.image.textColor"] = true,
    ["custom.surfaces.scrollBar.image.textColor"] = true
}

local SURFACE_LABELS = {
    panel = { "Panel", "every panel" },
    titleBar = { "Title bar", "the bar atop a panel" },
    field = { "Field", "inputs and dropdowns" },
    button = { "Button", "also lit segments and the selected tab" },
    toggle = { "Toggle", "switches" },
    scrollBar = { "Scroll bar", "a list's scroll bar" }
}

-- Colour roles by what they paint, for the Custom Colours page.
local ROLE_GROUPS = {
    -- "Backgrounds", not "Surfaces": that word names the parts list's group of layered
    -- surfaces.
    { "Backgrounds", { "Panel", "Header", "Band", "Field", "FieldHover", "Selected", "Sunken" } },
    { "Text", { "TextPrimary", "TextHeading", "TextLabel", "TextSecondary", "TextDisabled" } },
    { "Lines", { "Outline", "OutlineHover", "Focus", "Divider", "Rule", "PanelStroke" } },
    { "Accent", { "Accent", "OnAccent", "ToggleOn", "ToggleOff", "KnobOn", "KnobOff", "SliderFill", "ScrollBar" } },
    { "Status", { "Success", "Warning", "Danger" } }
}

local LAYER_TITLES =
    { fill = "Fill", image = "Image", gradient = "Gradient", shadow = "Shadow", outline = "Outline", corner = "Corner" }

function Catalogue.label(entry)
    local label = entry.label or entry.path
    if string.find(label, " ") or not string.find(label, "%u%l+%u") then
        return label
    end
    local words = string.gsub(label, "(%l)(%u)", "%1 %2")
    return string.sub(words, 1, 1) .. string.lower(string.sub(words, 2))
end

local function listed(entry)
    return not NOT_YET[entry.path] and not UNUSED[entry.path]
end

-- The entries whose path starts with `prefix`, in schema order.
local function under(prefix)
    local out = {}
    for _, entry in ipairs(ThemeSchema.ENTRIES) do
        if string.sub(entry.path, 1, #prefix) == prefix and listed(entry) then
            table.insert(out, entry)
        end
    end
    return out
end

-- The entries of a part (and layer, when given), in schema order.
local function ofPart(part, layer, scope)
    local out = {}
    for _, entry in ipairs(ThemeSchema.ENTRIES) do
        if
            entry.part == part
            and (layer == nil or entry.layer == layer)
            and (scope == nil or entry.scope == scope)
            and listed(entry)
        then
            table.insert(out, entry)
        end
    end
    return out
end

local function byPaths(paths)
    local out = {}
    for _, path in ipairs(paths) do
        table.insert(out, ThemeSchema.byPath[path])
    end
    return out
end

local function surfacePage(surface)
    local labels = SURFACE_LABELS[surface]
    local sections = {}
    for _, layer in ipairs(ThemeSchema.SURFACE_LAYERS[surface]) do
        local prefix = "custom.surfaces." .. surface .. "." .. layer .. "."
        local entries = {}
        local animation = {}
        for _, entry in ipairs(under(prefix)) do
            if entry.path ~= prefix .. "on" then
                if string.find(entry.path, "%.anim%.") then
                    table.insert(animation, entry)
                else
                    table.insert(entries, entry)
                end
            end
        end
        local toggle = ThemeSchema.byPath[prefix .. "on"]
        table.insert(sections, { key = layer, title = LAYER_TITLES[layer], toggle = toggle, entries = entries })
        if #animation > 0 then
            table.insert(sections, {
                key = layer .. ".anim",
                title = "Image animation",
                follows = toggle,
                entries = animation
            })
        end
    end
    return { title = labels[1], note = labels[2], sections = sections }
end

local PAGES = {}

function PAGES.Colours(mode)
    local sections = { { key = "base", title = "Base colours", entries = ofPart("Colours", "Base") } }
    if mode ~= "Custom" then
        return { title = "Colours", note = "the mode works out every other colour from these", sections = sections }
    end
    for _, group in ipairs(ROLE_GROUPS) do
        local paths = {}
        for _, role in ipairs(group[2]) do
            table.insert(paths, "custom.roles." .. role)
        end
        table.insert(sections, { key = "roles." .. group[1], title = group[1], entries = byPaths(paths) })
    end
    return { title = "Colours", note = "a role left empty follows the base colours", sections = sections }
end

function PAGES.Fonts(mode)
    local title = { key = "title", title = "Title font", entries = { ThemeSchema.byPath.font } }
    if mode ~= "Custom" then
        return { title = "Title font", note = "panel titles and type names", sections = { title } }
    end
    -- The Text part's Custom entries other than the fonts by role: families, weights,
    -- sizes.
    local families = {}
    for _, entry in ipairs(ofPart("Text", nil, "custom")) do
        if string.sub(entry.path, 1, 13) ~= "custom.fonts." then
            table.insert(families, entry)
        end
    end
    return {
        title = "Fonts",
        note = "a role left empty uses the body font",
        sections = {
            title,
            { key = "roles", title = "Fonts by role", entries = under("custom.fonts.") },
            { key = "families", title = "Families, weights and sizes", entries = families }
        }
    }
end

function PAGES.Background()
    return {
        title = "Background",
        note = "behind every panel",
        sections = {
            { key = "image", title = "Image", entries = ofPart("Background", "Image") },
            { key = "animation", title = "Animation", entries = ofPart("Background", "Animation") }
        }
    }
end

function PAGES.Shape()
    return {
        title = "Shape",
        note = "corners, outlines and switches",
        sections = {
            { key = "shape", title = "Shape", entries = ofPart("Shape") }
        }
    }
end

function PAGES.Motion()
    return {
        title = "Motion",
        note = "how the UI moves",
        sections = {
            { key = "motion", title = "Motion", entries = ofPart("Motion") }
        }
    }
end

function PAGES.Sound()
    local entries = {}
    for _, entry in ipairs(ofPart("Sound")) do
        if entry.path ~= "sound.on" then
            table.insert(entries, entry)
        end
    end
    return {
        title = "Sound",
        note = "Studio's own sounds load for anyone",
        sections = {
            { key = "sound", title = "Sounds", toggle = ThemeSchema.byPath["sound.on"], entries = entries }
        }
    }
end

function PAGES.Layouts()
    return {
        title = "Layouts",
        note = "rows and spacing; per-type layouts come later",
        sections = {
            { key = "rows", title = "Rows", entries = ofPart("Layouts") }
        }
    }
end

local CURATED = {
    { key = "Colours", label = "Colours" },
    { key = "Fonts", label = "Title font" },
    { key = "Background", label = "Background" },
    { key = "Motion", label = "Motion" },
    { key = "Sound", label = "Sound" }
}
local CUSTOM_ONLY = { "Surfaces", "Fonts per role", "Shape", "Layouts" }

function Catalogue.parts(mode)
    local out = {}
    if mode ~= "Custom" then
        for _, part in ipairs(CURATED) do
            table.insert(out, { key = part.key, label = part.label })
        end
        for _, label in ipairs(CUSTOM_ONLY) do
            table.insert(out, { key = nil, label = label, group = "In Custom", locked = true })
        end
        return out
    end
    table.insert(out, { key = "Colours", label = "Colours" })
    table.insert(out, { key = "Fonts", label = "Fonts" })
    table.insert(out, { key = "Background", label = "Background" })
    for _, surface in ipairs(ThemeSchema.SURFACES) do
        table.insert(out, { key = "surface:" .. surface, label = SURFACE_LABELS[surface][1], group = "Surfaces" })
    end
    for _, key in ipairs({ "Shape", "Motion", "Sound", "Layouts" }) do
        table.insert(out, { key = key, label = key })
    end
    return out
end

-- A page exists only for a part the mode lists open: a built-in mode has no surface
-- pages.
function Catalogue.page(key, mode)
    local listed = false
    for _, part in ipairs(Catalogue.parts(mode)) do
        listed = listed or (part.key ~= nil and part.key == key)
    end
    if not listed then
        return nil
    end
    local surface = string.match(key, "^surface:(.+)$")
    if surface then
        return surfacePage(surface)
    end
    local build = PAGES[key]
    return build and build(mode) or nil
end

function Catalogue.partOfSurface(surface)
    return "surface:" .. surface
end

-- Rows moved between sections and panels placed: which widgets exist, so only a rebuild
-- shows them.
local REBUILD_PREFIXES = { "custom.layouts." }

function Catalogue.rebuilds(entry)
    for _, prefix in ipairs(REBUILD_PREFIXES) do
        if string.sub(entry.path, 1, #prefix) == prefix then
            return true
        end
    end
    return false
end

return Catalogue
