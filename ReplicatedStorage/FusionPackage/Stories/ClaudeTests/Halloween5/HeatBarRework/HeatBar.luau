-- Soul Furnace heat bar. Each filled bar sweeps a new colour over the last one ("Lost Ark
-- boss bars in reverse").
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Recipes = require(Package.Components.Gamemodes.SoulFurnace.Recipes)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = require(Package.Components.Base.Bar),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GradientShine = require(Package.Components.Effects.GradientShine),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    Processor = require(Package.Components.Gamemodes.SoulFurnace.Processor)
}

export type Properties = {
    Furnace: any?,
    LayoutOrder: number?,
    [any]: any
}

const WIDTH = 600
const BADGE_SIZE = 56
const BAR_HEIGHT = 14

-- Total bonus from completed bars, e.g. 1.12 -> "+12%".
local function formatBonus(multiplier: number): string
    return `+{Utils.formatNumber(math.round((multiplier - 1) * 100))}%`
end

-- Track behind the fill: the last completed bar's colour, or a dim copy of the first
-- bar's colour before any bar fills.
local function trackColor(level: number): Color3
    if level < 1 then
        return Recipes.GetHeatGradient(1).Keypoints[1].Value:Lerp(Colors.Black, 0.6)
    end
    local keypoints = Recipes.GetHeatGradient(level).Keypoints
    return keypoints[1].Value:Lerp(keypoints[#keypoints].Value, 0.5)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local furnace = props.Furnace or scope:Processor()
    local heatLevel = furnace.HeatLevel
    local progress = scope:Computed(function(use)
        return math.clamp(use(furnace.HeatSouls) / use(furnace.HeatRequired), 0, 1)
    end)
    local soulsStates = scope:AssetDataProcessor({ Asset = "HalloweenSouls" })
    local candyStates = scope:AssetDataProcessor({ Asset = "CandyCorn" })

    -- Total after the next bar fills. Growth per bar comes from the replicated catalog.
    local function nextMultiplier(growth: any, multiplier: any)
        return scope:Computed(function(use): number?
            local level = use(heatLevel)
            local perBar = use(growth) or if level > 0 then use(multiplier) ^ (1 / level) else nil
            return if perBar then perBar ^ (level + 1) else nil
        end)
    end

    -- Styling
    local gradient = scope:Computed(function(use)
        return Recipes.GetHeatGradient(use(heatLevel) + 1)
    end)
    local brightGradient = scope:Output(Utils.overlayGradient, gradient)

    -- Components
    local function bonusLabel(
        scope: typeof(scope),
        name: string,
        bonus: {
            Icon: any,
            Color: any?,
            Gradient: any?,
            Label: string,
            Multiplier: any,
            Next: any,
            LayoutOrder: number
        }
    )
        local label = scope:IconLabel({
            Icon = bonus.Icon,
            Color = bonus.Color,
            Gradient = bonus.Gradient,
            GradientRotation = 45,
            Text = scope:Output(formatBonus, bonus.Multiplier),
            Label = bonus.Label,
            LayoutOrder = bonus.LayoutOrder,

            LabelContent = scope:Computed(function(use, scope: typeof(scope)): Instance?
                local nextValue = use(bonus.Next)
                if not nextValue then
                    return nil
                end

                return scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:Icon_26px({
                            Size = UDim2.fromOffset(16, 16),
                            Icon = Images.Icons_26px.RightArrow,
                            ImageTransparency = 0.35
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromOffset(0, 22),
                            AutomaticSize = Enum.AutomaticSize.X,
                            Text = formatBonus(nextValue),
                            TextSize = 22,
                            TextTransparency = 0.35,
                            StrokeTransparency = 0.35,
                            LayoutOrder = 1
                        })
                    }
                })
            end)
        })
        label.Name = name
        return label
    end

    local function tooltip(tooltipScope: Fusion.Scope)
        local tooltipScope = innerScope(tooltipScope, Fusion, State, Components)
        return tooltipScope:BaseTooltip({
            Title = "Heat",
            Subtitle = tooltipScope:Computed(function(use)
                return `{use(heatLevel)} Heat Bars filled`
            end),
            SubtitleGradient = gradient,
            SubtitleGradientRotation = 90,
            Description = "Souls from defeated enemies fill the bar. Every full bar makes enemies tougher and drops more Candy Corn.",
            Gradient = gradient
        })
    end

    return scope:Block({
        Name = "SoulFurnaceHeat",
        Size = UDim2.fromOffset(WIDTH, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 8),
        Visible = scope:Not(furnace.IsBreakthroughShowing),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            Meter = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Keys.Tooltip] = tooltip,
                [Keys.TooltipPosition] = Vector2.new(0.5, 1),

                [Children] = {
                    Level = scope:BlackBlock({
                        Size = UDim2.fromOffset(BADGE_SIZE, BADGE_SIZE),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        CornerRadius = UDim.new(1, 0),

                        Content = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Output(tostring, heatLevel),
                            TextSize = 30
                        }),
                        Styling = {
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    },
                                    scope:New "UIGradient" {
                                        Color = gradient,
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = 90
                                    }
                                }
                            }),
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.25,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    },
                                    scope:GradientShine({
                                        Color = gradient,
                                        Speed = 0.5,
                                        Interval = 1,
                                        Rotation = -90
                                    })
                                }
                            })
                        },
                        Overlay = {
                            scope:Icon_26px({
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Icon = Images.Icons_26px.Flame,
                                ImageGradient = brightGradient,
                                ZIndex = 10
                            }),
                            scope:Stroke({
                                Thickness = 4,
                                Color = Colors.White,
                                CornerRadius = UDim.new(1, 0),

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Rotation = 45
                                }
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Inset = -4,
                                Color = Colors.Black,
                                CornerRadius = UDim.new(1, 0)
                            })
                        }
                    }),
                    Track = scope:Block({
                        Size = UDim2.fromScale(0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 6),

                                [Children] = {
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Heat Bars",
                                        TextSize = 24,
                                        TextGradient = brightGradient,
                                        TextXAlignment = Enum.TextXAlignment.Left,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    scope:Icon_26px({
                                        Size = UDim2.fromOffset(28, 28),
                                        Icon = scope:Fallback(soulsStates.Icon, Images.Icons_26px.Flame),
                                        LayoutOrder = 1
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Computed(function(use)
                                            local souls = Utils.formatNumber(math.floor(use(furnace.HeatSouls)))
                                            local required = Utils.formatNumber(use(furnace.HeatRequired))
                                            return `{souls} {Utils.transparency(`/ {required}`, 0.25)}`
                                        end),
                                        TextSize = 22,
                                        LayoutOrder = 2
                                    })
                                }
                            }),
                            -- A new bar per level, so the fill starts over in the next
                            -- colour instead of draining back.
                            Bar = scope:Computed(function(use, scope: typeof(scope))
                                local level = use(heatLevel)
                                return scope:Bar({
                                    Size = UDim2.new(1, 0, 0, BAR_HEIGHT),
                                    Progress = progress,
                                    Gradient = Recipes.GetHeatGradient(level + 1),
                                    BackgroundColor = trackColor(level),
                                    Divisions = 4,
                                    BounceOnProgress = true,
                                    LayoutOrder = 10
                                })
                            end)
                        }
                    })
                }
            }),
            Bonuses = scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    bonusLabel(scope, "EnemyHealth", {
                        Icon = Images.Icons_26px.Skull,
                        Color = Colors.Red,
                        Label = "Enemy HP",
                        Multiplier = furnace.HealthMultiplier,
                        Next = nextMultiplier(furnace.HealthGrowth, furnace.HealthMultiplier),
                        LayoutOrder = 1
                    }),
                    bonusLabel(scope, "CandyCorn", {
                        Icon = candyStates.Icon,
                        Label = "Candy Corn",
                        Multiplier = furnace.CandyMultiplier,
                        Next = nextMultiplier(furnace.CandyGrowth, furnace.CandyMultiplier),
                        LayoutOrder = 2
                    })
                }
            })
        }
    })
end
