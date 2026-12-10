local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PlayerIcon = require(Package.Components.Icons.Player),
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    Index: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local tournamentStates = props.TournamentStates

    -- States
    local userId = scope:KeyOf(tournamentStates.Team, props.Index)

    -- Styling
    local gradient = tournamentStates.Gradient

    return scope:PlayerIcon({
        Size = props.Size or UDim2.fromOffset(64, 64),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        UserId = userId,
        BackgroundColor3 = Colors.Black,
        BackgroundTransparency = 0,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            props[Children],

            scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkGray,
                CornerRadius = props.CornerRadius
            })
        }
    })
end
