local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local Components = {
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
}

type Properties = DarkGrayScrollingFrame.Properties & {
    UpgradeStates: GameUpgradeProcessor.State,
    ButtonStates: ButtonStates.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Confirmed: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0.25,
    ScrollBarBackgroundColor3 = Colors.Black,
    StyledBlockConstructor = Components.ThemedBlock,
    Theme = "Black",
    Active = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates
    local buttonStates: ButtonStates.State = props.ButtonStates

    -- Styling
    local gradient = props.Gradient or upgradeStates.Gradient

    return scope:DarkGrayScrollingFrame(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
        Gradient = gradient,

        Content = {
            props.Content,

            Description = scope:SplitTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = upgradeStates.FormattedDescription,
                TextSize = 18,
                TextTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSelectionSpring),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                Processors = TextProcessors.Unit,
                LayoutOrder = 20
            })
        }
    }))
end
