local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    LockCamera = require(Package.Components.Camera.LockCamera),
    CameraShaker = require(Package.Components.Camera.CameraShaker),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst)
}

export type FaceRotations = {
    [number]: CFrame
}
export type Properties = Prompt.Properties & {
    DifficultyClass: Fusion.UsedAs<number>?,
    Result: Fusion.UsedAs<number>?,
    Bonus: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    DifficultyClass = 1,
    Result = 1,
    Bonus = 0,

    Distance = 3,
    Scale = 0.5,
    IntroScale = 0.25,
    FontFace = Font.fromId(12187376739, Enum.FontWeight.Bold)
}

local function setupDice(die: Model): FaceRotations
    local pivot = die:GetPivot()
    local faceRotations: FaceRotations = {}

    local primaryPart = die.PrimaryPart
    for _, child in primaryPart:GetChildren() do
        if not child:IsA("Attachment") then
            continue
        end

        local number = tonumber(child.Name)
        if not number or number < 1 or number > 20 then
            continue
        end

        assert(faceRotations[number] == nil, `Duplicate attachment for face {number}`)

        faceRotations[number] = pivot:ToObjectSpace(child.WorldCFrame).Rotation
    end

    for number = 1, 20 do
        assert(faceRotations[number] ~= nil, `Missing Face{number} attachment`)
    end
    return faceRotations
end

local function getResultOffset(
    die: Model,
    faceRotations: FaceRotations,
    result: number,
    resultNormal: Vector3?,
    numberTopDirection: Vector3?
): CFrame
    local faceRotation = assert(faceRotations[result], `Invalid D20 result: {result}`)

    resultNormal = resultNormal or Vector3.yAxis
    numberTopDirection = numberTopDirection or Vector3.new(0, 0, -1)
    assert(resultNormal.Magnitude > 0.0001, "Result normal cannot be zero")

    resultNormal = resultNormal.Unit

    numberTopDirection -= resultNormal * numberTopDirection:Dot(resultNormal)
    assert(numberTopDirection.Magnitude > 0.0001, "Number-top direction cannot be parallel to the result normal")

    numberTopDirection = numberTopDirection.Unit
    local desiredFaceRotation = CFrame.lookAt(Vector3.zero, numberTopDirection, resultNormal).Rotation

    local desiredPivotRotation = desiredFaceRotation * faceRotation:Inverse()
    local _currentPivot = die:GetPivot()
    return desiredPivotRotation
