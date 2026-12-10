local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Image = require(Package.Components.Base.Image)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Shine = require(Package.Components.Effects.Shine),
    AreaProcessor = require(Package.Components.Processors.Area),
    AreaTooltip = require(Package.Components.Tooltips.Base.Area)
}

type Properties = ButtonBase.Properties & Image.Properties & {
    Area: Fusion.UsedAs<string>?,
    Transparency: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    Image = "rbxassetid://76951370925883",
    GradientRotation = 90
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local areaStates = scope:AreaProcessor(props)

    -- Styling
    local button, icon = scope:Value(), scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = areaStates.Gradient
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local gradientRotation = scope:Lerp(props.GradientRotation, props.GradientRotation + 45, buttonStates.HoverSpring)

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = props.Image,
            Gradient = brightGradient,
            ScaleType = Enum.ScaleType.Fit,
            Rotation = 45,
            Parent = icon
        })
    end

    scope:Observer(buttonStates.Hovering):onChange(function()
        if peek(buttonStates.Hovering) then
            shine()
        end
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            shine()
        end
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:AreaTooltip({
                Area = props.Area,
                Inputs = {
                    MouseLeftButton = {
                        Text = "Click to Teleport"
                    }
                }
            })
        end,

        Content = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 56),
                        Text = areaStates.DisplayName,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextSize = 56,
                        TextTransparency = props.Transparency,
                        StrokeTransparency = props.Transparency,
                        StrokeThickness = 8,
                        ZIndex = 10
                    }),
                    Icon = scope:Frame({
                        Size = UDim2.fromScale(1, 1),

                        [Children] = {
                            icon:set(scope:Image(Utils.merge(props, {
                                Size = scope:Lerp(
                                    UDim2.fromScale(1, 1),
                                    UDim2.fromScale(1.5, 1.5),
                                    buttonStates.Spring
                                ),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageTransparency = props.Transparency,
                                ImageGradient = gradient,
                                GradientRotation = gradientRotation,
                                ScaleType = Enum.ScaleType.Fit,
                                LayoutOrder = 10,

                                [Children] = {}
                            }))),

                            Hover = scope:Computed(function(use, scope: typeof(scope))
                                if use(buttonStates.Hovering) then
                                    return scope:Shine({
                                        Size = scope:Lerp(
                                            UDim2.fromScale(1, 1),
                                            UDim2.fromScale(3, 3),
                                            buttonStates.Spring
                                        ),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Gradient = brightGradient,
                                        Transparency = props.Transparency,
                                        ZIndex = -10
                                    })
                                end
                            end)
                        }
                    })
                }
            })
        }
    })))
end
