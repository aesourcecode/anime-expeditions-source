local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

const AscensionPresentation = require("../../Labels/StyledIconLabel/AscensionPresentation")
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StarIcon = require(Package.Components.Decals.StarIcon),
    Block = require(Package.Components.Base.Block),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AscensionIconLabel = AscensionPresentation
}

type Properties = {
    Ascension: Fusion.UsedAs<number>,
    [any]: any
}

const function AscensionTooltip(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Each row's label renders this tooltip again, as the public label would.
    const function loadLabelTooltip(): AscensionPresentation.TooltipFactory
        return function(scope: Fusion.Scope, ascension: Fusion.UsedAs<number>): Fusion.Child
            return AscensionTooltip(scope, {
                Ascension = ascension
            })
        end
    end

    -- States
    local ascension = scope:Fallback(props.Ascension, 0)

    -- Styling
    local gradient = Colors.Gradients.Legendary

    return scope:BaseTooltip({
        Title = "Unit Ascension",
        Subtitle = scope:Output(string.format, "Ascension %i/3", ascension),
        SubtitleGradient = scope:ScrollingGradient({
            ColorSequence = gradient
        }),
        Description = "Units gain bonus stats depending on their ascension!",
        Gradient = gradient,

        Content = {
            scope:ForPairs(table.create(3, true), function(use, scope: typeof(scope), ascensionIndex: number)
                local ascensionStats = scope:KeyOf(Dependencies.Information.Ascensions.Stats, ascensionIndex)
                local isLocked = scope:IsLessThan(ascension, ascensionIndex)

                return ascensionIndex,
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = ascensionIndex,

                        [Children] = {
                            scope:AscensionIconLabel({
                                Ascension = ascensionIndex,
                                Gradient = scope:Switch(isLocked)({
                                    [true] = Colors.Gradients.LightGrey,
                                    [false] = gradient
                                }),
                                ImageTransparency = scope:Switch(isLocked)({
                                    [true] = 0.5,
                                    [false] = 0
                                })
                            }, loadLabelTooltip),
                            scope:DarkGrayBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local ascensionStats = use(ascensionStats) or {}
                                            local formattedStats = {}

                                            for stat, value in ascensionStats do
                                                local displayName = Constants.StatDisplayNames[stat] or stat
                                                local prefix = if value >= 0 then "+" else ""
                                                table.insert(
                                                    formattedStats,
                                                    `{prefix}{Utils.roundNumber(1 + value, 2)}x {displayName}`
                                                )
                                            end
                                            return table.concat(formattedStats, ", ")
                                        end),
                                        TextTransparency = scope:Switch(isLocked)({
                                            [true] = 0.5,
                                            [false] = 0
                                        }),
                                        TextSize = 18,
                                        TextWrapped = true,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    })
                                },
                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill,
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    }
                                }
                            })
                        }
                    })
            end)
        }
    })
end

return AscensionTooltip
