local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local BaseTooltip = require(Package.Components.Tooltips.Base)
local SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    UnitTextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor),
    SetUpgradeIcon = require(Package.Components.Gamemodes.Expedition.Set.SetUpgradeIcon),
    SetBadge = require(Package.Components.Gamemodes.Expedition.Set.SetBadge)
}

type Properties = BaseTooltip.Properties & SetProcessor.Properties & {
    SetStates: SetProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(320, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local setStates: SetProcessor.State = props.SetStates or scope:SetProcessor(props)

    -- Styling
    local _intro = scope:Intro(12)
    local brightGradient = scope:Output(Utils.overlay, setStates.Gradient)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = setStates.DisplayName,
        Subtitle = "Card Set",
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = brightGradient
        }),
        Description = scope:Fallback(
            setStates.Description,
            "Collect multiple cards from this set to unlock set bonuses!"
        ),
        Gradient = setStates.Gradient,

        HeaderContent = {
            scope:SetBadge({
                SetStates = setStates,
                LayoutOrder = -10
            })
        },

        Content = {
            scope:ForPairs(
                scope:StableKeys(setStates.SetBonuses),
                function(use, scope: typeof(scope), upgradeKey: string)
                    local requiredAmount = scope:KeyOf(setStates.SetBonuses, upgradeKey)
                    local isDisabled = scope:IsLessThan(setStates.UpgradeCount, requiredAmount)

                    local setStates = scope:SetProcessor({
                        Set = setStates.Set,
                        UpgradeCount = requiredAmount
                    })
                    local upgradeStates = scope:GameUpgradeProcessor({
                        Data = scope:KeyOf(setStates.Bonuses, upgradeKey)
                    })
                    local brightGradient = scope:Output(Utils.overlay, setStates.Gradient)

                    return requiredAmount,
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = requiredAmount,

                            [Children] = {
                                scope:SetUpgradeIcon({
                                    SetStates = setStates,
                                    Disabled = isDisabled
                                }),
                                scope:DarkGrayBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 12),
                                            PaddingRight = UDim.new(0, 12)
                                        },
                                        scope:SplitTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = upgradeStates.FormattedDescription,
                                            TextSize = 18,
                                            TextTransparency = scope:Switch(isDisabled)({
                                                Default = 0,
                                                [true] = 0.5
                                            }),
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                            Processors = TextProcessors.Unit
                                        })
                                    },

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }
                        })
                end
            )
        }
    }))
end
