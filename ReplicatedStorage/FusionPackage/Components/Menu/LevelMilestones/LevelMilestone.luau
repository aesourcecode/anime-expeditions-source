local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local LevelMilestoneProcessor = require(Package.Components.Processors.LevelMilestone)
local Components = {
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Slider = require(Package.Components.Base.Slider),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    LevelDisplay = require(Package.Components.Menu.LevelMilestones.LevelDisplay)
}

type Properties = {
    MilestoneStates: LevelMilestoneProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnClaim: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local milestoneStates = props.MilestoneStates

    -- States
    local viewportSize = scope:ViewportSize()
    local absoluteSize, absolutePosition = scope:Value(), scope:Value()
    local screenAlpha = scope:Computed(function(use, scope: typeof(scope))
        local absoluteSize = use(absoluteSize) or Vector2.zero
        local absolutePosition = use(absolutePosition) or Vector2.zero
        local viewportSize = use(viewportSize) or Vector2.one

        local xPos = absolutePosition.X + absoluteSize.X / 2
        return math.clamp(xPos / viewportSize.X, 0, 1)
    end)
    local centerAlpha = scope:Spring(
        scope:Computed(function(use, scope: typeof(scope))
            local screenAlpha = use(screenAlpha)
            local raw = 1 - math.abs(1 - screenAlpha * 2)
            return math.sin(raw * math.pi / 2)
        end),
        15,
        0.5
    )

    -- Styling
    local _intro = scope:Intro(12)
    local shineParent = scope:Value()
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, nil, 1)
    local claimSpring = scope:Spring(scope:Value(0), 12)
    local gradient = scope:Switch(milestoneStates.Claimed)({
        [true] = Colors.Gradients.Grey,
        Default = props.Gradient
    })

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromOffset(320, 640),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Image = "rbxassetid://74305783630008",
            Gradient = gradient,
            Lifetime = 2,
            Rotation = 45,
            ZIndex = 4,
            Parent = shineParent
        })
    end
    shine()

    scope:Observer(milestoneStates.Claimed):onChange(function()
        shine()
        claimSpring:addVelocity(5)

        scope:Burst({
            Size = UDim2.fromScale(1.25, 1.25),
            Position = UDim2.fromScale(0.5, 0.5),
            Color = scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
            Count = 8,
            Lifetime = 2,
            Parent = shineParent,
            ZIndex = 10,

            [Children] = scope:New "UIScale" {
                Scale = 2
            }
        })
    end)

    return button:set(scope:ButtonBase({
        Size = props.Size or UDim2.fromOffset(320, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        DisableScaling = true,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Out("AbsoluteSize")] = absoluteSize,
        [Out("AbsolutePosition")] = absolutePosition,

        Content = {

            scope:New "UIScale" {
                Scale = scope:Lerp(1, 2, claimSpring)
            },

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = scope:Lerp(UDim.new(0, 16), UDim.new(0, 16), buttonStates.Spring),

                Content = {
                    scope:LevelDisplay({
                        Size = scope:Lerp(UDim2.fromOffset(160, 160), UDim2.fromOffset(180, 180), buttonStates.Spring),
                        Level = milestoneStates.RequiredLevel,
                        Gradient = props.Gradient
                    }),
                    scope:Block({
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Gift,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient
                                }
                            }),
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Milestone Rewards",
                                TextSize = 24,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = 10
                            })
                        }
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        Wraps = true,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:ForPairs(milestoneStates.Rewards, function(
                                use,
                                scope: typeof(scope),
                                index: number,
                                rewardEntry: Types.RewardEntry
                            )
                                return index,
                                    scope:RewardSlot({
                                        Size = UDim2.fromOffset(100, 100),
                                        RewardEntry = rewardEntry,
                                        LayoutOrder = index,

                                        [Children] = scope:New "UIScale" {
                                            Scale = scope:Lerp(80 / 100, 90 / 100, buttonStates.Spring)
                                        }
                                    })
                            end)
                        }
                    }),
                    scope:Block({
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        LayoutOrder = 30,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 16)
                            },
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(180, 56),
                                Text = scope:Switch(milestoneStates.Claimed)({
                                    [true] = "Claimed",
                                    Default = scope:Switch(milestoneStates.Unlocked)({
                                        [true] = "Claim",
                                        [false] = "Locked"
                                    })
                                }),
                                TextSize = 24,
                                Gradient = gradient,
                                Disabled = scope:Or(milestoneStates.Claimed, scope:Not(milestoneStates.Unlocked)),

                                [OnEvent("Activated")] = props.OnClaim
                            })
                        }
                    })
                },
                Styling = {
                    Hover = scope:New "ImageLabel" {
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, 16), buttonStates.Spring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = "rbxassetid://74305783630008",
                        ImageTransparency = scope:Lerp(1, 0.85, buttonStates.HoverSpring),
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 45
                            },
                            ShineBanner = scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://74305783630008",
                                ImageTransparency = 0.75,
                                ZIndex = 100,

                                [Children] = {
                                    scope:GradientShine({
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = gradient
                                        }),
                                        Speed = 0.2,
                                        Interval = 1,
                                        Rotation = 45
                                    })
                                }
                            },
                            Banner = shineParent:set(scope:New "ImageLabel" {
                                Size = UDim2.new(1, 128, 1, 128),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                Image = "rbxassetid://114186230466302",

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            })
                        }
                    },
                    scope:Shine({
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(2.5, 2.5), centerAlpha),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = gradient,
                        Transparency = scope:Lerp(1, 0.25, centerAlpha),
                        ZIndex = -100,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                },
                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(0.75, 1, centerAlpha)
                }
            })
        }
    }))
end
