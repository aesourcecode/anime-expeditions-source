--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    TypeScale  -  fonts and text sizes for the plugin UI.
      TypeScale.style(inst, role)    font, weight and size for a text role.
      TypeScale.adopt(inst)          maps text built with a literal size onto the theme's sizes.
      TypeScale.watch(screenGui)     adopts text as it is created; returns the connection.
      TypeScale.reapply(screenGui)   restyles every text object (theme font change).
    Roles: Title, Type, Group, Label, LabelSmall, Value, Number, Button, Glyph, Chevron, Caption, Chip,
    Display.
    The Classic mode keeps each builder's own size and draws all text in the theme font.
    Attributes: `_typeRole` names the role (or a Legacy kind for adopted text); `_baseTextSize`
    keeps the literal size adopt() saw first. See RESERVED_ATTRS.md.
]]

local C = require(script.Parent.Constants)
local LAYOUT = C.LAYOUT

local TypeScale = {}

-- Text smaller than this is never drawn; it is also the caption size in both text sizes.
local CAPTION_SIZE = 12

-- size: LAYOUT key. weight / family: MODE.Structure keys. bump: added to the size. bold /
-- fixedWeight: a weight alike in every mode. floor: the least size (else the caption
-- size). family "Soft": the chip face. font: Custom's font for the role (MODE.Fonts).
local ROLES = {
    Title = { size = "TitleText", weight = "TitleWeight", family = "TitleFont", font = "title" },
    Type = { size = "TypeText", weight = "TypeWeight", family = "TypeFont", font = "type" },
    Group = { size = "GroupText", weight = "GroupWeight", font = "group" },
    Label = { size = "Text", weight = "LabelWeight", font = "label" },
    -- A row label too long for its column: caption size, wrapped (Widgets.fitRowLabel).
    LabelSmall = { weight = "LabelWeight", font = "label" },
    Value = { size = "Text", weight = "ValueWeight", font = "value" },
    Number = { size = "Text", weight = "ValueWeight", family = "NumberFont", font = "number" },
    Button = { size = "Text" },
    Glyph = { size = "TitleText" },
    Chevron = { size = "TitleText", bump = 4, bold = true },
    -- A filled triangle chevron: a solid glyph fills its em, so it sits under the caption
    -- size.
    Triangle = { size = "Text", bump = -4, floor = 8 },
    Caption = {},
    -- A chip's word: three under the body size, never under the caption size (12 and 13).
    Chip = { size = "Text", bump = -3, family = "Soft", fixedWeight = Enum.FontWeight.ExtraBold },
    -- A window's headline (the licence reminder's golden rule): the title face, bold,
    -- eight over it.
    Display = { size = "TitleText", bump = 8, family = "TitleFont", bold = true, font = "title" }
}

local function isText(inst)
    return inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")
end

-- Skin's `_Skin...` copies follow their widget's text; styled on their own they would
-- scale twice.
local function isSkinCopy(inst)
    return string.sub(inst.Name, 1, 5) == "_Skin"
end

local CLASSIC_SIZES = {
    Title = 12,
    Type = 11,
    Group = 11,
    Label = 10,
    LabelSmall = 10,
    Value = 10,
    Number = 11,
    Button = 11,
    Glyph = 14,
    Chevron = 8,
    Triangle = 8,
    Caption = 9,
    Chip = 9,
    Display = 18
}

local function fontFor(role)
    local structure = C.MODE.Structure
    local weight = role.fixedWeight or (role.weight and structure[role.weight]) or Enum.FontWeight.Medium
    if role.bold then
        weight = Enum.FontWeight.Bold
    end
    -- Custom's own font for the role; other roles draw as below (with Custom's body
    -- font).
    local own = role.font and C.MODE.Fonts and C.MODE.Fonts[role.font]
    if own then
        return Font.new(own, weight)
    end
    if role.family == "Soft" then
        return C.softFont(weight)
    end
    local family = role.family and structure[role.family] or "Body"
    if family == "Theme" then
        return C.themeFont(weight)
    end
    if family == "Mono" then
        return C.monoFont(Enum.FontWeight.Regular)
    end
    return C.bodyFont(weight)
end

function TypeScale.style(inst, roleName)
    local role = ROLES[roleName]
    inst:SetAttribute("_typeRole", roleName)
    if C.MODE.Structure.Classic then
        inst.Font = C.T.Font
        inst.TextSize = CLASSIC_SIZES[roleName]
        return
    end
    inst.FontFace = fontFor(role)
    inst.TextSize =
        math.max(role.floor or CAPTION_SIZE, (role.size and LAYOUT[role.size] or CAPTION_SIZE) + (role.bump or 0))
end

-- Legacy kinds, decided once from how the text was built; theme-font text is ordinary
-- text.
local function legacyKind(inst, baseSize)
    local own = inst.Font ~= C.T.Font
    if own and (inst.Font == Enum.Font.Code or inst.Font == Enum.Font.RobotoMono) then
        return "LegacyMono"
    end
    if own and inst.Font == Enum.Font.GothamBold then
        return "LegacyBold"
    end
    if inst:IsA("TextLabel") and baseSize >= 12 then
        return "LegacyTitle"
    end
    return "Legacy"
end

local function legacyFont(kind)
    if kind == "LegacyMono" then
        return C.monoFont(Enum.FontWeight.Regular)
    end
    if kind == "LegacyBold" then
        return C.bodyFont(Enum.FontWeight.Bold)
    end
    if kind == "LegacyTitle" then
        return C.themeFont(C.MODE.Structure.TitleWeight)
    end
    return C.bodyFont(Enum.FontWeight.Medium)
end

-- Titles in panels laid out for literal sizes: their boxes cannot take a larger size.
local LEGACY_TITLE_SIZE = 16

-- Literal sizes fall into three bands: captions, body text and titles.
local function legacySize(baseSize)
    if baseSize <= 9 then
        return CAPTION_SIZE
    end
    if baseSize <= 11 then
        return LAYOUT.Text
    end
    return LEGACY_TITLE_SIZE
end

function TypeScale.adopt(inst)
    local kind = inst:GetAttribute("_typeRole")
    if (kind ~= nil and ROLES[kind]) or isSkinCopy(inst) then
        return
    end
    -- Classic: the builder already used the theme font and its own size.
    if C.MODE.Structure.Classic then
        return
    end
    local baseSize = inst:GetAttribute("_baseTextSize")
    if baseSize == nil then
        baseSize = inst.TextSize
        inst:SetAttribute("_baseTextSize", baseSize)
    end
    if kind == nil then
        kind = legacyKind(inst, baseSize)
        inst:SetAttribute("_typeRole", kind)
    end
    inst.FontFace = legacyFont(kind)
    inst.TextSize = legacySize(baseSize)
end

-- Deferred so the builder finishes setting its literal size before it is read.
function TypeScale.watch(screenGui)
    return screenGui.DescendantAdded:Connect(function(inst)
        if isText(inst) then
            task.defer(TypeScale.adopt, inst)
        end
    end)
end

function TypeScale.reapply(screenGui)
    local classic = C.MODE.Structure.Classic
    for _, inst in ipairs(screenGui:GetDescendants()) do
        if isText(inst) and not isSkinCopy(inst) then
            local kind = inst:GetAttribute("_typeRole")
            if classic then
                if not inst:GetAttribute("_noFontOverride") then
                    inst.Font = C.T.Font
                end
            elseif kind ~= nil and ROLES[kind] then
                TypeScale.style(inst, kind)
            else
                TypeScale.adopt(inst)
            end
        end
    end
end

return TypeScale
