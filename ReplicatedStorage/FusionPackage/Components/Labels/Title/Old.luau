local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local SplitFlipbook = require(Package.Components.Effects.SplitFlipbook)
local TitleProcessor = require(Package.Components.Processors.Asset.Title)
local Components = {
    SplitFlipbook = require(Package.Components.Effects.SplitFlipbook),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}
type Properties = SplitFlipbook.Properties & TitleProcessor.Properties & {
    TitleStates: TitleProcessor.State?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local titleStates = props.TitleStates or scope:TitleProcessor(props)
    local hasTitle = scope:IsValid(titleStates.Asset)

    return scope:New "Frame" {
        Size = props.Size,
        BackgroundTransparency = 1,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Children] = {
            Content = scope:Computed(function(use, scope: typeof(scope))
                if use(titleStates.IsAnimated) then
                    local position = scope:Switch(props.TextXAlignment)({
                        Default = UDim2.fromScale(0.5, 0.5),
                        [Enum.TextXAlignment.Left] = UDim2.fromScale(0, 0.5),
                        [Enum.TextXAlignment.Right] = UDim2.fromScale(1, 0.5)
                    })
                    local anchorPoint = scope:Switch(props.TextXAlignment)({
                        Default = Vector2.new(0.5, 0.5),
                        [Enum.TextXAlignment.Left] = Vector2.new(0, 0.5),
                        [Enum.TextXAlignment.Right] = Vector2.new(1, 0.5)
                    })

                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = position,
                        AnchorPoint = anchorPoint,
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:SplitFlipbook(Utils.merge(props, {
                                Size = scope:Computed(function(use, scope: typeof(scope))
                                    local imageScale = use(titleStates.ImageScale) or 1
                                    return UDim2.fromScale(6 * imageScale, 6 * imageScale)
                                end),
                                Position = scope:Computed(function(use, scope: typeof(scope))
                                    local position = use(position)
                                    local imageSize = use(titleStates.ImageSize) or Vector2.one
                                    local imageScale = use(titleStates.ImageScale) or 1
                                    local xOffset = (1 - imageSize.X) * 6 * (position.X.Scale - 0.5)
                                    return UDim2.fromScale(position.X.Scale + xOffset * imageScale, position.Y.Scale)
                                end),
                                AnchorPoint = anchorPoint,
                                Images = titleStates.Images,
                                Framerate = titleStates.Framerate,
                                Looped = true
                            }))
                        }
                    }
                end
                return scope:StyledTextLabel(Utils.merge(props, {
                    Size = UDim2.fromScale(1, 1),
                    Text = scope:Switch(hasTitle)({
                        [true] = scope:Output(string.format, "[%s]", titleStates.TitleText),
                        [false] = "No Title"
                    }),
                    TextGradient = scope:ScrollingGradient({
                        ColorSequence = titleStates.TitleGradient
                    }),
                    GradientRotation = 0
                }))
            end)
        }
    }
end
