local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    LeaderboardPlayerName = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.PlayerName)
}

export type Properties = ThemedBlock.Properties & {
    Stat: Fusion.UsedAs<string>,
    Key: Fusion.UsedAs<string | number>,
    OnViewProfile: ((username: string) -> ())?,
    Value: Fusion.UsedAs<number>,
    Rank: Fusion.UsedAs<number>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 28),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),

    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local rankText = scope:Computed(function(use, scope: typeof(scope))
        local rank = use(props.Rank)
        if rank == nil then
            return "..."
        end

        if rank == "Unranked" or rank == 0 then
            return "..."
        end

        if typeof(rank) == "number" then
            return string.format("#%d", rank)
        end

        return "???"
    end)

    -- Format Value
    local formatterName = scope:Fallback(props.ValueFormatter, scope:Switch(props.Stat)(Constants.StatFormatters))
    local valueFormatter = scope:KeyOf(Utils, formatterName)

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromOffset(48, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = rankText,
                TextSize = 18,
                TextTransparency = 0.5,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextXAlignment = Enum.TextXAlignment.Left
            }),
            scope:LeaderboardPlayerName({
                Key = props.Key,
                Value = props.Value,
                OnViewProfile = props.OnViewProfile,
                LayoutOrder = 10
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(valueFormatter, props.Value),
                TextSize = 18,
                TextTransparency = 0.25,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                TextXAlignment = Enum.TextXAlignment.Right,
                LayoutOrder = 20
            })
        }
    }))
end
