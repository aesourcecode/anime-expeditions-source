local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    Block = Block,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Stroke = require(Package.Components.Base.Stroke),
    GrayLabel = require(Package.Components.Labels.GrayLabel),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat)
}

type Properties = Block.Properties & {
    MapStates: MapProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local mapStates = props.MapStates

    local gamemodeStats = scope:Switch(mapStates.Gamemode)({
        Default = { "FastestTime", "ClearCount" },
        Infinite = { "HighestWave", "ClearCount" }
    })

    return scope:Block(Utils.merge(props, {
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 12),

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Vertical,
                Padding = UDim.new(0, 4),

                [Children] = {
                    scope:ForPairs(gamemodeStats, function(use, scope: typeof(scope), index: number, stat: string)
                        return index,
                            scope:GrayLabel({
                                Size = UDim2.new(1, 0, 0, 40),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Text = Constants.StatDisplayNames[stat] or stat,
                                Padding = UDim.new(0, -2),
                                LayoutOrder = index,

                                [Children] = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:FormattedStat({
                                        Stat = stat,
                                        Value = scope:Fallback(mapStates[stat], 0)
                                    }),
                                    TextSize = 18,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            })
                    end)
                }
            })
        }
    }))
end
