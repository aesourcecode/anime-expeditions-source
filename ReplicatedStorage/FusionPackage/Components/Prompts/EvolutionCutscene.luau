local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
const CameraShakePresets = require("../../../Shared/CameraShakePresets")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    LockCamera = require(Package.Components.Camera.LockCamera),
    CameraShaker = require(Package.Components.Camera.CameraShaker),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit)
}

export type Properties = {
    InitialData: Fusion.UsedAs<Types.UnitData>,
    ResultData: Fusion.UsedAs<Types.UnitData>,
    OnClose: (() -> ())?
}

local Parameters = {
    InitialRotation = 0,
    Offset = Vector3.new(0, 0.025 / 2, 0),
    Distance = 5.5,
    Scale = 0.1,
    IntroScale = 0.005,
    AnimationSpeed = 0.75
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        SinkInput = false,
        LockCamera = true,
        StackOrder = 5,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local initialStates = scope:UnitProcessor({ Data = props.InitialData })
            local resultStates = scope:UnitProcessor({ Data = props.ResultData })
            local isResultVisible = scope:Value(false)
            local isDestroying = scope:Value(false)
            local model = scope:Value()

            local currentStates = scope:Switch(isResultVisible)({
                [false] = initialStates,
                [true] = resultStates
            })

            -- Animation
            local oldTrack
            local animation = scope:New "Animation" {
                AnimationId = "rbxassetid://79528822012377"
            }
            scope:Observer(model):onChange(function()
                local model = peek(model)
                if not model then
                    return
                end

                if model:HasTag("DisableEvolveAnimation") then
                    table.insert(
                        scope,
                        task.delay(0.725 / Parameters.AnimationSpeed, function()
                            isResultVisible:set(true)
                        end)
                    )
                    return
                end

                local animationTrack: AnimationTrack =
                    Actions.PlayAnimation(model, animation, Enum.AnimationPriority.Action4, false)
                animationTrack:AdjustSpeed(Parameters.AnimationSpeed)

                if oldTrack then
                    animationTrack.TimePosition = oldTrack.TimePosition
                else
                    oldTrack = animationTrack

                    table.insert(
                        scope,
                        animationTrack:GetMarkerReachedSignal("ShowResult"):Once(function()
                            isResultVisible:set(true)
                        end)
                    )
                end
            end)

            local sound = scope:PlaySound("Evolve")

            -- FOV
            local currentCamera = workspace.CurrentCamera
            local originalFOV = currentCamera.FieldOfView
            local cameraFOV = scope:Value(originalFOV)
            local tweenLength = scope:Value(1)
            local tweenInfo = scope:Output(TweenInfo.new, tweenLength, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            local tweenedFOV = scope:Tween(cameraFOV, tweenInfo)

            scope:Observer(tweenedFOV):onChange(function()
                currentCamera.FieldOfView = peek(tweenedFOV)
            end)

            table.insert(scope, function()
                currentCamera.FieldOfView = peek(originalFOV)
            end)

            -- Camera
            local initialCFrame = currentCamera.CFrame
            local cameraShake = scope:Value(CFrame.identity)
            local cameraShaker = scope:CameraShaker({
                Output = cameraShake
            })

            cameraFOV:set(55)
            cameraShaker:ShakeSustain(CameraShakePresets.EvolutionAE)

            scope:Observer(cameraShake):onChange(function()
                local cameraShake = peek(cameraShake) or CFrame.identity
                currentCamera.CFrame = initialCFrame * cameraShake
            end)

            scope:Observer(isResultVisible):onChange(function()
                cameraShaker:StopSustained(0.3)
                tweenLength:set(0.5)
                cameraFOV:set(originalFOV)
            end)

            -- Screen Effects
            local isScreenDimDisabled = scope:GetState("ScreenDimDisabled")
            local toggledBillboards = Actions.ToggleBillboards(false)

            isScreenDimDisabled:set(true)
            scope:DisableDepthOfField()

            table.insert(scope, Actions.ToggleControls(false))
            table.insert(scope, function()
                isScreenDimDisabled:set(false)
                Actions.ToggleBillboards(true, toggledBillboards)

                if props.OnClose then
                    props.OnClose()
                end
            end)

            -- Styling
            local intro = scope:Intro(15 * Parameters.AnimationSpeed, 0.6)
            local rotationIntro = scope:Intro(8 * Parameters.AnimationSpeed, 0.75)
            local transitionIntro = scope:Intro(15 * Parameters.AnimationSpeed, 0.6)
            local shrinkIntro = scope:Spring(
                scope:Switch(isResultVisible)({
                    [false] = scope:Intro(9 * Parameters.AnimationSpeed, nil, 0.4),
                    [true] = 0
                }),
                12
            )
            local outro = scope:Intro(25, nil, nil, isDestroying)

            local deviceScale = scope:DeviceScale()
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)
            local transitionAlpha = scope:Lerp(0, scope:Lerp(1, 0, outro), transitionIntro)

            local gradient = scope:KeyOf(currentStates, "Gradient")
            local brightGradient = scope:Output(Utils.overlay, gradient)
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = brightGradient
            })

            scope:Observer(isDestroying):onChange(function()
                task.delay(0.1, function()
                    promptScope:doCleanup()
                end)
            end)
            scope:Observer(isResultVisible):onChange(function()
                transitionIntro:addVelocity(-10)
            end)

            local background = scope:ViewportGui({
                Distance = 1,

                [Children] = {
                    Dim = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = scope:Lerp(1, 0.35, alpha)
                    },
                    RarityEffects = scope:Computed(function(use, scope: typeof(scope))
                        if use(isResultVisible) then
                            return {
                                Vignette = scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    Image = Images.VignetteOverlay,
                                    ImageColor3 = Colors.White,
                                    ImageTransparency = scope:Lerp(1, 0.5, rotationIntro),
                                    ZIndex = 10,

                                    [Children] = scope:New "UIGradient" {
                                        Color = scrollingGradient,
                                        Rotation = 45
                                    }
                                }
                                -- scope:Shine { Size = scope:Lerp(UDim2.fromScale(0.5,
                                -- 0.5), UDim2.fromScale(1.25, 1.25), rotationIntro),
                                -- Position = UDim2.fromScale(0.5, 0.5), AnchorPoint =
                                -- Vector2.new(0.5, 0.5), Transparency = scope:Lerp(1,
                                -- 0.25, rotationIntro), Gradient = scrollingGradient,
                                -- GradientRotation = 45, ZIndex = 20,

                                --  [Children] = scope:New "UIAspectRatioConstraint" {},
                                --  },
                            }
                        end
                    end)
                }
            })

            table.insert(scope, props.OnClose)

            return {
                scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = -100,

                    [OnEvent("Activated")] = function()
                        if not peek(isResultVisible) then
                            if peek(transitionIntro) < 0.975 then
                                return
                            end
                            if sound then
                                sound.TimePosition = 0.95
                            end
                            isResultVisible:set(true)
                        else
                            if peek(rotationIntro) < 0.975 then
                                return
                            end
                            isDestroying:set(true)
                        end
                    end
                },
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 32),

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 48), true)
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(), transitionAlpha),
                                        PaddingBottom = UDim.new(0, 48)
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local unitStates = use(currentStates)
                                            local name = use(unitStates.Name)
                                            local amount = use(unitStates.Amount) or 1

                                            if amount > 1 then
                                                return `{Utils.formatNumber(amount)}x {name}`
                                            end
                                            return name
                                        end),
                                        TextSize = 48,
                                        TextXAlignment = Enum.TextXAlignment.Center
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromOffset(0, 32),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Text = scope:Output(
                                            string.format,
                                            "%s Unit",
                                            scope:KeyOf(currentStates, "Rarity")
                                        ),
                                        TextSize = 32,
                                        TextGradient = scope:ScrollingGradient({
                                            ColorSequence = gradient,
                                            Keypoints = 3
                                        }),
                                        GradientRotation = 0,
                                        StrokeThickness = 3.5,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    })
                                }
                            }),
                            RewardDisplay = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                LayoutOrder = 50,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            }),
                            Footer = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingBottom = scope:InsetPadding(
                                            "Bottom",
                                            scope:Lerp(UDim.new(0, 64), UDim.new(), transitionAlpha),
                                            true
                                        )
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(isResultVisible)({
                                            [false] = "(Click anywhere to skip)",
                                            [true] = "(Click anywhere to close)"
                                        }),
                                        TextSize = 24,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    })
                }),
                scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = deviceScale
                        },
                        scope:Computed(function(use, scope: typeof(scope))
                            local unitStates = use(currentStates)
                            local scale = Parameters.Scale -- scope:Lerp(Parameters.IntroScale, Parameters.Scale, scope:Lerp(transitionAlpha, 0.5, shrinkIntro))

                            return scope:UnitViewportDisplay({
                                Size = UDim2.fromOffset(720, 720),
                                UnitStates = unitStates,
                                ModelOutput = model,
                                Offset = scope:Computed(function(use, scope: typeof(scope))
                                    local transitionAlpha = use(transitionAlpha)
                                    local intro = use(rotationIntro)

                                    local rotationIntro = (1 - intro) * Parameters.InitialRotation
                                    local rotationCFrame = CFrame.fromOrientation(0, rotationIntro, 0)
                                    return CFrame.new(Parameters.Offset * transitionAlpha) * rotationCFrame
                                end),
                                Scale = scale,
                                MaxScale = Parameters.Scale,
                                Distance = Parameters.Distance,
                                RarityAuraEnabled = false,
                                TraitAuraEnabled = false,
                                Overlay = {
                                    Tooltip = scope:UnitTooltip({
                                        Position = UDim2.new(1, -64, 0.5, 0),
                                        AnchorPoint = Vector2.new(0, 0.5),
                                        UnitStates = unitStates,
                                        HidePreview = true,
                                        UIScale = 1,

                                        [Children] = scope:New "UIScale" {
                                            Scale = transitionAlpha
                                        }
                                    })
                                },

                                OnModelCreated = function(scope: Fusion.Scope, model: Model)
                                    scope:Hydrate(model) {
                                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                                            local isResult = use(isResultVisible)
                                            local initial = if isResult then 0 else 1
                                            local result = if isResult then 1 else 0
                                            local speed = if isResult then 6 else 8
                                            local intro = scope:Intro(speed * Parameters.AnimationSpeed)

                                            return scope:New "Highlight" {
                                                FillColor = Colors.White,
                                                OutlineColor = Colors.White,
                                                FillTransparency = scope:Lerp(initial, result, intro),
                                                OutlineTransparency = 1
                                            }
                                        end)
                                    }

                                    -- VFX
                                    local vfx = ReplicatedStorage.Assets.VisualEffects.OtherVFX.EvolveFast:Clone()
                                    local vfxModel: Model = scope:New "Model" {
                                        [Children] = vfx
                                    }

                                    local rarity = peek(resultStates.Rarity)
                                    local gradient = Colors.Gradients[rarity] or Colors.Gradients.White
                                    local brightGradient = Utils.overlay(gradient)

                                    for _, particleEmitter: ParticleEmitter in vfx:QueryDescendants("ParticleEmitter") do
                                        particleEmitter.Color = brightGradient
                                    end

                                    vfxModel:PivotTo(model:GetPivot())
                                    vfxModel.Parent = model
                                    Actions.EmitVFX(vfx)
                                end
                            })
                        end)
                    }
                })
            }
        end
    })

    return promptScope
end
