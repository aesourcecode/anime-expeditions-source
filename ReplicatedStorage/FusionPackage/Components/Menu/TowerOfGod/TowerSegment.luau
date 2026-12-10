local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    Frame = require(Package.Components.Base.Frame),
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
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    LargeWind = require(Package.Components.Decals.LargeWind),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Burst = require(Package.Components.Effects.Burst),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FloorDisplay = require(Package.Components.Menu.TowerOfGod.FloorDisplay),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = ButtonBase.Properties & {
    Floor: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Current: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>?,
    OnClaim: () -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(952, 864),
    DisableScaling = true,

    HoverSound = "TowerHover",
    ClickSound = "TowerClick"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local rewards = scope:Computed(function(use)
        local floor = use(props.Floor)

        return Dependencies.Information.StageDrops:GetDrops({
            Gamemode = "TowerOfGod",
            ActName = floor
        })
    end)
    local hasFloor = scope:IsValid(props.Floor)

    -- Styling
    local _intro = scope:Intro(12)
    local _osClock = scope:OsClock(false)
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    local gradient = scope:Switch(props.Locked)({
        [true] = Colors.Gradients.Grey,
        Default = props.Gradient
    })

    local viewportSize = scope:ViewportSize()
    local absoluteSize, absolutePosition = scope:Value(), scope:Value()
    local screenAlpha = scope:Computed(function(use, scope: typeof(scope))
        local absoluteSize = use(absoluteSize) or Vector2.zero
        local absolutePosition = use(absolutePosition) or Vector2.zero
        local viewportSize = use(viewportSize) or Vector2.one

        local xPos = absolutePosition.Y + absoluteSize.Y / 2
        return math.clamp(xPos / viewportSize.Y, 0, 1)
    end)
    local centerAlpha = scope:Computed(function(use, scope: typeof(scope))
        local screenAlpha = use(screenAlpha)
        return math.sin(screenAlpha * math.pi / 2)
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        [Out("AbsoluteSize")] = absoluteSize,
        [Out("AbsolutePosition")] = absolutePosition,

        Content = {

            scope:New "UIAspectRatioConstraint" {
                AspectRatio = DefaultProperties.Size.X.Offset / DefaultProperties.Size.Y.Offset
            },

            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 1),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Top,
                Padding = scope:Lerp(UDim.new(0, 16), UDim.new(0, 16), buttonStates.Spring),

                Content = {
                    props.Content,

                    Filled = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasFloor) then
                            return
                        end

                        local floor = use(props.Floor) or 1
                        local floorInfo = Dependencies.Information.TowerOfGod:BuildFloorResistances(floor)

                        return {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 136)
                            },
                            Resistances = scope:BlackBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 4),
                                CornerRadius = UDim.new(1, 0),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:ForPairs(floorInfo, function(
                                        use,
                                        scope: typeof(scope),
                                        resistanceType: string,
                                        value: number
                                    )
                                        return resistanceType,
                                            scope:EnemyResistanceIcon({
                                                ResistanceType = resistanceType,
                                                ResistanceAmount = value,
                                                HasTooltip = true,
                                                LayoutOrder = value
                                            })
                                    end)
                                }
                            })
                        }
                    end),
                    Current = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Current) then
                            return {
                                Rewards = scope:BlackBlock({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    Active = true,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 8),
                                            PaddingRight = UDim.new(0, 8),
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8)
                                        },
                                        scope:ForPairs(
                                            scope:StableKeys(rewards),
                                            function(use, scope: typeof(scope), index: number)
                                                local rewardEntry = scope:KeyOf(rewards, index)

                                                return index,
                                                    scope:RewardSlot({
                                                        Size = UDim2.fromOffset(80, 80),
                                                        RewardEntry = rewardEntry,
                                                        Claimed = scope:Not(props.Current),
                                                        LayoutOrder = index,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 80 / 80
                                                        }
                                                    })
                                            end
                                        )
                                    }
                                })
                            }
                        end
                    end)
                },
                Styling = {
                    props.Styling,

                    scope:Image({
                        Size = UDim2.fromScale(1.07563025, 1.0787037),
                        Position = UDim2.fromScale(0.5, 0.3),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Image = Images.TowerSegment,
                        ImageColor3 = scope:Switch(props.Locked)({
                            Default = Colors.White,
                            [true] = Colors.Gray
                        }),
                        ScaleType = Enum.ScaleType.Fit,

                        [Children] = scope:New "UIScale" {
                            Scale = scope:Lerp(1, 1.05, buttonStates.Spring)
                        }
                    }),
                    Floor = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasFloor) then
                            return scope:FloorDisplay({
                                Size = scope:Lerp(
                                    UDim2.fromOffset(160, 160),
                                    UDim2.fromOffset(180, 180),
                                    buttonStates.Spring
                                ),
                                Position = UDim2.fromScale(0.5, 0.1),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Floor = props.Floor,
                                Gradient = gradient,
                                ZIndex = 100
                            })
                        end
                    end),
                    Current = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Current) then
                            return {
                                scope:Shine({
                                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(2.5, 2.5), centerAlpha),
                                    Position = UDim2.fromScale(0.5, 0.3),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Gradient = gradient,
                                    Transparency = scope:Lerp(1, 0.25, centerAlpha),
                                    ZIndex = -100,

                                    [Children] = scope:New "UIAspectRatioConstraint" {}
                                })
                            }
                        end
                    end)
                    -- Wind = scope:ForPairs(table.create(math.random(3, 4), true),
                    -- function(use, scope: typeof(scope), index: number) local alignment =
                    -- if index % 2 == 1 then Vector2.xAxis else Vector2.zero local offset =
                    -- UDim2.new(0, (math.random() - 0.5) * 160, (math.random() - 0.25), 0)
                    -- local scaleFactor = math.random() local position =
                    -- scope:Switch(alignment) { [Vector2.zero] = UDim2.fromScale(0.1,
                    -- 0.3) + offset, [Vector2.xAxis] = UDim2.fromScale(0.9, 0.3) +
                    -- offset, }

                    --  return index, scope:LargeWind { Position =
                    --  scope:Computed(function(use, scope: typeof(scope)) local osClock =
                    --  0-- use(osClock) / 8 + index * 0.2 local position = use(position)
                    --  local progress = osClock % 1 local height = math.sin(progress *
                    --  math.pi * 2) * 0.02 return position - UDim2.fromScale(0, height)
                    --  end), AnchorPoint = Vector2.new(0.5, 0.5), ImageGradient =
                    --  gradient, GradientRotation = scope:Switch(alignment) {
                    --  [Vector2.zero] = 180, [Vector2.xAxis] = 0, }, GradientTransparency =
                    --  NumberSequence.new(1, 0), MirrorXAxis = math.random() >= 0.5,
                    --  MirrorYAxis = math.random() >= 0.5, ZIndex = if math.random() >=
                    --  0.5 then 10 else -10,

                    --      [Children] = scope:New "UIScale" {
                    --          Scale = math.lerp(0.8, 1.1, scaleFactor),
                    --      },
                    --  } end),
                },
                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(0.85, 1, centerAlpha)
                }
            })
        }
    })))
end
