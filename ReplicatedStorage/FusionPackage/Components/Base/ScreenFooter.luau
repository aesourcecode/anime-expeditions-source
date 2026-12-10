local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type ActionProperties = PrimaryButton.Properties & {
    ContentType: "LeftContent" | "Content" | "RightContent"
}
type Properties = StyledBlock.Properties & {
    PaddingTop: Fusion.UsedAs<UDim>?,
    PaddingBottom: Fusion.UsedAs<UDim>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    GradientTransparency: Fusion.UsedAs<NumberSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,

    LeftContent: Fusion.Child?,
    RightContent: Fusion.Child?,
    ContentAutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Actions: Fusion.UsedAs<{ [any]: ActionProperties }>?
}
local DefaultProperties: Properties = {
    Name = "ScreenFooter",
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.fromScale(0, 1),
    AnchorPoint = Vector2.yAxis,
    BackgroundTransparency = 0,
    BackgroundColor3 = Colors.Black,
    GradientRotation = 90,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    HorizontalFlex = Enum.UIFlexAlignment.Fill,
    Padding = UDim.new(0, 16),
    LayoutOrder = 100,
    ZIndex = 10,

    ContentAutomaticSize = Enum.AutomaticSize.Y,
    PaddingTop = UDim.new(0, 24),
    PaddingBottom = UDim.new(0, 24),
    PaddingLeft = UDim.new(0, 32),
    PaddingRight = UDim.new(0, 32)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local actionContent = scope:Computed(function(use, scope: typeof(scope))
        local actions = use(props.Actions) or {}
        local output = {}

        for _, actionProps: ActionProperties in actions do
            local contentType = use(actionProps.ContentType) or "Content"
            if not output[contentType] then
                output[contentType] = {}
            end
            table.insert(
                output[contentType],
                scope:PrimaryButton(Utils.merge({
                    Size = UDim2.fromOffset(240, 64),
                    TextSize = 24,
                    Gradient = Colors.Gradients.Grey
                }, actionProps))
            )
        end
        return output
    end)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = props.PaddingTop,
                PaddingBottom = props.PaddingBottom,
                PaddingLeft = scope:InsetPadding("Left", props.PaddingLeft, true),
                PaddingRight = scope:InsetPadding("Right", props.PaddingRight, true)
            },
            LeftContent = scope:Block({
                AutomaticSize = props.ContentAutomaticSize,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = props.VerticalAlignment,
                Padding = props.Padding,
                LayoutOrder = -1000,

                [Children] = {
                    scope:KeyOf(actionContent, "LeftContent"),
                    props.LeftContent
                }
            }),
            Content = scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = props.HorizontalAlignment,
                VerticalAlignment = props.VerticalAlignment,
                Padding = props.Padding,

                [Children] = {
                    scope:KeyOf(actionContent, "Content"),
                    props.Content
                }
            }),
            RightContent = scope:Block({
                AutomaticSize = props.ContentAutomaticSize,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = props.VerticalAlignment,
                Padding = props.Padding,
                LayoutOrder = 1000,

                [Children] = {
                    scope:KeyOf(actionContent, "RightContent"),
                    props.RightContent
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency,

                [Children] = scope:New "UIGradient" {
                    Transparency = props.GradientTransparency,
                    Rotation = props.GradientRotation
                }
            }
        }
    }))
end
