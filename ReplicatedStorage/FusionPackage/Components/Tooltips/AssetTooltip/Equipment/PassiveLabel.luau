local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PassiveProcessor = require(Package.Components.Processors.Passive)
local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    Button = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    TextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Icon_26pxButton = require(Package.Components.Base.Button.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SmallRarityStar = require(Package.Components.Tooltips.AssetTooltip.Equipment.SmallRarityStar)
}

type Properties = StyledBlock.Properties & {
    PassiveStates: PassiveProcessor.State,
    UnitStates: UnitProcessor.State?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    HideUpgrade: Fusion.UsedAs<boolean>?,
    HideSourceLabel: Fusion.UsedAs<boolean>?,
    Animated: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Padding = UDim.new(0, 6),
    StrokeTransparency = 0.5,
    CornerRadius = UDim.new(0, 4),
    Animated = true
}

return function(scope: Fusion.Scope, props: Properties)
    const SharedTextProcessors = require("../../../../TextProcessors")
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local passiveStates: PassiveProcessor.State = props.PassiveStates
    local isCollapsed = scope:Value(false)

    local hasName = scope:IsValid(passiveStates.Name)
    local hasAccent = scope:IsValid(passiveStates.GlowGradient)
    local isGlowing = scope:And(scope:Not(hasAccent), scope:IsEqual(passiveStates.Rarity, "Mythic"))

    local hasRequiredUpgrade = not props.HideUpgrade
        and scope:Computed(function(use, scope: typeof(scope))
            local requiredUpgrade = use(passiveStates.RequiredUpgrade) or 0
            return requiredUpgrade ~= 0
        end)

    -- Styling
    local gradient = scope:Fallback(passiveStates.GlowGradient, passiveStates.Gradient)
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient
    })

    -- Functions
    local function onCollapse()
        isCollapsed:set(not peek(isCollapsed))
    end

    return scope:StyledBlock(Utils.merge(props, {
        Name = "",
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 1)
            },
            Name = scope:StyledBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 6),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6)
                    },
                    Collapse = scope:Computed(function(use, scope: typeof(scope))
                        return scope:Icon_26px({
                            Icon = Images.Icons_26px.DownArrow,
                            MirrorYAxis = isCollapsed,
                            LayoutOrder = 20
                        })
                    end),
                    Random = scope:Computed(function(use, scope: typeof(scope))
                        if not use(passiveStates.HasRandomizedParameters) then
                            return
                        end

                        return scope:Icon_26px({
                            Icon = Images.Icons_26px.Dice,
                            ImageGradient = scope:ScrollingGradient({
                                ColorSequence = passiveStates.Gradient
                            }),
                            GradientRotation = 45,
                            LayoutOrder = 10,

                            [Keys.Tooltip] = scope:Computed(function(use)
                                local parameterRolls = use(passiveStates.Values) or {}
                                if next(parameterRolls) then
                                    local displayValues = {}
                                    for index, value in parameterRolls do
                                        displayValues[index] = Utils.roundNumber(value, 3)
                                    end
                                    return table.concat(displayValues, ", ")
                                end
                            end)
                        })
                    end),
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(passiveStates.Name) or ""
                            local formattedName = Utils.color(Utils.weight(name, "ExtraBold"), Colors.White)

                            if use(props.HideSourceLabel) then
                                return formattedName
                            end
                            return `$Label {formattedName}`
                        end),
                        TextSize = 18,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                        Processors = {
                            ["$Label"] = function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                                return {
                                    GuiObject = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local source = use(passiveStates.Source)
                                            if source then
                                                return `{source} Passive`
                                            end
                                            return "Passive"
                                        end),
                                        TextGradient = scrollingGradient,
                                        GradientRotation = 0,
                                        TextSize = textProps.TextSize,
                                        FontFace = textProps.FontFace
                                    })
                                }
                            end
                        },

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                Styling = {
                    scope:RoundFrame({
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 0)
                    }),
                    Collapse = scope:Button({
                        Size = UDim2.fromScale(1, 1),

                        [Keys.Tooltip] = scope:Switch(isCollapsed)({
                            Default = "Collapse",
                            [true] = "Expand"
                        }),

                        [OnEvent("Activated")] = onCollapse
                    })
                }
            }),
            Description = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Visible = scope:Not(isCollapsed),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = passiveStates.Description,
                        TextSize = 18,
                        TextTransparency = 0.25,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextWrapped = true,
                        Processors = scope:TextProcessors(Utils.merge(props, {
                            TooltipProcessors = SharedTextProcessors.Unit
                        }))
                    })
                }
            }),
            Footer = scope:Block({
                Size = UDim2.new(1, 0, 0, 6),
                AutomaticSize = Enum.AutomaticSize.Y,
                Visible = scope:Not(isCollapsed),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 2)
                    },
                    RequiredUpgrade = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasRequiredUpgrade) then
                            return scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 6),
                                        PaddingBottom = UDim.new(0, 6)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local requiredUpgrade = use(passiveStates.RequiredUpgrade) or 0
                                            return `Passive unlocks on Upgrade {Utils.transparency(
                                                Utils.weight(requiredUpgrade, "ExtraBold"),
                                                0
                                            )}!`
                                        end),
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextWrapped = true
                                    })
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black
                                }
                            })
                        end
                    end)
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            },
            Glow = scope:Computed(function(use, scope: typeof(scope))
                if use(isGlowing) then
                    return scope:Stroke({
                        Thickness = 1,
                        Inset = 0,
                        Color = Colors.White,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = scrollingGradient
                            }
                        }
                    })
                end
            end)
        },
        Overlay = {
            props.Overlay,

            scope:Stroke({
                Thickness = scope:Switch(hasAccent)({ [true] = 1, Default = 2 }),
                Inset = 2,
                Color = scope:Switch(hasAccent)({ [true] = Colors.White, Default = Colors.DarkGray }),
                Transparency = scope:Switch(hasAccent)({ [true] = 0.7, Default = 0.5 }),
                CornerRadius = props.CornerRadius,
                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(hasAccent) then
                        return nil
                    end
                    return scope:New "UIGradient" { Color = passiveStates.GlowGradient, Rotation = 30 }
                end)
            }),
            scope:Stroke({
                Thickness = 2,
                Color = Colors.Black,
                Transparency = props.StrokeTransparency,
                CornerRadius = props.CornerRadius
            })
        }
    }))
end
