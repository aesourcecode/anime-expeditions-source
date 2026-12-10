local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AbilityProcessor = require(Package.Components.Processors.Ability)
local ButtonStates = require(Package.State.ButtonStates)
local Frame = require(Package.Components.Base.Frame)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    UIShadow = require(Package.Components.Base.UIShadow),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Glitch = require(Package.Components.Effects.QuantumGlitch)
}

type Properties = Frame.Properties & {
    ButtonStates: ButtonStates.State,
    AbilityStates: AbilityProcessor.State,
    ParentID: Fusion.UsedAs<string?>,
    Detailed: Fusion.UsedAs<boolean>?,
    UsesCounter: Fusion.Child?
}
local DefaultProperties: Properties = {
    Position = UDim2.fromScale(0.5, 0.5),
    AnchorPoint = Vector2.new(0.5, 0.5),
    CornerRadius = UDim.new(1, 0),
    ZIndex = 3
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local abilityStates: AbilityProcessor.State = props.AbilityStates
    local cooldownStates = abilityStates.CooldownStates

    local parentMeters = scope:TKeyOf(Dependencies.Meters, { props.ParentID }, {})
    local dependentMeterId = scope:Computed(function(use)
        local parentMeters = use(parentMeters) or {}
        for replicaId, meterData in parentMeters do
            local meterData = use(meterData) or {}
            if meterData.Passive == "SparklePassive3" then
                return replicaId
            end
        end
    end)

    local meterData = scope:TKeyOf(parentMeters, { dependentMeterId })
    local charge = scope:TKeyOf(meterData, { "Value" }, 0)
    local maxChange = scope:TKeyOf(meterData, { "MaxValue" }, 1)
    local isReady = scope:Computed(function(use)
        return not use(cooldownStates.HasCooldown)
            and not use(abilityStates.IsOutOfUses)
            and use(charge) == use(maxChange)
    end)

    local chargeProgress = scope:Computed(function(use)
        local maxChange = use(maxChange) or 1
        local charge = use(charge) or 0
        return math.clamp(charge / maxChange, 0, 1)
    end)

    -- Styling
    local buttonStyling = scope:Value()
    local buttonStates = props.ButtonStates

    local inactiveColor = Color3.fromRGB(42, 50, 173)
    local activeColor = Color3.fromRGB(71, 101, 241)
    local borderColor = Color3.fromRGB(146, 165, 255)

    local borderColor = scope:Switch(isReady)({
        Default = inactiveColor,
        [true] = Color3.fromRGB(146, 165, 255)
    })

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1.12, 1.12),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = "rbxassetid://83161452434534",
            ImageTransparency = 0,
            Lifetime = 1,
            Rotation = 315,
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

    return buttonStyling:set(scope:Frame(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            Uses = props.UsesCounter,
            scope:New "UIScale" {
                Scale = buttonStates.UIScale
            },
            scope:New "UICorner" {
                CornerRadius = props.CornerRadius
            },

            Shadow = scope:UIShadow({
                BlurRadius = UDim.new(0, 24),
                Enabled = isReady,
                ZIndex = -200
            }),
            scope:UIShadow({
                Transparency = 0.75,
                BlurRadius = UDim.new(0, 8),
                ZIndex = -185
            }),
            scope:Stroke({
                Thickness = 2,
                Transparency = 0.9,
                CornerRadius = props.CornerRadius,
                ZIndex = -184
            }),

            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.White,
                BackgroundTransparency = 0.75,
                ZIndex = -180,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }),
            scope:Frame({
                Size = UDim2.new(1, -8, 1, -8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.5,
                ZIndex = -170,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                }
            }),

            Clipped = scope:Frame({
                Size = scope:Lerp(UDim2.fromScale(1, 0), UDim2.fromScale(1, 1), chargeProgress),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.yAxis,
                ClipsDescendants = true,
                ZIndex = -160,

                [Children] = {
                    scope:Frame({
                        Size = props.Size,
                        Position = UDim2.fromScale(0, 1),
                        AnchorPoint = Vector2.yAxis,
                        BackgroundColor3 = borderColor,
                        BackgroundTransparency = 0,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.999, 1),
                                    NumberSequenceKeypoint.new(1, 0)
                                }),
                                Rotation = 90,
                                Offset = scope:Lerp(Vector2.zero, -Vector2.yAxis, chargeProgress)
                            },
                            scope:Frame({
                                Size = UDim2.new(1, -8, 1, -8),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundColor3 = scope:Switch(isReady)({
                                    Default = Color3.fromRGB(191, 191, 191),
                                    [true] = activeColor
                                }),
                                BackgroundTransparency = scope:Switch(isReady)({
                                    Default = 0.65,
                                    [true] = 0
                                }),

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                        }
                    })
                }
            }),
            scope:UIShadow({
                Color = activeColor,
                BlurRadius = UDim.new(0, 24),
                Enabled = isReady,
                ZIndex = -150
            }),
            scope:UIShadow({
                Color = activeColor,
                BlurRadius = UDim.new(0, 24),
                Enabled = isReady,
                ZIndex = -150
            }),

            scope:Image({
                Size = UDim2.fromScale(0.8, 0.8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = scope:Switch(isReady)({
                    Default = "rbxassetid://134649268064390",
                    [true] = "rbxassetid://134360295737971"
                }),
                ImageTransparency = scope:Switch(isReady)({
                    Default = 0.75,
                    [true] = 0
                })
            }),

            Ready = scope:Computed(function(use, scope: typeof(scope))
                if not use(isReady) then
                    return
                end

                local osClock = scope:OsClock(1 / 25)
                local auraParams = {
                    { "rbxassetid://75531055769740", 0.05, Colors.EasterPink },
                    { "rbxassetid://72236920994174", -0.075, Colors.ShieldBrightBlue },
                    { "rbxassetid://118280726905840", 0.1, borderColor }
                }

                return {
                    scope:Image({
                        Size = UDim2.fromScale(1.12, 1.12),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = "rbxassetid://83161452434534",

                        [Children] = {
                            scope:GradientShine({
                                Speed = 0.25,
                                Interval = 0.5,
                                Rotation = 315
                            })
                        }
                    }),

                    Detailed = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.Detailed) then
                            return
                        end

                        return {
                            scope:Glitch({
                                Size = UDim2.fromScale(1, 1),
                                Color = Utils.overlay(activeColor),
                                Count = 6,
                                ParticleSize = 8,
                                Lifetime = 1.6,
                                RiseDistance = 0.5,
                                Transparency = 0.25,
                                ZIndex = 25
                            }),
                            scope:ForPairs(auraParams, function(use, scope: typeof(scope), index: number, params)
                                return index,
                                    scope:Image({
                                        Size = UDim2.fromScale(1.25, 1.25),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Rotation = scope:Computed(function(use)
                                            local osClock = use(osClock)
                                            local speed = params[2]
                                            return osClock % 360 * speed * 360
                                        end),
                                        Image = params[1],
                                        ImageColor3 = params[3],
                                        ScaleType = Enum.ScaleType.Fit,
                                        ZIndex = -10
                                    })
                            end)
                        }
                    end)
                }
            end),
            Cooldown = scope:Computed(function(use, scope: typeof(scope))
                local isOutOfUses = use(abilityStates.IsOutOfUses)
                if not use(cooldownStates.HasCooldown) and not isOutOfUses then
                    return
                end

                return {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.5,
                        ZIndex = 20,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Enabled = not isOutOfUses,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 1),
                                    NumberSequenceKeypoint.new(0.999, 1),
                                    NumberSequenceKeypoint.new(1, 0)
                                }),
                                Rotation = 90,
                                Offset = scope:Spring(
                                    scope:Lerp(-Vector2.yAxis, Vector2.zero, cooldownStates.Progress),
                                    25
                                )
                            }
                        }
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Visible = cooldownStates.HasCooldown,
                        Text = scope:Output(string.format, "%is", cooldownStates.TimeLeft),
                        TextSize = 22,
                        TextXAlignment = Enum.TextXAlignment.Center,
                        TextWrapped = true,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        ZIndex = 30
                    })
                }
            end)
        }
    })))
end
