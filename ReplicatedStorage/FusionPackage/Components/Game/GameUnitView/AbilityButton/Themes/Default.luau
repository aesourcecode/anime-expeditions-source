local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AbilityProcessor = require(Package.Components.Processors.Ability)
local ButtonStates = require(Package.State.ButtonStates)
local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe)
}

type Properties = Image.Properties & {
    ButtonStates: ButtonStates.State,
    AbilityStates: AbilityProcessor.State,
    Detailed: Fusion.UsedAs<boolean>?,
    UsesCounter: Fusion.Child?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    CornerRadius = UDim.new(0, 8),
    ScaleType = Enum.ScaleType.Crop,
    ZIndex = 3
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local abilityStates: AbilityProcessor.State = props.AbilityStates
    local cooldownStates = abilityStates.CooldownStates

    -- Styling
    local buttonStates = props.ButtonStates
    local buttonStyling = scope:Value()

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = -10,
            CornerRadius = props.CornerRadius,
            Parent = buttonStyling
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shine()
            end
        end)
    )

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            Rotated = buttonStyling:set(scope:Image(Utils.merge(props, {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 8), buttonStates.Spring),
                Rotation = scope:Lerp(
                    0,
                    scope:Switch(props.Detailed)({
                        Default = 10,
                        [false] = 0
                    }),
                    buttonStates.Spring
                ),
                Image = scope:Fallback(abilityStates.Icon, ""),
                ImageColor3 = scope:Lerp(Colors.White, Colors.Gray, buttonStates.Spring),
                BackgroundTransparency = 0,
                BackgroundColor3 = Colors.White,

                [Children] = {
                    Uses = props.UsesCounter,
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:Stroke({
                        Thickness = 4,
                        Inset = 6,
                        Transparency = 0.75,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 100
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = 2,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 100
                    }),
                    scope:HoverStroke({
                        Inset = 0,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    CooldownOverlay = scope:Computed(function(use, scope: typeof(scope))
                        local isOutOfUses = use(abilityStates.IsOutOfUses)
                        if use(cooldownStates.HasCooldown) or isOutOfUses then
                            return {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.5,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:New "UIGradient" {
                                            Enabled = not isOutOfUses,
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 0),
                                                NumberSequenceKeypoint.new(0.001, 1),
                                                NumberSequenceKeypoint.new(1, 1)
                                            }),
                                            Offset = scope:Spring(
                                                scope:Lerp(Vector2.xAxis, Vector2.zero, cooldownStates.Progress),
                                                25
                                            )
                                        },
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 8),
                                            PaddingRight = UDim.new(0, 8)
                                        }
                                    }
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Position = UDim2.fromOffset(0, 8),
                                    Visible = cooldownStates.HasCooldown,
                                    Text = scope:Output(string.format, "%is", cooldownStates.TimeLeft),
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    ZIndex = 20
                                })
                            }
                        end
                    end)
                }
            }))),

            Label = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideLabel) then
                    return
                end

                return scope:StyledBlock({
                    Size = UDim2.new(1, 20, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = scope:Lerp(UDim2.new(0.5, 0, 1, 4), UDim2.new(0.5, 0, 1, 8), buttonStates.Spring),
                    AnchorPoint = Vector2.new(0.5, 1),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    ZIndex = 1000,

                    Content = {
                        scope:StyledTextLabel({
                            Size = UDim2.new(1, 0, 0, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = abilityStates.Name,
                            TextSize = 16,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            TextXAlignment = Enum.TextXAlignment.Center,
                            TextWrapped = true
                        })
                    }
                })
            end)
        }
    }))
end
