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

local AbilityProcessor = require(Package.Components.Processors.Ability)
local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Button = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    TextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Icon_26pxButton = require(Package.Components.Base.Button.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SmallRarityStar = require(Package.Components.Tooltips.AssetTooltip.Equipment.SmallRarityStar),
    TooltipLabel = require(Package.Components.Tooltips.Styling.Label)
}

export type Properties = StyledBlock.Properties & {
    AbilityStates: AbilityProcessor.State,
    UnitStates: UnitProcessor.State?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    HideUpgrade: Fusion.UsedAs<boolean>?,
    Animated: boolean?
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

    -- States
    local abilityStates: AbilityProcessor.State = props.AbilityStates
    local isCollapsed = scope:Value(false)

    local hasName = scope:IsValid(abilityStates.Name)
    local isGlowing = scope:IsEqual(abilityStates.Rarity, "Mythic")

    local hasRequiredUpgrade = not props.HideUpgrade
        and scope:Computed(function(use, scope: typeof(scope))
            local requiredUpgrade = use(abilityStates.RequiredUpgrade) or 0
            return requiredUpgrade ~= 0
        end)

    -- Styling
    local gradient = abilityStates.Gradient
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
                        if use(abilityStates.HasRandomizedParameters) then
                            return scope:Icon_26px({
                                Icon = Images.Icons_26px.Dice,
                                ImageGradient = scope:ScrollingGradient({
                                    ColorSequence = abilityStates.Gradient
                                }),
                                GradientRotation = 45,
                                LayoutOrder = 10,

                                [Keys.Tooltip] = scope:Computed(function(use)
                                    local parameterRolls = use(abilityStates.Values) or {}
                                    if next(parameterRolls) then
                                        local displayValues = {}
                                        for index, value in parameterRolls do
                                            displayValues[index] = Utils.roundNumber(value, 3)
                                        end
                                        return table.concat(displayValues, ", ")
                                    end
                                end)
                            })
                        end
                    end),
                    scope:SplitTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(abilityStates.Name) or ""
                            local source = use(abilityStates.Source)
                            local formattedName = Utils.color(Utils.weight(name, "ExtraBold"), Colors.White)

                            if source then
                                return `$Label {formattedName}`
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
                                            local source = use(abilityStates.Source)
                                            if source then
                                                return `{source} Ability`
                                            end
                                            return "Ability"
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
                        Text = abilityStates.Description,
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
                    Cooldown = scope:StyledBlock({
                        Wraps = true,
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 6),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 6),
                                PaddingBottom = UDim.new(0, 6)
                            },
                            scope:Computed(function(use, scope: typeof(scope))
                                local labels = {}
                                local cooldown = use(abilityStates.Cooldown)
                                local cooldownType = use(abilityStates.CooldownType)
                                local maximumUses = use(abilityStates.MaximumUses)
                                -- An ability with uses only shows a cooldown it really
                                -- has (its blank one is 0s)
                                local hasCooldown = maximumUses == nil or (cooldown ~= nil and cooldown > 0)
                                if cooldown ~= nil and hasCooldown then
                                    table.insert(labels, `{Utils.formatNumber(cooldown)}s CD`)
                                end
                                if cooldownType and hasCooldown then
                                    local name = if cooldownType == "PerPlayer" then "Per Player" else cooldownType
                                    table.insert(labels, `{name} Cooldown`)
                                end
                                if maximumUses ~= nil then
                                    local remaining = use(abilityStates.RemainingUses)
                                    local amount = if remaining ~= nil then remaining else maximumUses
                                    table.insert(labels, `{amount} {if amount == 1 then "Use" else "Uses"}`)

                                    -- Shared uses: spent by any unit with this ability,
                                    -- so say who shares them
                                    local usesType = use(abilityStates.UsesType)
                                    if usesType == "Global" then
                                        table.insert(labels, "Global")
                                    elseif usesType == "PerPlayer" then
                                        table.insert(labels, "Per Player")
                                    end
                                end

                                local output = {}
                                for index, text in labels do
                                    output[index] = scope:TooltipLabel({
                                        Text = text,
                                        TextSize = 16,
                                        LayoutOrder = index
                                    })
                                end
                                return output
                            end)
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.DarkerGray
                        }
                    }),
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
                                            local requiredUpgrade = use(abilityStates.RequiredUpgrade) or 0
                                            return `Ability unlocks on Upgrade {Utils.transparency(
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
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                Transparency = 0.5,
                CornerRadius = props.CornerRadius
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
