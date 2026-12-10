local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local LeaderboardFill = require(Package.Components.Labels.Title.Fill.Leaderboard)
local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    GradientShine = require(Package.Components.Effects.GradientShine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Sparkles = require(Package.Components.Effects.Sparkles),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    LeaderboardFill = require(Package.Components.Labels.Title.Fill.Leaderboard)
}
type Properties = LeaderboardFill.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 4)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local titleStates: TitleProcessor.State = props.TitleStates or scope:TitleProcessor(props)

    return scope:LeaderboardFill(Utils.merge(props, {
        TitleStates = titleStates,

        [Children] = {
            props[Children],

            BackDecal = scope:Frame({
                Size = UDim2.fromOffset(64, 64),
                Position = UDim2.fromScale(1, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ZIndex = -1000,

                [Children] = {
                    scope:Image({
                        Size = UDim2.new(1, 4, 1, 4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://89850403330997",
                        ImageColor3 = Colors.Black,
                        ZIndex = -1000
                    }),
                    scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        Image = "rbxassetid://89850403330997"
                    })
                }
            })
        }
    }))
end