end

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        SinkInput = false,
        LockCamera = true,
        StackOrder = 5,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local viewportModel = scope:Value()
            local isStarted = scope:Value()
            local isDestroying = scope:Value(false)
            local isResultVisible = scope:Value(false)
            local isScreenDIMDisabled = scope:GetState("ScreenDimDisabled")

            local isVictory = scope:Computed(function(use)
                local difficultyClass = use(props.DifficultyClass) or 1
                local result = use(props.Result) or 1
                local bonus = use(props.Bonus) or 0
                return result + bonus >= difficultyClass
            end)

            local uiAssets = scope:ComputedAsync(nil, function(use)
                local assets = Actions.GetUIAsset("DiceRoll")
                if assets then
                    local clone = assets:Clone()
                    table.insert(scope, clone)
                    return clone
                end
            end)
            local diceModel = scope:ChildOf(uiAssets, "Dice")

            local resultOffset = scope:Computed(function(use)
                local viewportModel = use(viewportModel)
                if not viewportModel then
                    return CFrame.identity
                end

                local result = use(props.Result) or 1
                local faceRotations = setupDice(viewportModel)
                local offset = getResultOffset(viewportModel, faceRotations, result)
                local fixedOffset = CFrame.fromOrientation(math.pi, 3 * math.pi / 2, math.pi / 2) * offset
                return fixedOffset
            end)

            -- Styling
            local deviceScale = scope:DeviceScale(nil, nil, nil, true)

            local intro = scope:Intro(8)
            local outro = scope:Intro(25, nil, nil, isDestroying)
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)

            local resultIntro = scope:Intro(8, 0.5, nil, isResultVisible)
            local delayedResultIntro = scope:Intro(12, nil, 0.5, isResultVisible)
            local resultOutro = scope:Intro(25, nil, nil, isDestroying)
            local _resultAlpha = scope:Lerp(0, scope:Lerp(1, 0, resultOutro), resultIntro)
            local resultSpring = scope:Spring(scope:Value(0), 10, 0.5)

            local gradient = Colors.Gradients.BrightYellow
            local brightGradient = scope:Output(Utils.overlay, gradient)
            local scrollingGradient = scope:ScrollingGradient({
                ColorSequence = brightGradient
            })

            local primaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")
            local resultColor = scope:Switch(isVictory)({
                Default = primaryColor,
                [false] = Colors.DeepRed
            })

            scope:Observer(isDestroying):onChange(function()
                task.delay(0.1, function()
                    if props.OnClose then
                        props.OnClose()
                    end

                    promptScope:doCleanup()
                end)
            end)
            scope:Observer(isResultVisible):onChange(function()
                resultSpring:addVelocity(40)

                if peek(isVictory) then
                    scope:PlaySound("GuessUnitCorrect")
                else
                    scope:PlaySound("GuessUnitIncorrect")
                end
            end)

            isScreenDIMDisabled:set(true)

            table.insert(scope, function()
                isScreenDIMDisabled:set(false)
            end)

            table.insert(scope, Actions.ToggleControls(false))

            return {
                scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    ZIndex = -100,

                    [OnEvent("Activated")] = function()
                        if not peek(isStarted) then
                            intro:setPosition(1)
                            isStarted:set(true)
                        elseif not peek(isResultVisible) then
                            isResultVisible:set(true)
                        elseif not peek(isDestroying) then
                            if peek(delayedResultIntro) < 0.75 then
                                return
                            end
                            isDestroying:set(true)
                        end
                    end
                },

                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 32),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 48), true)
                            },
                            RewardDisplay = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                LayoutOrder = 50,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            })
                        },
                        Styling = {
                            DiceModel = scope:ViewportModel({
                                Size = UDim2.fromOffset(240, 240),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Model = diceModel,
                                ModelOutput = viewportModel,
                                Offset = scope:Computed(function(use)
                                    local resultOffset = use(resultOffset)
                                    local resultIntro = use(resultIntro)
                                    local intro = use(intro)
                                    local baseCFrame = CFrame.fromOrientation(0, 0, math.lerp(math.pi * 2, 0, intro))
                                    return baseCFrame:Lerp(resultOffset, resultIntro)
                                end),
                                Scale = scope:Lerp(
                                    scope:Lerp(props.IntroScale, props.Scale, alpha),
                                    props.Scale * 1.5,
                                    resultSpring
                                ),
                                MaxScale = props.Scale,
                                Distance = props.Distance,
                                Animated = false,

                                OnModelCreated = function(scope: Fusion.Scope, model: Model)
                                    local animator: Animator = model:FindFirstChild("Animator", true)
                                    local animation: Animation = model:FindFirstChild("Animation", true)
                                    if not animator or not animation then
                                        warn(`unable to load dice animation {animator} {animation}`)
                                        return
                                    end

                                    local highlightColor = scope:Lerp(
                                        scope:Lerp(primaryColor, resultColor, delayedResultIntro),
                                        Colors.White,
                                        resultSpring
                                    )
                                    scope:Hydrate(model) {
                                        [Children] = scope:New "Highlight" {
                                            FillColor = highlightColor,
                                            OutlineColor = highlightColor,
                                            FillTransparency = scope:Lerp(1, 0, resultSpring),
                                            OutlineTransparency = 0
                                        }
                                    }

                                    scope:Observer(isStarted):onChange(function()
                                        local track: AnimationTrack = animator:LoadAnimation(animation)
                                        table.insert(scope, track)

                                        table.insert(
                                            scope,
                                            task.spawn(function()
                                                table.insert(
                                                    scope,
                                                    track.Stopped:Once(function()
                                                        isResultVisible:set(true)
                                                    end)
                                                )
                                                track:Play()
                                            end)
                                        )
                                        scope:Observer(isResultVisible):onChange(function()
                                            track:Stop(0.01)
                                        end)
                                    end)
                                end,

                                Styling = {
                                    ResultEffect = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(isResultVisible) then
                                            return
                                        end

                                        return {
                                            scope:SparkleRing({
                                                Size = UDim2.fromScale(2, 2),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Gradient = gradient,
                                                GradientRotation = 45,
                                                ImageTransparency = 0.25,
                                                ZIndex = 100
                                            }),
                                            scope:Burst({
                                                Size = UDim2.fromScale(3, 3),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                Gradient = gradient,
                                                Count = 8,
                                                Lifetime = 2,
                                                ZIndex = 10,

                                                [Children] = scope:New "UIScale" {
                                                    Scale = 2
                                                }
                                            })
                                        }
                                    end)
                                }
                            })
                        },
                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            }
                        }
                    })
                }),

                ViewportGui = scope:Computed(function(use, scope: typeof(scope))
                    scope:ViewportGui({
                        Distance = 4,
                        Brightness = 2,

                        [Children] = {
                            Scaled = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                ZIndex = 100,

                                [Children] = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 32),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 24), true),
                                            PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 48), true)
                                        }
                                    },
                                    Styling = {
                                        scope:ThemedBlock({
                                            Size = scope:Lerp(
                                                UDim2.fromOffset(720, 640),
                                                UDim2.fromOffset(480, 640),
                                                intro
                                            ),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Position = UDim2.new(0.5, 0, 0.5, -40),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Theme = "SideGradient",
                                            Gradient = gradient,
                                            BackgroundTransparency = scope:Lerp(1, 0.15, alpha),
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            VerticalFlex = Enum.UIFlexAlignment.SpaceAround,

                                            Content = {},
                                            Overlay = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 24),
                                                    PaddingBottom = UDim.new(0, 24)
                                                },

                                                Header = scope:Block({
                                                    Position = UDim2.fromScale(0.5, 0),
                                                    AnchorPoint = Vector2.new(0.5, 0),
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                                    [Children] = {
                                                        scope:ThemedBlock({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Theme = "Ink",

                                                            Content = {
                                                                scope:New "UIPadding" {
                                                                    PaddingTop = UDim.new(0, 8),
                                                                    PaddingBottom = UDim.new(0, 8)
                                                                },
                                                                scope:StyledTextLabel({
                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                    Text = "DIFFICULTY\nCLASS",
                                                                    TextSize = 24,
                                                                    FontFace = props.FontFace
                                                                })
                                                            }
                                                        }),
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = props.DifficultyClass,
                                                            TextSize = 64,
                                                            TextColor3 = scope:Lerp(
                                                                Colors.White,
                                                                resultColor,
                                                                delayedResultIntro
                                                            ),
                                                            FontFace = props.FontFace,
                                                            LayoutOrder = 5
                                                        })
                                                    }
                                                }),
                                                scope:ThemedBlock({
                                                    Position = UDim2.fromScale(0.5, 1),
                                                    AnchorPoint = Vector2.new(0.5, 1),
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Theme = "Ink",

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 8),
                                                            PaddingBottom = UDim.new(0, 8)
                                                        },
                                                        scope:StyledTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = scope:Computed(function(use)
                                                                if not use(isStarted) then
                                                                    return "Click anywhere to roll dice"
                                                                end
                                                                if not use(isResultVisible) then
                                                                    return "Click anywhere to skip"
                                                                end
                                                                local bonus = use(props.Bonus) or 0
                                                                if bonus ~= 0 then
                                                                    local result = use(props.Result) or 1
                                                                    local sign = if bonus > 0 then "+" else "-"
                                                                    return `Roll {result} {sign} {math.abs(bonus)} = {result + bonus}\nClick anywhere to close`
                                                                end
                                                                return "Click anywhere to close"
                                                            end),
                                                            TextSize = 24,
                                                            FontFace = props.FontFace
                                                        })
                                                    }
                                                })
                                            }
                                        }),

                                        scope:ThemedBlock({
                                            Size = scope:Lerp(
                                                UDim2.fromOffset(720, 400),
                                                UDim2.fromOffset(400, 400),
                                                intro
                                            ),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Theme = "Color",
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = scope:Lerp(1, 0, alpha),
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:ThemedBlock({
                                                    Size = scope:Lerp(
                                                        UDim2.fromOffset(560, 360),
                                                        UDim2.fromOffset(360, 360),
                                                        intro
                                                    ),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Theme = "FutureGray",
                                                    BackgroundTransparency = scope:Lerp(1, 0, alpha),
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center
                                                })
                                            },
                                            Overlay = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = UDim.new(0, 32),
                                                    PaddingBottom = UDim.new(0, 32)
                                                },
                                                Result = scope:Computed(function(use, scope: typeof(scope))
                                                    if not use(isResultVisible) then
                                                        return
                                                    end

                                                    local intro = scope:Intro(12, 1, 0.5)

                                                    return {
                                                        scope:GlowTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Position = UDim2.fromScale(0.5, 1),
                                                            AnchorPoint = Vector2.new(0.5, 1),
                                                            Text = scope:Switch(isVictory)({
                                                                Default = "FAILURE",
                                                                [true] = "SUCCESS"
                                                            }),
                                                            TextSize = 56,
                                                            TextGradient = scope:Switch(isVictory)({
                                                                Default = Colors.Gradients.BrightRed,
                                                                [true] = Colors.Gradients.Gold
                                                            }),
                                                            GradientRotation = 90,
                                                            TextTransparency = scope:Lerp(1, 0, intro),
                                                            StrokeTransparency = scope:Lerp(1, 0, intro),
                                                            FontFace = props.FontFace
                                                        })
                                                    }
                                                end)
                                            },
                                            Styling = {
                                                scope:SoftGlow({
                                                    Size = UDim2.fromOffset(560, 560),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    ImageColor3 = Colors.Black,
                                                    ImageTransparency = scope:Lerp(1, 0, alpha)
                                                }),
                                                scope:SoftGlow({
                                                    Size = UDim2.fromOffset(560, 560),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    ImageColor3 = Colors.Black,
                                                    ImageTransparency = scope:Lerp(1, 0, alpha)
                                                })
                                            }
                                        }),

                                        Victory = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(isResultVisible) or not use(isVictory) then
                                                return
                                            end

                                            return scope:Shine({
                                                Size = scope:Lerp(
                                                    UDim2.fromOffset(320, 320),
                                                    UDim2.fromOffset(640, 640),
                                                    resultIntro
                                                ),
                                                Position = UDim2.fromScale(0.5, 0.5),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Gradient = gradient,
                                                Transparency = scope:Lerp(1, 0.75, resultIntro)
                                            })
                                        end)
                                    },
                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = deviceScale
                                        },
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill,
                                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                        }
                                    }
                                })
                            }),
                            -- Dim = scope:New "Frame" { Size = UDim2.fromScale(1, 1),
                            -- BackgroundColor3 = Colors.DarkerGray,
                            -- BackgroundTransparency = scope:Lerp(1, 0.5, alpha), },
                            Vignette = scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = Images.VignetteOverlay,
                                ImageColor3 = Colors.Black,
                                ImageTransparency = scope:Lerp(1, 0, alpha),
                                ZIndex = 10
                            }
                        }
                    })
                end)
            }
        end
    })

    return promptScope
end
