local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Image = require(Package.Components.Base.Image),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    TraitIcon = require(Package.Components.Icons.Trait),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    Shine = require(Package.Components.Effects.Shine),
    OriginalShine = require(Package.Components.Effects.Shine.Original),
    Burst = require(Package.Components.Effects.Burst),
    SparkleBurst = require(Package.Components.Effects.SparkleBurst),
    SwirlBurst = require(Package.Components.Effects.SwirlBurst),
    CenterSparkles = require(Package.Components.Effects.CenterSparkles),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TraitProcessor = require(Package.Components.Processors.Trait)
}

type Properties = {
    Trait: Fusion.UsedAs<string>,
    AbsoluteSize: Fusion.UsedAs<Vector2>,
    AbsolutePosition: Fusion.UsedAs<Vector2>,
    ImpactTime: number?,
    Duration: number?,
    [any]: any
}
local DefaultProperties: Properties = {
    Trait = "Unbound",
    AbsoluteSize = Vector2.new(64, 64),
    AbsolutePosition = workspace.CurrentCamera.ViewportSize / 2,
    ImpactTime = 1.75,
    Duration = 4
}

local guiContainer = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local traitStates = scope:TraitProcessor(props)
    local traitHideTime = scope:GetState("TraitIconHidden")
    local impactTime = scope:Switch(traitStates.Filtered)({
        Default = props.ImpactTime - 0.5,
        [true] = props.ImpactTime
    })

    -- Styling
    local container = scope:Value()
    local guiInset = scope:GuiInset()
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = scope:Output(Utils.overlay, traitStates.Gradient, Colors.Black, 0.25)
    })

    local intro = scope:Spring(scope:Intro(16), 8)
    local outroGrow = scope:Spring(
        scope:Intro(
            24,
            nil,
            scope:Computed(function(use, scope: typeof(scope))
                return use(impactTime) - 0.3
            end)
        ),
        12
    )
    local outro = scope:Spring(
        scope:Intro(24, nil, impactTime),
        scope:Switch(traitStates.Filtered)({
            Default = 16,
            [true] = 8
        })
    )
    local alpha = scope:Lerp(intro, 0, outro)
    local bounceAlpha = scope:Lerp(scope:Lerp(intro, 1.5, outroGrow), 0, outro)
    local isOutroComplete = scope:IsGreaterThan(outro, 0.975)
    local isHidden = scope:IsGreaterThan(outro, 0.99)
    local hasOutroStarted = scope:IsGreaterThan(outro, 0)

    local revealIntro = scope:Intro(12)
    local revealOutro = scope:Intro(4, nil, 0.35)
    local revealAlpha = scope:Lerp(revealIntro, 0, revealOutro)
    local isRevealComplete = scope:IsGreaterThan(revealIntro, 0.975)
    local _revealTransparency = scope:Lerp(1, scope:Lerp(1, 0, revealOutro), bounceAlpha)
    local textIntro = scope:Intro(12, nil, nil, scope:And(isRevealComplete, scope:Not(hasOutroStarted)))
    local textTransparency = scope:Lerp(1, 0, textIntro)

    local osClock = scope:OsClock(false)
    local startTime = peek(osClock)
    local deviceScale = scope:DeviceScale()

    local initialSize = scope:Computed(function(use, scope: typeof(scope))
        local absoluteSize = use(props.AbsoluteSize) or Vector2.one
        local deviceScale = use(deviceScale)
        return UDim2.fromOffset(absoluteSize.X / deviceScale, absoluteSize.Y / deviceScale)
    end)
    local initialPosition = scope:Computed(function(use, scope: typeof(scope))
        local absolutePosition = use(props.AbsolutePosition) or Vector2.zero
        local guiInset = use(guiInset) or Vector2.zero
        local deviceScale = use(deviceScale)
        return UDim2.fromOffset(absolutePosition.X / deviceScale, (absolutePosition.Y + guiInset.Y) / deviceScale)
    end)
    local clockAlpha = scope:Computed(function(use, scope: typeof(scope))
        local osClock = use(osClock)
        local duration = 12
        local elapsed = osClock - startTime
        return elapsed % duration / duration
    end)

    if peek(props.Trait) == "Unbound" then
        scope:PlaySound("UnboundTrait", nil, true)
    else
        scope:PlaySound("MythicTrait", nil, true)
    end

    traitHideTime:set(startTime)
    scope:SparkleBurst({
        Size = UDim2.fromScale(12, 12),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Count = 12,
        Lifetime = 4,
        Transparency = scope:Lerp(1, 0, revealAlpha),
        Gradient = scrollingGradient,
        Parent = container
    })

    scope:Observer(isOutroComplete):onChange(function()
        scope:SparkleBurst({
            Size = UDim2.fromScale(6, 6),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            MinSize = 12,
            MaxSize = 32,
            Count = 6,
            Lifetime = 2,
            Gradient = scrollingGradient,
            Parent = container,
            ZIndex = 100
        })
        scope:SparkleRing({
            Size = UDim2.fromScale(3, 3),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = scrollingGradient,
            Parent = container,
            ZIndex = 100
        })
    end)
    scope:Observer(isHidden):onChange(function()
        if peek(traitHideTime) == startTime then
            traitHideTime:set(nil)
        end
    end)
    table.insert(scope, function()
        if peek(traitHideTime) == startTime then
            traitHideTime:set(nil)
        end
    end)
    table.insert(
        scope,
        task.delay(props.Duration, function()
            task.spawn(function()
                scope:doCleanup()
            end)
        end)
    )

    scope:ScreenGui({
        DisplayOrder = 100000,
        Parent = guiContainer,

        [Children] = {
            scope:Image({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = scope:Lerp(1, 0.25, alpha),
                BackgroundColor3 = Colors.Black,
                Image = Images.VignetteOverlay,
                ImageTransparency = scope:Lerp(1, 0.6, alpha),
                -- Active = scope:Not(hasOutroStarted),
                ZIndex = -100,

                [Children] = scope:New "UIGradient" {
                    Color = scrollingGradient,
                    Rotation = 45
                }
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            container:set(scope:New "Frame" {
                                Size = scope:Lerp(initialSize, UDim2.fromOffset(280, 280), bounceAlpha),
                                Position = scope:Lerp(UDim2.fromScale(0.5, 0.5), initialPosition, outro), --scope:Lerp(initialPosition, UDim2.fromScale(0.5, 0.5), bounceAlpha),
                                AnchorPoint = scope:Lerp(Vector2.new(0.5, 0.5), Vector2.zero, outro), --scope:Lerp(Vector2.zero, Vector2.new(0.5, 0.5), bounceAlpha),
                                BackgroundTransparency = 1,

                                [Children] = {
                                    scope:Block({
                                        Size = UDim2.fromScale(3, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Position = UDim2.fromScale(0.5, 1),
                                        AnchorPoint = Vector2.new(0.5, 0),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        ZIndex = 100,

                                        [Children] = {
                                            Trait = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = traitStates.Name,
                                                TextSize = 64,
                                                TextGradient = scrollingGradient,
                                                GradientRotation = 0,
                                                TextTransparency = textTransparency,
                                                StrokeTransparency = textTransparency,
                                                StrokeColor = Colors.DarkerGray
                                            }),
                                            Rarity = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:Output(string.format, "%s Trait", traitStates.Rarity),
                                                TextSize = 32,
                                                TextTransparency = textTransparency,
                                                StrokeTransparency = textTransparency,
                                                StrokeColor = Colors.DarkerGray,
                                                StrokeThickness = 4,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    scope:TraitIcon({
                                        Size = UDim2.fromScale(1, 1),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = scope:Lerp(1, scope:Lerp(1, 0, revealOutro), intro),
                                        Rotation = scope:Lerp(scope:Lerp(0, 0, intro), -720, outro),
                                        Trait = traitStates.Trait,
                                        Visible = scope:Not(isHidden),
                                        ZIndex = 10
                                    }),
                                    scope:Shine({
                                        Size = scope:Lerp(
                                            UDim2.fromScale(0, 0),
                                            UDim2.fromScale(2.5, 2.5),
                                            bounceAlpha
                                        ),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Rotation = scope:Lerp(0, 360, clockAlpha),
                                        Transparency = scope:Lerp(1, 0, bounceAlpha),
                                        Gradient = scrollingGradient,
                                        GradientRotation = 45
                                    }),
                                    scope:SoftGlow({
                                        Size = UDim2.fromScale(5, 5),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = scope:Lerp(1, 0.65, bounceAlpha),
                                        ZIndex = -20,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scrollingGradient,
                                            Rotation = 45
                                        }
                                    }),
                                    scope:SoftGlow({
                                        Size = UDim2.fromScale(3, 3),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = scope:Lerp(1, 0, bounceAlpha),
                                        ZIndex = -20,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scrollingGradient,
                                            Rotation = 45
                                        }
                                    }),
                                    scope:SoftGlow({
                                        Size = UDim2.fromScale(6, 6),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = scope:Lerp(1, 0, revealAlpha),
                                        ZIndex = 20,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scrollingGradient,
                                            Rotation = 45
                                        }
                                    }),
                                    scope:OriginalShine({
                                        Size = scope:Lerp(UDim2.fromScale(4, 4), UDim2.fromScale(6, 6), revealAlpha),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Rotation = scope:Lerp(0, 720, clockAlpha),
                                        Transparency = scope:Lerp(1, 0, revealAlpha),
                                        Gradient = scrollingGradient,
                                        GradientRotation = 45
                                    }),
                                    scope:OriginalShine({
                                        Size = scope:Lerp(UDim2.fromScale(8, 8), UDim2.fromScale(6, 6), revealAlpha),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Rotation = scope:Lerp(0, 720, clockAlpha),
                                        Transparency = scope:Lerp(1, 0, revealAlpha),
                                        Gradient = scrollingGradient,
                                        GradientRotation = 45
                                    })
                                    -- scope:CenterSparkles { Size = UDim2.fromScale(3,
                                    -- 3), Position = UDim2.fromScale(0.5, 0.5),
                                    -- AnchorPoint = Vector2.new(0.5, 0.5), Transparency =
                                    -- scope:Lerp(1, 0, revealAlpha), Count = 12, Gradient =
                                    -- scrollingGradient, ZIndex = 10, },
                                }
                            })
                        }
                    }
                }
            })
        }
    })

    return scope
end
