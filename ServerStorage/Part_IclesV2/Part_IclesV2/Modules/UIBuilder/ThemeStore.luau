--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeStore  -  the saved theme as text: the ThemeJSON plugin setting, the export code and the
    theme code box. A theme is one document (ThemeSchema); T holds its inputs and T.Doc the rest.
      ThemeStore.document()              the theme in T as a clean document
      ThemeStore.encode()                that document as ThemeJSON (version 4, with every version 3
                                         key written out so an older build reads them)
      ThemeStore.exportCode()            that document as an export code (ThemeCode)
      ThemeStore.decode(text)            an export code or a version 3 / 4 JSON read into the theme's
                                         inputs (Color3s, alphas 0..1, mode, text size, font,
                                         background) and `doc`; nil if unreadable. Missing settings
                                         take their defaults
      ThemeStore.fromDocument(doc)       a document read into the inputs, as decode does
      ThemeStore.apply(theme)            writes a decoded theme into T and refreshes
      ThemeStore.load(text)              decode and apply
      ThemeStore.hold(), putBack(held)   T's inputs kept and written back around a drawing in another
                                         theme (UIBuilder.withTheme)
      ThemeStore.setDraft(doc)           the Theme Editor's unsaved theme (nil for none): every build
                                         while it is set shows it, so a rebuild mid-edit keeps it
      ThemeStore.loadForBuild(plugin)    the draft, else the saved ThemeJSON, else the default
                                         theme (C.DEFAULT_THEME_CODE); before Build
      ThemeStore.defaultDocument()       the default theme as a new document (the editors' Reset)
      ThemeStore.normalizeAssetId(text)  "123" -> "rbxassetid://123"
      ThemeStore.moveToDefaults(plugin)  the one-time move to the default look; before load
      ThemeStore.defaultsMove(saved, scale)  what that move saves, from the saved settings alone
]]

local HttpService = game:GetService("HttpService")

local C = require(script.Parent.Constants)
local ThemeModes = require(script.Parent.ThemeModes)
local ThemeSchema = require(script.Parent.ThemeSchema)
local ThemeCode = require(script.Parent.ThemeCode)
local T = C.T

local ThemeStore = {}

local COLOR_KEYS = { "accent", "bg", "blob", "slider", "scrollBar", "textAccent" }
local INPUT_OF = {
    accent = "InputAccent",
    bg = "InputBg",
    blob = "InputBlob",
    slider = "InputSlider",
    scrollBar = "InputScrollBar",
    textAccent = "TextAccent"
}

function ThemeStore.normalizeAssetId(text)
    text = (text or ""):match("^%s*(.-)%s*$")
    if text == "" then
        return ""
    end
    if text:match("^%d+$") then
        return "rbxassetid://" .. text
    end
    return text
end

-- The version 3 keys as T holds them now.
local function inputsOf()
    local inputs = {
        mode = T.Mode,
        textSize = T.TextSize,
        panelAlpha = math.floor(T.InputPanelAlpha * 100 + 0.5),
        blobAlpha = math.floor(T.InputBlobAlpha * 100 + 0.5),
        font = T.Font.Name,
        bgImage = T.BgImage or "",
        bgImageAlpha = math.floor((T.BgImageTransparency or 1) * 100 + 0.5)
    }
    for _, key in ipairs(COLOR_KEYS) do
        inputs[key] = C.color3ToHex(T[INPUT_OF[key]])
    end
    return inputs
end

function ThemeStore.document()
    local doc = ThemeSchema.clean(T.Doc)
    for key, value in pairs(inputsOf()) do
        ThemeSchema.set(doc, key, value)
    end
    return ThemeSchema.clean(doc)
end

function ThemeStore.encode()
    local doc = ThemeStore.document()
    for key, value in pairs(inputsOf()) do
        doc[key] = value
    end
    return HttpService:JSONEncode(doc)
end

function ThemeStore.exportCode()
    return ThemeCode.encode(ThemeStore.document())
end

-- A document from an export code or a JSON code (version 3 or 4); nil when it is neither.
local function documentFrom(text)
    if type(text) ~= "string" or text == "" then
        return nil
    end
    if string.find(text, ThemeCode.PREFIX, 1, true) then
        return (ThemeCode.decode(text))
    end
    local ok, data = pcall(function()
        return HttpService:JSONDecode(text)
    end)
    if not ok or type(data) ~= "table" then
        return nil
    end
    return ThemeSchema.clean(data)
end

