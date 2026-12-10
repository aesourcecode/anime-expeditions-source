local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DialogueProcessor = require(Package.Components.Processors.Dialogue)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GradientShine = require(Package.Components.Effects.GradientShine)
}

type Properties = {
    DialogueStates: DialogueProcessor.State,
    Transparency: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local dialogueStates = props.DialogueStates
    local transparency = props.Transparency or 0

    return scope:StyledBlock({
        Size = UDim2.new(0, 0, 0, 32),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            AwaitingContinue = scope:Computed(function(use, scope: typeof(scope))
                local icon = scope:Computed(function(use, scope: typeof(scope))
                    if use(dialogueStates.AwaitingContinue) then
                        return Images.Icons_26px.DownArrow
                    end
                    if use(dialogueStates.HasChoices) then
                        return Images.Icons_26px.More
                    end
                    return Images.Icons_26px.More
                end)

                return scope:Icon_26px({
                    Size = UDim2.fromOffset(26, 26),
                    Position = UDim2.fromScale(0.5, 1),
                    AnchorPoint = Vector2.new(0.5, 0.65),
                    Icon = icon,
                    ImageColor3 = Colors.Gray,
                    ImageTransparency = transparency,

                    [Children] = {
                        scope:Icon_26px({
                            Size = UDim2.fromOffset(26, 26),
                            Icon = icon,
                            ImageTransparency = transparency,

                            [Children] = {
                                scope:GradientShine({
                                    Speed = 0.5,
                                    Interval = 0.5,
                                    Rotation = 45
                                })
                            }
                        })
                    }
                })
            end)
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = transparency,

                [Children] = scope:New "UICorner" {
                    CornerRadius = UDim.new(1, 0)
                }
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Color = Colors.DarkerGray,
                CornerRadius = UDim.new(1, 0),
                Transparency = transparency
            })
        }
    })
end
