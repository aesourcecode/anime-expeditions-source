local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon = require(Package.Components.Icons.Icon_26px),
    Processor = require(script.Parent.Processor)
}

export type Properties = {
    Data: Fusion.UsedAs<any>?,
    LayoutOrder: number?,
    Parent: Instance?
}

local BodyFont = Font.fromName("Montserrat", Enum.FontWeight.Bold)
local DescriptionFont = Font.fromName("Montserrat", Enum.FontWeight.Medium)
local HeadingFont = Font.fromName("FredokaOne")
local Width = 360
local RowHeight = 36
local Radius = UDim.new(0, 6)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local view = scope:Processor({ Data = props.Data })
    local showRules = scope:Value(false)
    local fields = {}
    for _, name in
        { "Title", "Timer", "Hint", "Warning", "EnvyVisible", "EnvyTitle", "EnvyTimer", "EnvyHint", "EnvyProgress" }
    do
        fields[name] = scope:KeyOf(view, name)
    end
    for _, side in { "Kaiju", "Homunculi" } do
        for _, name in { "Text", "Detail", "Warning" } do
            fields[side .. "." .. name] = scope:KeyOf(view, side, name)
        end
    end
    local function field(...)
        return fields[table.concat({ ... }, ".")]
    end

    local timerGradient = scope:Computed(function(use)
        return if use(field("Warning")) then Colors.Gradients.Orange else Colors.Gradients.Kaiju
    end)
    local timerText = scope:Computed(function(use)
        local text = use(field("Timer"))
        return if text == "—" then "" else text
    end)
    local title = scope:Computed(function(use)
        local text = use(field("Title"))
        return if text == "Crossing Cooldown" then "Cooldown" else text
    end)
    local envyHint = scope:Computed(function(use)
        return if use(field("EnvyTitle")) == "Find Jealousy" then "Select the imitation" else use(field("EnvyHint"))
    end)

    -- The host TopHUD applies DeviceScale once to the complete group. Passive status
    -- backings remain translucent so the battlefield shows through.
    local function label(parentScope, name, text, position, size, textSize, options)
        options = options or {}
        local result = parentScope:StyledTextLabel({
            Text = text,
            Position = position,
            Size = size,
            TextSize = textSize,
            FontFace = options.FontFace or BodyFont,
            TextColor3 = options.Color or Colors.White,
            TextGradient = options.Gradient,
            GradientRotation = 0,
            TextXAlignment = options.Alignment or Enum.TextXAlignment.Left,
            TextYAlignment = options.VerticalAlignment or Enum.TextYAlignment.Center,
            AutomaticSize = options.AutomaticSize,
            LayoutOrder = options.LayoutOrder,
            TextTruncate = if options.Wrapped then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd,
            TextWrapped = options.Wrapped,
            RichText = false,
            StrokeThickness = 2,
            ZIndex = 3
        })
        result.Name = name
        return result
    end

    local function backing(parentScope, name, size, content, order, transparency)
        return parentScope:New "Frame" {
            Name = name,
            Size = size,
            AutomaticSize = if size.Y == UDim.new() then Enum.AutomaticSize.Y else Enum.AutomaticSize.None,
            BackgroundColor3 = Colors.Black,
            BackgroundTransparency = transparency or 0.55,
            BorderSizePixel = 0,
            Active = false,
            LayoutOrder = order,

            [Children] = {
                parentScope:New "UICorner" { CornerRadius = Radius },
                content
            }
        }
    end

    local detailsButton = scope:PrimaryButton({
        Position = UDim2.fromOffset(324, 0),
        AnchorPoint = Vector2.zero,
        Size = UDim2.fromOffset(36, RowHeight),
        Icon = scope:Computed(function(use)
            return if use(showRules) then Images.Icons_26px.Close else Images.Icons_26px.Question
        end),
        IconSize = UDim2.fromOffset(20, 20),
        Alignment = "Center",
        PaddingLeft = UDim.new(0, 4),
        PaddingRight = UDim.new(0, 4),
        Gradient = Colors.Gradients.DarkGrey,
        [Keys.Tooltip] = scope:Computed(function(use)
            return if use(showRules) then "Close clash details" else "Clash details"
        end),
        [OnEvent("Activated")] = function()
            showRules:set(not peek(showRules))
        end
    })
    detailsButton.Name = "ClashDetailsButton"

    return scope:Block({
        Name = "KaijuEventHUD",
        Size = UDim2.fromOffset(Width, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 6),
        LayoutOrder = props.LayoutOrder,
        Parent = props.Parent,

        [Children] = {
            scope:New "Frame" {
                Name = "ClashRow",
                Size = UDim2.fromOffset(Width, RowHeight),
                BackgroundTransparency = 1,
                LayoutOrder = 10,

                [Children] = {
                    backing(
                        scope,
                        "ClashStatusBacking",
                        UDim2.fromOffset(318, RowHeight),
                        {
                            scope:Icon({
                                Position = UDim2.fromOffset(10, 7),
                                Size = UDim2.fromOffset(22, 22),
                                Icon = Images.Icons_26px.DualSwords,
                                ImageGradient = timerGradient
                            }),
                            label(
                                scope,
                                "ClashStatus",
                                title,
                                UDim2.fromOffset(40, 6),
                                UDim2.fromOffset(182, 24),
                                18,
                                {
                                    FontFace = HeadingFont
                                }
                            ),
                            label(
                                scope,
                                "ClashCountdown",
                                timerText,
                                UDim2.fromOffset(230, 4),
                                UDim2.fromOffset(76, 28),
                                22,
                                {
                                    Color = scope:Computed(function(use)
                                        return if use(field("Warning"))
                                            then Color3.fromRGB(255, 196, 64)
                                            else Colors.White
                                    end),
                                    Alignment = Enum.TextXAlignment.Right
                                }
                            )
                        },
                        nil,
                        scope:Computed(function(use)
                            return if use(field("Warning")) then 0.4 else 0.55
                        end)
                    ),
                    detailsButton
                }
            },
            scope:Computed(function(use, scope: typeof(scope))
                if not use(field("EnvyVisible")) then
                    return
                end
                return backing(scope, "EnvyAlert", UDim2.fromOffset(Width, 38), {
                    label(
                        scope,
                        "EnvyTitle",
                        field("EnvyTitle"),
                        UDim2.fromOffset(10, 3),
                        UDim2.fromOffset(254, 18),
                        16,
                        {
                            Color = Color3.fromRGB(225, 177, 255)
                        }
                    ),
                    label(scope, "EnvyHint", envyHint, UDim2.fromOffset(10, 19), UDim2.fromOffset(254, 16), 12, {
                        FontFace = DescriptionFont
                    }),
                    label(
                        scope,
                        "EnvyCountdown",
                        field("EnvyTimer"),
                        UDim2.fromOffset(276, 5),
                        UDim2.fromOffset(74, 28),
                        18,
                        {
                            Alignment = Enum.TextXAlignment.Right
                        }
                    )
                }, 20, 0.5)
            end),
            scope:Computed(function(use, scope: typeof(scope))
                if not use(showRules) then
                    return
                end
                local content = {
                    scope:New "UIListLayout" {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 4)
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }
                }
                for index, name in { "Kaiju", "Homunculi" } do
                    local laneText = scope:Computed(function(use)
                        return if use(field(name, "Warning"))
                            then use(field(name, "Detail"))
                            else use(field(name, "Text"))
                    end)
                    table.insert(
                        content,
                        scope:New "Frame" {
                            Name = name .. "Row",
                            Size = UDim2.fromOffset(336, 20),
                            BackgroundTransparency = 1,
                            LayoutOrder = index,

                            [Children] = {
                                label(
                                    scope,
                                    name .. "Label",
                                    if name == "Kaiju" then "Monster" else "Chimera",
                                    UDim2.new(),
                                    UDim2.fromOffset(146, 20),
                                    14,
                                    {
                                        Color = if index == 1
                                            then Color3.fromRGB(94, 204, 255)
                                            else Color3.fromRGB(205, 171, 255)
                                    }
                                ),
                                label(
                                    scope,
                                    name .. "Arrival",
                                    laneText,
                                    UDim2.fromOffset(158, 0),
                                    UDim2.fromOffset(178, 20),
                                    16,
                                    {
                                        Alignment = Enum.TextXAlignment.Right
                                    }
                                )
                            }
                        }
                    )
                end
                table.insert(
                    content,
                    label(scope, "ClashHint", field("Hint"), UDim2.new(), UDim2.fromOffset(336, 0), 14, {
                        Wrapped = true,
                        FontFace = DescriptionFont,
                        VerticalAlignment = Enum.TextYAlignment.Top,
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 3
                    })
                )
                table.insert(
                    content,
                    label(
                        scope,
                        "ClashRules",
                        "When monsters from each path meet in the middle they combine into a greater threat. This beast can singlehandedly destroy the players base."
                            .. "\n\nIf one monster reaches the middle and none of the other type appear within 5 seconds they'll become enraged, roaring and stunning all units for 2s."
                            .. "\n\nSome monsters may burrow to an alternate spawn with a shorter path to the middle."
                            .. "\nJealousy may imitate a player unit, if not discovered and stopped within 10s she spawns as a merged monster on an alternate path.",
                        UDim2.new(),
                        UDim2.fromOffset(336, 0),
                        14,
                        {
                            Wrapped = true,
                            FontFace = DescriptionFont,
                            VerticalAlignment = Enum.TextYAlignment.Top,
                            AutomaticSize = Enum.AutomaticSize.Y,
                            LayoutOrder = 4
                        }
                    )
                )
                return backing(scope, "ClashDetails", UDim2.fromOffset(Width, 0), content, 30, 0.25)
            end)
        }
    })
end
