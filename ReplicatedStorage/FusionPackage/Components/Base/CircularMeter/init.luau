local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = Frame.Properties & {
    Text: Fusion.UsedAs<string>?,
    Progress: Fusion.UsedAs<number>?,
    Paused: Fusion.UsedAs<boolean>?,

    Reverse: Fusion.UsedAs<boolean>?,
    Color: Fusion.UsedAs<Color3>?,
    Thickness: Fusion.UsedAs<number>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideText: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    BackgroundTransparency = 1,
    Color = Colors.White,
    Thickness = 8,
    StrokeThickness = 3,
    CornerRadius = UDim.new(1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local _isReverse = scope:Fallback(props.Reverse, 0)
    local progress = scope:Fallback(props.Progress, 0)
    local springProgress = scope:Spring(progress, 25)
    local hasText = scope:IsValid(props.Text)

    -- Styling
    local scale = scope:Computed(function(use, scope: typeof(scope))
        local size = use(props.Size) or DefaultProperties.Size
        local defaultSize = DefaultProperties.Size
        local x = size.X.Offset / defaultSize.X.Offset
        local y = size.Y.Offset / defaultSize.Y.Offset
        return math.min(x, y)
    end)

    return scope:Frame(Utils.merge(props, {
        Size = DefaultProperties.Size,

        [Children] = {
            scope:New "UIScale" {
                Scale = scale
            },
            TimeText = scope:Computed(function(use, scope: typeof(scope))
                if use(hasText) then
                    return scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Text = props.Text,
                        TextSize = 20,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        Visible = scope:Not(props.Paused)
                    })
                end
            end),
            PausedIcon = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Paused) then
                    return scope:Icon_26px({
                        Icon = Images.Icons_26px.Pause,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5)
                    })
                end
            end),
            scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                local visibleGoal = (index - 1) * 0.5
                local isVisible = scope:IsGreaterThan(springProgress, visibleGoal)

                return index,
                    scope:Frame({
                        Size = UDim2.fromScale(0.5, 1),
                        Position = UDim2.fromScale(2 - index, 0),
                        AnchorPoint = Vector2.new(2 - index, 0),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,
                        ZIndex = -10,

                        [Children] = {
                            scope:Frame({
                                Size = UDim2.fromScale(2, 1),
                                Position = UDim2.fromScale(2 - index, 0),
                                AnchorPoint = Vector2.new(2 - index, 0),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    Background = scope:Stroke({
                                        Thickness = scope:Computed(function(use, scope: typeof(scope))
                                            local thickness = use(props.Thickness)
                                            local strokeThickness = use(props.StrokeThickness)
                                            return thickness + strokeThickness * 2
                                        end),
                                        Inset = scope:Computed(function(use, scope: typeof(scope))
                                            local thickness = use(props.Thickness)
                                            local strokeThickness = use(props.StrokeThickness)
                                            return thickness + strokeThickness * 2
                                        end),
                                        CornerRadius = props.CornerRadius
                                    }),
                                    Fill = scope:Computed(function(use, scope: typeof(scope))
                                        if use(isVisible) then
                                            return scope:Stroke({
                                                Thickness = props.Thickness,
                                                Inset = scope:Computed(function(use, scope: typeof(scope))
                                                    local thickness = use(props.Thickness)
                                                    local strokeThickness = use(props.StrokeThickness)
                                                    return thickness + strokeThickness
                                                end),
                                                Color = scope:Fallback(props.Color, Colors.White),
                                                CornerRadius = props.CornerRadius,
                                                ZIndex = 10,

                                                [Children] = scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 0),
                                                        NumberSequenceKeypoint.new(0.5, 0),
                                                        NumberSequenceKeypoint.new(0.51, 1),
                                                        NumberSequenceKeypoint.new(1, 1)
                                                    }),
                                                    Rotation = scope:Computed(function(use, scope: typeof(scope))
                                                        local progress = use(springProgress)
                                                        local min = (index - 1) * 180
                                                        local max = index * 180
                                                        return math.clamp(progress * 360, min, max)
                                                    end)
                                                }
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    })
            end)
        }
    }))
end
