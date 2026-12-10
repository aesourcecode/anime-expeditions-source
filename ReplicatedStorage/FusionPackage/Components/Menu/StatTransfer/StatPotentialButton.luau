local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local StatPotentialLabel = require(Package.Components.Menu.StatReroll.StatPotentialLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StatPotentialLabel = require(Package.Components.Menu.StatReroll.StatPotentialLabel)
}

type Properties = StatPotentialLabel.Properties & {
    Result: Fusion.UsedAs<boolean>?,
    Enabled: Fusion.UsedAs<boolean>?,
    OnToggle: () -> ()
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 6)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local potentialStates = props.PotentialStates

    -- States
    local isEnabled = props.Enabled
    local isResult = props.Result
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    -- Styling
    local scaleSpring = scope:Spring(scope:Value(0), 15, 0.5)

    -- Functions
    local function onActivated()
        scaleSpring:addVelocity(10)
        props.OnToggle()
    end

    return scope:StatPotentialLabel(Utils.merge(props, {
        ScaleSpring = scaleSpring,

        Styling = button:set(scope:ButtonBase({
            [OnEvent("Activated")] = onActivated
        })),
        Overlay = {
            scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, -12), scaleSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Switch(isEnabled)({
                    Default = 0.35,
                    [true] = 1
                }),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:HoverStroke({
                        Inset = -4,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    Result = scope:Computed(function(use, scope: typeof(scope))
                        if use(isEnabled) then
                            return scope:Stroke({
                                Thickness = 2,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:GradientShine({
                                    Speed = 0.5,
                                    Interval = 0.75
                                })
                            })
                        end
                    end)
                }
            }
        }
    }))
end
