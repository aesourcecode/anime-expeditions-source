local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledBlock.Properties & {
    Text: Fusion.UsedAs<string>,
    TextSize: Fusion.UsedAs<number>?,
    TextColor3: Fusion.UsedAs<Color3>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    FontFace: Fusion.UsedAs<Font>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 28),
    AutomaticSize = Enum.AutomaticSize.X,
    AnchorPoint = Vector2.new(0.1, 0.1),
    Text = "!",
    TextSize = 24,
    TextColor3 = Colors.DragonRed,
    ImageColor3 = Colors.DragonYellow,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local intro = scope:Intro(25, 0.5)
    local bounce = scope:Spring(scope:Value(1), 30, 0.3)

    local fillColor = scope:Switch(props.Disabled)({
        Default = props.ImageColor3,
        [true] = Colors.Gray
    })
    local textColor = scope:Switch(props.Disabled)({
        Default = props.TextColor3,
        [true] = Colors.DarkerGray
    })

    return scope:StyledBlock(Utils.merge(props, {
        Position = scope:Lerp(UDim2.fromScale(0, 0), UDim2.new(0, 0, 0, -8), bounce),
        Rotation = scope:Lerp(90, -5, intro),

        Content = {
            props.Content,

            BounceThread = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Disabled) then
                    return
                end

                local osTime = scope:OsTime()

                scope:Observer(osTime):onChange(function()
                    bounce:addVelocity(50)
                end)
            end),

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Text,
                TextSize = props.TextSize,
                TextColor3 = textColor,
                StrokeColor = fillColor,
                FontFace = props.FontFace,
                LayoutOrder = 10
            })
        },
        Styling = {
            props.Styling,

            scope:Image({
                Size = UDim2.fromScale(1, 1),
                Image = "rbxassetid://93646358239569",
                ImageColor3 = fillColor,
                SliceScale = 0.5,
                SliceCenter = Rect.new(192 / 2, 64 / 2, 192 / 2, 64 / 2),
                ScaleType = Enum.ScaleType.Slice
            })
        },
        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = intro
            }
        }
    }))
end
