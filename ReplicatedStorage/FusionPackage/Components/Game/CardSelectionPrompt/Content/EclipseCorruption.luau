local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ButtonStates = require(Package.State.ButtonStates)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local StyledBaseScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase)
local Components = {
    StyledBaseScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
}

type Properties = StyledBaseScrollingFrame.Properties & {
    UpgradeStates: GameUpgradeProcessor.State,
    ButtonStates: ButtonStates.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Confirmed: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 0.25,
    Theme = "Eclipse",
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

    return scope:ThemedBlock(Utils.merge(props, {
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Gradient = gradient,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8)
            },
            scope:StyledBaseScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                Active = false,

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
            })
        }
    }))
end
