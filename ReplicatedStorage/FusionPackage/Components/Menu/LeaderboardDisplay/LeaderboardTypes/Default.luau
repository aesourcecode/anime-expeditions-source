local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Leaderboard = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    LeaderboardProcessor = require(Package.Components.Processors.Leaderboard),
    Leaderboard = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard)
}
export type Properties = Leaderboard.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 12),

    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local leaderboardName = scope:AttributeOf(props.Adornee, "LeaderboardName")
    local leaderboardStates = scope:LeaderboardProcessor({
        LeaderboardName = leaderboardName,
        DisplayCount = 100
    })

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = leaderboardStates.DisplayName,
                TextSize = 28,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:Leaderboard({
                LeaderboardStates = leaderboardStates,
                Theme = "DarkGray",
                LayoutOrder = 10,
                UIScale = props.UIScale,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