function ThemeStore.fromDocument(doc)
    local function value(path)
        return ThemeSchema.value(doc, path)
    end
    local theme = { doc = doc }
    for _, key in ipairs(COLOR_KEYS) do
        theme[key] = C.hexToColor3(value(key))
    end
    theme.font = value("font")
    theme.bgImage = value("bgImage")
    theme.bgImageTransparency = value("bgImageAlpha") / 100
    theme.panelAlpha = value("panelAlpha") / 100
    theme.blobAlpha = value("blobAlpha") / 100
    theme.mode = ThemeModes.get(value("mode")).Id
    theme.textSize = ThemeModes.textSize(value("textSize"))
    return theme
end

function ThemeStore.decode(text)
    local doc = documentFrom(text)
    if not doc then
        return nil
    end
    return ThemeStore.fromDocument(doc)
end

-- Mutates T (the shared theme table). Before Build nothing needs repainting.
function ThemeStore.apply(theme)
    for _, key in ipairs(COLOR_KEYS) do
        T[INPUT_OF[key]] = theme[key]
    end
    T.BgImage = theme.bgImage
    T.BgImageTransparency = theme.bgImageTransparency
    T.InputPanelAlpha = theme.panelAlpha
    T.InputBlobAlpha = theme.blobAlpha
    T.Mode = theme.mode
    T.TextSize = theme.textSize
    T.Font = ThemeSchema.fontEnum(theme.font) or T.Font
    T.Doc = theme.doc
    C.refresh()
end

function ThemeStore.hold()
    local held = {
        Mode = T.Mode,
        TextSize = T.TextSize,
        Font = T.Font,
        Doc = T.Doc,
        BgImage = T.BgImage,
        BgImageTransparency = T.BgImageTransparency,
        InputPanelAlpha = T.InputPanelAlpha,
        InputBlobAlpha = T.InputBlobAlpha
    }
    for _, key in ipairs(COLOR_KEYS) do
        held[INPUT_OF[key]] = T[INPUT_OF[key]]
    end
    return held
end

function ThemeStore.putBack(held)
    for name, value in pairs(held) do
        T[name] = value
    end
    C.refresh()
end

function ThemeStore.load(text)
    local theme = ThemeStore.decode(text)
    if not theme then
        return false
    end
    ThemeStore.apply(theme)
    return true
end

local draft = nil

function ThemeStore.setDraft(doc)
    draft = doc
end

function ThemeStore.defaultDocument()
    return documentFrom(C.DEFAULT_THEME_CODE)
end

-- No saved theme, or one no longer readable: the default theme.
function ThemeStore.loadForBuild(plugin)
    if draft then
        ThemeStore.apply(ThemeStore.fromDocument(draft))
        return true
    end
    return ThemeStore.load(plugin:GetSetting("ThemeJSON")) or ThemeStore.load(C.DEFAULT_THEME_CODE)
end

-- The one-time move to the default look (Ashen Grace). No readable saved theme: all of
-- it, the UI scale too. A built-in look (any mode but Custom, in any colours): the
-- default theme, keeping the user's UI scale. A Custom theme is the user's own and stays.
-- A UI scale never saved stays the size it showed (LEGACY_UI_SCALE_PERCENT).
ThemeStore.DEFAULTS_VERSION = 3
local LEGACY_UI_SCALE_PERCENT = 100

-- `saved`: the decoded ThemeJSON or nil; `savedScale`: the UIScale setting or nil.
-- Returns { theme = "clear" | "keep", uiScale = percent to save or nil }.
function ThemeStore.defaultsMove(saved, savedScale)
    if saved == nil then
        return { theme = "clear", uiScale = C.DEFAULT_UI_SCALE_PERCENT }
    end
    local move = { theme = saved.mode == "Custom" and "keep" or "clear" }
    if savedScale == nil then
        move.uiScale = LEGACY_UI_SCALE_PERCENT
    end
    return move
end

-- Runs defaultsMove once per user (setting ThemeDefaults), before load and before
-- QOLWiring reads the UI scale; a scale it writes takes UIScaleBase with it.
function ThemeStore.moveToDefaults(pluginn)
    if pluginn:GetSetting("ThemeDefaults") == ThemeStore.DEFAULTS_VERSION then
        return
    end
    local raw = pluginn:GetSetting("ThemeJSON")
    local saved = nil
    if type(raw) == "string" and raw ~= "" then
        local ok, data = pcall(function()
            return HttpService:JSONDecode(raw)
        end)
        if ok and type(data) == "table" then
            saved = data
        end
    end
    local move = ThemeStore.defaultsMove(saved, tonumber(pluginn:GetSetting("UIScale")))
    if move.theme == "clear" then
        pluginn:SetSetting("ThemeJSON", "")
    end
    if move.uiScale then
        pluginn:SetSetting("UIScale", move.uiScale)
        pluginn:SetSetting("UIScaleBase", C.BASE_UI_SCALE)
    end
    pluginn:SetSetting("ThemeDefaults", ThemeStore.DEFAULTS_VERSION)
end

return ThemeStore
