local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
local Components = {
    WindVector = require(Package.Components.Decals.WindVector),
    PointerDecal = require(Package.Components.Decals.Pointer),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Shine = require(Package.Components.Effects.Shine),
    Flow = require(Package.Components.Effects.Flow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    CheckeredGradient = require(Package.Components.Menu.EventView.Backgrounds.CheckeredGradient)
}

return function(scope: Fusion.Scope, props: CheckeredGradient.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Background Rewards
    local rewardTypes = scope:ForPairs(
        eventStates.RewardPreview,
        function(use, scope: typeof(scope), index: number, rewardEntry: Types.RewardEntry)
            local reward = rewardEntry.Asset
            return index, Actions.GetAssetType(reward)
        end
    )
    local backgroundRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(eventStates.RewardPreview) or {}
        local rewardTypes = use(rewardTypes) or {}
        local output = {}

        if type(rewards) == "table" then
            for index, rewardEntry: Types.RewardEntry in rewards do
                local rewardType = rewardTypes[index]
                if rewardType == "Item" then
                    table.insert(output, rewardEntry.Asset)
                end
            end
        end
        if #output > 0 and #output < 10 then
            local originalCount = #output

            while #output < 10 do
                for index = 1, originalCount do
                    table.insert(output, output[index])
                    if #output >= 10 then
                        break
                    end
                end
            end
        end
        return output
    end)

    -- Styling
    local intro = scope:Intro(6)
    local viewportSize = scope:FullViewportSize()
    local mousePosition = scope:MousePosition()
    local inputPosition = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local viewportSize = use(viewportSize) or Vector2.one
            local mousePosition = use(mousePosition) or Vector2.zero
            return Vector2.new(mousePosition.X / viewportSize.X - 0.5, mousePosition.Y / viewportSize.Y - 0.5)
        end),
        45
    )

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return scope:CheckeredGradient(Utils.merge(props, {
        Content = {
            Layer1 = scope:New "Frame" {
                Size = UDim2.fromScale(1.1, 1.1),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.05, 0.5 + inputPosition.Y * 0.05)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(2, 1, intro)
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = 45,
                        Position = UDim2.fromScale(-0.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = eventStates.Gradient,
                            Rotation = 90
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = -45,
                        Position = UDim2.fromScale(1.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = eventStates.Gradient,
                            Rotation = 90
                        }
                    }
                }
            },
            Layer2 = scope:New "Frame" {
                Size = UDim2.fromScale(1.05, 1.05),
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0.5 + inputPosition.X * 0.025, 0.5 + inputPosition.Y * 0.025)
                end),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.5, 1, intro)
                    },
                    scope:WindVector({
                        Position = UDim2.new(0, -32, 0, 32),
                        AnchorPoint = Vector2.new(0, 0),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,
                        MirrorXAxis = true,
                        MirrorYAxis = true,

                        [Children] = scope:WindVector({
                            ImageTransparency = 0.9,
                            MirrorXAxis = true,
                            MirrorYAxis = true,

                            [Children] = scope:GradientShine({
                                Color = eventStates.Gradient,
                                Speed = 0.1,
                                Interval = 0.5,
                                Rotation = 0
                            })
                        })
                    }),
                    scope:WindVector({
                        Position = UDim2.new(1, 32, 0, 32),
                        AnchorPoint = Vector2.new(1, 0),
                        ImageColor3 = Colors.Black,
                        ImageTransparency = 0.9,
                        MirrorYAxis = true,

                        [Children] = scope:WindVector({
                            ImageTransparency = 0.9,
                            MirrorYAxis = true,

                            [Children] = scope:GradientShine({
                                Color = eventStates.Gradient,
                                Speed = 0.1,
                                Interval = 0.5,
                                Rotation = 180
                            })
                        })
                    }),
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = 30,
                        Position = UDim2.fromScale(0.05, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = eventStates.Gradient,
                            Rotation = 90
                        }
                    },
                    scope:New "Frame" {
                        Size = UDim2.new(0, 640, 5, 0),
                        Rotation = -30,
                        Position = UDim2.fromScale(0.95, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.8,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = -10,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(1, 0),
                            Color = eventStates.Gradient,
                            Rotation = 90
                        }
                    }
                }
            },
            scope:Shine({
                Size = UDim2.fromScale(3, 3),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.7),
                Transparency = scope:Spring(
                    scope:Switch(eventStates.IsActive)({
                        [false] = 1,
                        [true] = 0.5
                    }),
                    25
                ),
                Gradient = eventStates.ActiveGradient,
                ZIndex = 10,

                [Children] = scope:New "UIAspectRatioConstraint" {}
            })
        },
        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.new(1, 0, 0, 320),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return UDim2.fromScale(0 + inputPosition.X * 0.015, 1 + inputPosition.Y * 0.015)
                end),
                AnchorPoint = Vector2.yAxis,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                ZIndex = -50,

                [Children] = {
                    scope:ForPairs(
                        backgroundRewards,
                        function(use, scope: typeof(scope), index: number, reward: string)
                            local random = Random.new(index + 5)
                            local yPos = random:NextNumber(0.5, 1)
                            local size = random:NextNumber(1.6, 2)
                            local rotation = random:NextNumber(-90, 90)

                            return index,
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 0.75),
                                    BackgroundTransparency = 1,
                                    LayoutOrder = index,

                                    [Children] = {
                                        scope:New "UIAspectRatioConstraint" {
                                            AspectRatio = 1
                                        },
                                        scope:New "UISizeConstraint" {
                                            MaxSize = Vector2.new(math.huge, 360)
                                        },
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:AssetIcon({
                                            Size = UDim2.fromScale(size, size),
                                            Position = UDim2.fromScale(0.5, yPos),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Rotation = rotation,
                                            Asset = reward
                                        })
                                    }
                                }
                        end
                    )
                }
            })
        }
    }))
end
