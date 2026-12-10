local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local BlackBlock = require(Package.Components.Base.StyledBlock.Black)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Bar = require(Package.Components.Base.Bar),
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Burst = require(Package.Components.Effects.Burst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = UnitProcessor.Properties & BlackBlock.Properties & {
    UnitStates: UnitProcessor.State?,
    GainedExp: Fusion.UsedAs<number>,
    DelayTime: Fusion.UsedAs<number>?,
    TweenInfo: TweenInfo?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 108),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    Padding = UDim.new(0, 12),
    CornerRadius = UDim.new(0, 8),
    TweenInfo = TweenInfo.new(2, Enum.EasingStyle.Cubic)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = props.UnitStates or scope:UnitProcessor(props)

    -- Styling
    local expBar = scope:Value()
    local styling = scope:Value()
    local slot = scope:Value()
    local scale = scope:Spring(scope:Value(1), 10)
    local intro = scope:TweenIntro(props.TweenInfo, props.DelayTime)
    local gradient = Colors.Gradients.BrightYellow

    local expLeft = scope:Lerp(props.GainedExp, 0, intro)
    local previewExp = scope:Computed(function(use, scope: typeof(scope))
        local currentExp = use(unitStates.TotalExp) or 0
        local expLeft = use(expLeft) or 0
        return currentExp - expLeft
    end)
    local previewLevel = scope:Computed(function(use, scope: typeof(scope))
        local UnitLevelInfo = Dependencies.Information.UnitLevelInfo
        if UnitLevelInfo.GetLevel then
            local previewExp = use(previewExp)
            return UnitLevelInfo:GetLevel(previewExp)
        end
        return use(unitStates.Level)
    end)
    local previewData = scope:Computed(function(use, scope: typeof(scope))
        local unitData = use(unitStates.Data) or {}
        local previewLevel = use(previewLevel)
        local previewExp = use(previewExp)
        local previewData = table.clone(unitData)
        previewData.EXP = previewExp
        previewData.Level = previewLevel
        return previewData
    end)
    local previewStates = scope:UnitProcessor({
        Data = previewData
    })

    -- Level Up Effect
    local function playEffect()
        scale:addVelocity(1)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = 0,
            CornerRadius = props.CornerRadius,
            ZIndex = 10,
            Parent = styling
        })
        scope:SparkleRing({
            Size = UDim2.fromScale(2, 2),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = Utils.overlay(gradient),
            GradientRotation = 45,
            Parent = slot
        })
    end

    local oldLevel = peek(previewStates.Level)
    scope:Observer(previewStates.Level):onChange(function()
        local newLevel = peek(previewStates.Level)
        if newLevel > oldLevel then
            playEffect()
        end
        oldLevel = newLevel
    end)

    return scope:BlackBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            slot:set(scope:Slot({
                Size = UDim2.fromScale(1, 1),
                AssetType = "Unit",
                Data = previewData,
                UnitStates = previewStates,
                HidePreview = true,
                TooltipAlignment = Enum.HorizontalAlignment.Left,

                [Keys.TooltipPosition] = Vector2.new(0, 0.5)
            })),
            scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 2),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 4),
                                PaddingRight = UDim.new(0, 4)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(
                                    string.format,
                                    `{Utils.transparency("Lvl %i", 0)}/%i`,
                                    previewStates.Level,
                                    previewStates.MaxLevel
                                ),
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local previewExp = use(previewStates.Exp) or 0
                                    return `{Utils.formatNumber(math.round(previewExp))} EXP`
                                end),
                                TextSize = 18,
                                TextTransparency = 0.25,
                                TextXAlignment = Enum.TextXAlignment.Right,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    expBar:set(scope:New "Frame" {
                        Size = UDim2.new(1, 0, 0, 12),
                        BackgroundTransparency = 1,
                        LayoutOrder = 10,

                        [Children] = scope:Bar({
                            Size = scope:Lerp(UDim2.fromScale(0, 0.5), UDim2.fromScale(1, 1), scale),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                local exp = use(previewStates.Exp) or 0
                                local maxExp = use(previewStates.MaxExp) or 1
                                return exp / maxExp
                            end),
                            Gradient = gradient,
                            IdleShine = true,
                            UseSpring = false
                        })
                    }),
                    scope:New "Frame" {
                        BackgroundTransparency = 1,
                        LayoutOrder = 15,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    },
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local expLeft = use(expLeft) or 0
                                    local roundedExp = math.round(expLeft)

                                    if roundedExp > 0 then
                                        return `+{Utils.formatNumber(roundedExp)} EXP`
                                    end

                                    local gainedExp = use(props.GainedExp) or 0
                                    local roundedExp = math.round(gainedExp)
                                    return `Gained {Utils.formatNumber(roundedExp)} EXP!`
                                end),
                                TextSize = 18,
                                TextGradient = gradient,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    })
                }
            })
        },
        Styling = styling:set(scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1
        })
    }))
end
