local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitArray = require(Package.Components.Menu.TraitReroll.TraitArray),
    TraitProcessor = require(Package.Components.Processors.Trait),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = UnitProcessor.Properties & {
    UnitStates: UnitProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local unitStates: UnitProcessor.State = props.UnitStates or scope:UnitProcessor(props)
    local traitHistory = scope:KeyOf(unitStates.Data, "TraitHistory")
    local traitRollAmount = scope:KeyOf(unitStates.Data, "TraitRollAmount")

    -- Styling
    local _intro = scope:Intro(12)

    scope:PromptWindow({
        Size = UDim2.fromOffset(560, 0),
        Gradient = props.Gradient,
        HideCloseButton = true,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = "Trait History",
                Icon = Images.Icons_26px.Stats
            }),
            Content = scope:Block({
                Size = UDim2.new(1, 0, 0, 500),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Your Unit",
                        TextSize = 20,
                        TextGradient = props.Gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 5
                    }),
                    Stats = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 10,

                        [Children] = {
                            TotalCount = scope:DarkGrayBlock({
                                Size = UDim2.new(1, 0, 0, 36),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                BackgroundTransparency = 0.5,
                                Padding = UDim.new(0, 8),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Dice,
                                        GradientRotation = 45
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Reroll Count",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use)
                                            local traitRollAmount = use(traitRollAmount) or 0
                                            return Utils.formatNumber(traitRollAmount)
                                        end),
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            }),
                            ID = scope:DarkGrayBlock({
                                Size = UDim2.new(1, 0, 0, 36),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                BackgroundTransparency = 0.5,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Friend,
                                        GradientRotation = 45
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Unit ID",
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use)
                                            local unitId = use(unitStates.ID) or 0
                                            return string.split(unitId, "#")[2]
                                        end),
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Last 50 Traits",
                        TextSize = 20,
                        TextGradient = props.Gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 15
                    }),
                    History = scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 0),
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,

                        ItemCount = scope:Length(traitHistory),
                        ItemPadding = 4,
                        ItemHeight = 36,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                            local scope = innerScope(scope, Fusion, State, Components)

                            local traitName = scope:KeyOf(traitHistory, index, 1)
                            local rollTime = scope:KeyOf(traitHistory, index, 2)
                            local traitStates = scope:TraitProcessor({
                                Trait = traitName
                            })
                            local gradient = scope:ScrollingGradient({
                                ColorSequence = traitStates.Gradient
                            })

                            return scope:DarkGrayBlock({
                                Size = UDim2.new(1, 0, 0, 36),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:Icon_26px({
                                        Icon = scope:Switch(traitName)(Images.Icons_26px),
                                        ImageGradient = gradient,
                                        GradientRotation = 45
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = traitStates.Name,
                                        TextSize = 18,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use)
                                            local rollTime = use(rollTime) or 0
                                            return os.date("%c", rollTime)
                                        end),
                                        TextSize = 18,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Right,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        end,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
