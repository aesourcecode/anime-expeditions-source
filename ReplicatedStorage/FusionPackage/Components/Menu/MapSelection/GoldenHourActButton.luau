local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MapProcessor = require(Package.Components.Processors.Map)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = PrimaryButton,
    ImageRain = require(Package.Components.Effects.ImageRain),
    MapProcessor = MapProcessor
}

type Properties = PrimaryButton.Properties & {
    MapStates: MapProcessor.State,
    OnCleanup: (() -> ())?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 120),
    Icon = Images.Icons_26px.Gift,
    TextSize = 28
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local isEventActive = scope:TKeyOf(Shared.AllEventStates, { "GoldenHourEvent", "IsActive" }, false)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(isEventActive) then
            return
        end

        -- States
        local mapStates = props.MapStates
        local osTime = scope:ServerTime()

        local boostedMap = scope:Computed(function(use)
            local Events = peek(Shared.Events)
            local GoldenHourEvent = peek(Events.GoldenHourEvent)
            local osTime = use(osTime)
            return GoldenHourEvent:GetBoostedMap(osTime)
        end)

        return scope:Computed(function(use, scope: typeof(scope))
            if use(boostedMap) ~= use(mapStates.MapName) then
                return
            end

            -- States
            local resetInterval = scope:TKeyOf(Shared.Events, { "GoldenHourEvent", "BoostInterval" }, 30 * 60)

            -- Styling
            local index = props.Index or 1
            local intro = scope:Intro(12, 1, (index - 1) * 0.05)
            local gradient = Colors.Gradients.BrightYellow

            table.insert(scope, props.OnCleanup)

            return scope:PrimaryButton(Utils.merge(props, {
                Gradient = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Selected) then
                        return gradient
                    end
                    if use(props.Locked) then
                        return gradient
                    end
                    return Colors.Gradients.DarkGrey
                end),
                Selected = false,
                Outlined = props.Selected,
                BackgroundTransparency = scope:Lerp(1, 0, intro),
                TextTransparency = scope:Lerp(
                    1,
                    scope:Switch(props.Selected)({
                        [true] = 0,
                        [false] = 0.25
                    }),
                    intro
                ),
                Label = scope:Computed(function(use)
                    local resetInterval = use(resetInterval)
                    local osTime = use(osTime)
                    local timeLeft = resetInterval - osTime % resetInterval
                    return Utils.formatTimeHMS(timeLeft)
                end),

                Overlay = {
                    props.Overlay

                    -- Locked = scope:Computed(function(use, scope: typeof(scope)) if not
                    -- use(props.Locked) then return end

                    --  return scope:New "Frame" { Size = UDim2.fromScale(1, 1),
                    --  BackgroundTransparency = 0.5, BackgroundColor3 = Colors.Black,
                    --  ZIndex = 5,

                    --      [Children] = {
                    --          scope:New "UICorner" {
                    --              CornerRadius = Constants.CornerRadius.PrimaryButton,
                    --          },
                    --          scope:Icon_26px {
                    --              Position = UDim2.fromScale(0.5, 1),
                    --              AnchorPoint = Vector2.new(0.5, 0.8),
                    --              Icon = Images.Icons_26px.Locked,
                    --              ImageColor3 = Colors.LightGray,
                    --              ZIndex = 5,
                    --          },
                    --      }
                    --  } end),
                },
                Styling = {
                    scope:ImageRain({
                        Image = "rbxassetid://135239612382433",
                        ParticleSize = 24,
                        Count = 4,
                        ZIndex = 100
                    })
                },

                [Children] = {
                    props[Children],

                    scope:New "UISizeConstraint" {
                        MinSize = Vector2.new(0, 72)
                    },
                    Selected = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            local intro = scope:Intro(12)

                            return scope:New "Frame" {
                                Size = scope:Lerp(UDim2.new(0, 4, 0.5, 0), UDim2.new(0, 4, 1, -16), intro),
                                Position = UDim2.new(1, 6, 0.5, 0),
                                AnchorPoint = Vector2.new(0, 0.5),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,

                                [Children] = scope:New "Frame" {
                                    Size = UDim2.fromScale(2, 1),
                                    BackgroundTransparency = scope:Lerp(1, 0.25, intro),

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }
                            }
                        end
                    end)
                }
            }))
        end)
    end)
end
