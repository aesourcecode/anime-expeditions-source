local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Flow = require(Package.Components.Effects.Flow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

type Properties = {
    Level: Fusion.UsedAs<number>?,
    Exp: Fusion.UsedAs<number>?,
    HideText: boolean?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local redemptionProgress = scope:TKeyOf(Dependencies.GameState, { "Redemption" }, 0)
    local sacrificeProgress = scope:TKeyOf(Dependencies.GameState, { "Sacrifice" }, 0)
    local maxProgress = scope:TKeyOf(Dependencies.GameState, { "MaxProgress" }, 1)

    -- Testing
    if not RunService:IsRunning() then
        redemptionProgress = 25
        sacrificeProgress = 50
        maxProgress = 100
    end

    local majorityType = scope:Computed(function(use)
        local redemptionProgress = use(redemptionProgress)
        local sacrificeProgress = use(sacrificeProgress)
        if redemptionProgress >= sacrificeProgress then
            return "Redemption"
        end
        return "Sacrifice"
    end)
    local majorityProgress = scope:Switch(majorityType)({
        Redemption = redemptionProgress,
        Sacrifice = sacrificeProgress
    })
    local gradient = scope:Switch(majorityType)({
        Redemption = Colors.Gradients.EclipseDivinity,
        Sacrifice = Colors.Gradients.EclipseCorruption
    })

    return scope:Frame({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = props.LayoutOrder or 4,

        [Keys.Tooltip] = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:BaseTooltip({
                Title = "Redemption & Sacrifice",
                Subtitle = "Game Mechanic",
                SubtitleGradient = gradient,
                SubtitleGradientRotation = 90,
                Description = "Choose a Redemption, Sacrifice, or Neutral card every 5 waves. Every 10 waves, a boss boosts your leading meter.\n \nThe type of souls you obtain depend on which meter you fill.\n \nFill either the Sacrifice or Redemption meter to summon the boss and complete the stage!",
                Gradient = gradient,

                Labels = {
                    [1] = {
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local progress = use(redemptionProgress)
                            local maxProgress = use(maxProgress)
                            local formattedProgress = Utils.formatNumber(progress, 1)
                            -- local formattedMaxProgress =
                            -- Utils.formatNumber(maxProgress)
                            return `Redemption: {formattedProgress}%`
                        end)
                    },
                    [2] = {
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local progress = use(sacrificeProgress)
                            local maxProgress = use(maxProgress)
                            local formattedProgress = Utils.formatNumber(progress, 1)
                            -- local formattedMaxProgress =
                            -- Utils.formatNumber(maxProgress)
                            return `Sacrifice: {formattedProgress}%`
                        end)
                    }
                }
            })
        end,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:StyledBlock({
                Size = UDim2.fromOffset(800, 16),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0),
                ZIndex = 10,

                Content = {
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                        local progress = if index == 1 then sacrificeProgress else redemptionProgress
                        local gradient = if index == 1
                            then Colors.Gradients.EclipseCorruption
                            else Colors.Gradients.EclipseDivinity
                        local progressType = if index == 1 then "Sacrifice" else "Redemption"
                        local isMajority = scope:IsEqual(majorityType, progressType)

                        return index,
                            scope:Frame({
                                Size = UDim2.fromScale(0.5, 1),
                                ClipsDescendants = true,
                                LayoutOrder = index,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 2),
                                        PaddingRight = UDim.new(0, 2),
                                        PaddingTop = UDim.new(0, 2),
                                        PaddingBottom = UDim.new(0, 2)
                                    },
                                    scope:Bar({
                                        Size = UDim2.fromScale(2, 1),
                                        Position = scope:Switch(index)({
                                            [1] = UDim2.new(),
                                            [2] = UDim2.fromScale(1, 0)
                                        }),
                                        AnchorPoint = scope:Switch(index)({
                                            [1] = Vector2.zero,
                                            [2] = Vector2.xAxis
                                        }),
                                        Rotation = scope:Switch(index)({
                                            [1] = 0,
                                            [2] = 180
                                        }),
                                        Gradient = gradient,
                                        FillTransparency = scope:Switch(isMajority)({
                                            Default = 0.5,
                                            [true] = 0
                                        }),
                                        Progress = scope:Computed(function(use, scope: typeof(scope))
                                            local progress = use(progress)
                                            local maxProgress = use(maxProgress)
                                            return progress / maxProgress / 2
                                        end),
                                        IdleShine = false,
                                        BounceOnProgress = true
                                    })
                                }
                            })
                    end)
                },
                Styling = {
                    scope:Flow({
                        Size = UDim2.fromScale(1.25, 3),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Transparency = 0,
                        Velocity = scope:Switch(majorityType)({
                            Sacrifice = 0.3,
                            Redemption = -0.3
                        }),
                        Length = 0.5,
                        Gradient = gradient,
                        ZIndex = -10
                    }),
                    scope:Image({
                        Size = UDim2.fromOffset(104, 240),
                        Position = UDim2.new(0.5, 31, 0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = -90,
                        Image = "rbxassetid://85298601458530",
                        ImageGradient = gradient,
                        ScaleType = Enum.ScaleType.Fit,
                        ZIndex = 10
                    }),
                    scope:Image({
                        Size = UDim2.fromOffset(104, 240),
                        Position = UDim2.new(0.5, -31, 0.5, 0),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = 90,
                        Image = "rbxassetid://85298601458530",
                        ImageGradient = gradient,
                        ScaleType = Enum.ScaleType.Fit,
                        ZIndex = 10
                    }),
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                        local x = if index == 1 then 0.25 else 0.75
                        -- local gradient = if index == 1 then
                        -- Colors.Gradients.EclipseCorruption else
                        -- Colors.Gradients.EclipseDivinity

                        return index,
                            {
                                LeftDivider = scope:Image({
                                    Size = UDim2.fromOffset(25, 180),
                                    Position = UDim2.new(x, 0, 0, 0),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Rotation = 90,
                                    Image = "rbxassetid://123797381272988",
                                    ImageGradient = gradient,
                                    GradientRotation = 90,
                                    ImageWidth = 50,
                                    ImageHeight = 360,
                                    ScaleType = Enum.ScaleType.Fit
                                }),
                                RightDivider = scope:Image({
                                    Size = UDim2.fromOffset(25, 180),
                                    Position = UDim2.new(x, 0, 1, 0),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Rotation = 90,
                                    Image = "rbxassetid://123797381272988",
                                    ImageGradient = gradient,
                                    GradientRotation = 90,
                                    ImageWidth = 50,
                                    ImageHeight = 360,
                                    ScaleType = Enum.ScaleType.Fit
                                })
                            }
                    end),
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                        local x = if index == 1 then 0.25 else 0.75
                        local gradient = if index == 1
                            then Colors.Gradients.EclipseCorruption
                            else Colors.Gradients.EclipseDivinity

                        return index,
                            {
                                LeftDivider = scope:Image({
                                    Size = UDim2.fromOffset(25, 180),
                                    Position = UDim2.new(x, 0, 0, -4),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Rotation = 90,
                                    Image = "rbxassetid://123797381272988",
                                    ImageColor3 = Colors.Black,
                                    GradientRotation = 90,
                                    ImageWidth = 50,
                                    ImageHeight = 360,
                                    ScaleType = Enum.ScaleType.Fit,
                                    ZIndex = -10
                                }),
                                RightDivider = scope:Image({
                                    Size = UDim2.fromOffset(25, 180),
                                    Position = UDim2.new(x, 0, 1, 4),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Rotation = 90,
                                    Image = "rbxassetid://123797381272988",
                                    ImageColor3 = Colors.Black,
                                    GradientRotation = 90,
                                    ImageWidth = 50,
                                    ImageHeight = 360,
                                    ScaleType = Enum.ScaleType.Fit,
                                    ZIndex = -10
                                })
                            }
                    end)
                },
                Overlay = {
                    scope:Icon_26px({
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Skull,
                        ImageGradient = gradient
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(0.5, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        AnchorPoint = Vector2.new(0, 0.7),
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Left,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Dark,
                                ImageGradient = Colors.Gradients.EclipseCorruption
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Sacrifice",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local progress = use(sacrificeProgress)
                                    return `{Utils.formatNumber(progress, 1)}%`
                                end),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 20
                            })
                        }
                    }),
                    scope:Block({
                        Size = UDim2.fromScale(0.5, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.fromScale(1, 0),
                        AnchorPoint = Vector2.new(1, 0.7),
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:Icon_26px({
                                Icon = Images.Icons_26px.Light,
                                ImageGradient = Colors.Gradients.EclipseDivinity,
                                LayoutOrder = 20
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Redemption",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local progress = use(redemptionProgress)
                                    return `{Utils.formatNumber(progress, 1)}%`
                                end),
                                TextSize = 20,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    })
                }
            })
        }
    })
end
