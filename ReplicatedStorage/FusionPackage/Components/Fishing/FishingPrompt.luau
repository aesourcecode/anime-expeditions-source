local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

const GAME_PARAMS = {
    MinReelVelocity = -0.75,
    MaxReelVelocity = 0.75,
    ReelControl = 3,

    BounceStrength = 0.6,
    BounceSFXThreshold = 0.05,
    IntroEaseTime = 4,

    InControlVelocity = 0.3,
    OutControlVelocity = 0.2,

    BaseFishVelocity = 0.4,
    StartProgress = 0.25,
    EndDelay = 1.5
}

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BouncingTextLabel = require(Package.Components.Base.StyledTextLabel.Bouncing),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Burst = require(Package.Components.Effects.Burst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    FishingProcessor = require(Package.Components.Fishing.FishingProcessor)
}

type Properties = Prompt.Properties & {
    MovementFrequency: number?,
    SpeedProfile: number?,
    TrackingProfile: number?,

    OnResult: (isVictory: boolean) -> ()
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    SinkInput = false,
    HideUI = true,
    NextStackOrder = true,

    MovementFrequency = { 0.7, 1.2 },
    SpeedProfile = 1,
    TrackingProfile = { 0.7, 1.2 },

    OnResult = function() end
}

local function getNextMovementTime(movementFrequency: { number }): number
    local min, max = movementFrequency[1], movementFrequency[2]
    return os.clock() + min + (max - min) * math.random()
end

local function isPositionInControl(position: number, reelPosition: number, controlSize: number): boolean
    local controlSize = controlSize + 0.01
    local min, max = reelPosition - controlSize / 2, reelPosition + controlSize / 2
    return position >= min and position <= max
end

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            -- States
            local fishingStates = scope:FishingProcessor()
            local fishingRodStates =
                scope:AssetDataProcessor({ AssetType = "FishingRod", ID = fishingStates.EquippedRodID })
            local fishingRodStats = {
                Control = scope:TKeyOf(fishingRodStates.Info, { "Control" }, 1),
                ControlZoneSize = scope:TKeyOf(fishingRodStates.Info, { "ControlZoneSize" }, 0.30),
                LureSpeed = scope:TKeyOf(fishingRodStates.Info, { "LureSpeed" }, { 5, 12 })
            }
            local inputStates = scope:InputBindingProcessor("FishInput")

            local gameStates = {
                IsVictory = scope:Value(),
                FishPosition = scope:Value(),
                ReelPosition = scope:Value(),
                ReelProgress = scope:Value()
            }

            local _osClock = scope:OsClock()
            local hasResult = scope:IsValid(gameStates.IsVictory, "boolean")

            local isFishInControl = scope:Computed(function(use)
                local controlZoneSize = use(fishingRodStats.ControlZoneSize) or 0
                local fishPosition = use(gameStates.FishPosition) or 0
                local reelPosition = use(gameStates.ReelPosition) or 0
                return isPositionInControl(fishPosition, reelPosition, controlZoneSize)
            end)

            -- Sounds
            local useLoopSFX = scope:PlaySound("FishingRodUseLoop", nil, true)
            Actions.SetMusic("Music", "FishingReelMusic")
            table.insert(scope, Actions.ResetMusic)

            local function playBounceSFX()
                scope:PlaySound("FishingRodBounce", 0.1)
            end

            -- Styling
            local intro = scope:Intro(12)
            local outro = scope:Intro(24, nil, GAME_PARAMS.EndDelay, hasResult)
            local alpha = scope:Lerp(intro, 0, outro)
            local gradient = Colors.Gradients.Fishing
            local transparency = scope:Lerp(1, 0, alpha)
            local semiTransparency = scope:Lerp(1, 0.25, alpha)

            -- Game Thread
            local isPressed = false
            local fishVelocity, fishPosition = 0, 0.5
            local reelVelocity, reelPosition = 0, 0.5
            local reelProgress = GAME_PARAMS.StartProgress
            local startAlpha = 0

            local movementFrequency = props.MovementFrequency
            local speedProfile = props.SpeedProfile
            local trackingProfile = props.TrackingProfile

            local nextMovement = os.clock() + 0.5
            local random = Random.new()

            table.insert(
                scope,
                RunService.RenderStepped:Connect(function(dt: number)
                    if peek(gameStates.IsVictory) ~= nil then
                        return
                    end

                    local now = os.clock()

                    -- Reel Position
                    local controlZoneSize = peek(fishingRodStats.ControlZoneSize) or 0
                    local control = peek(fishingRodStats.Control) or 0

                    local minPosition = controlZoneSize / 2
                    local maxPosition = 1 - minPosition
                    local reelControl = control * GAME_PARAMS.ReelControl
                    local reelDrop = startAlpha * reelControl
                    startAlpha = math.clamp(startAlpha + dt / GAME_PARAMS.IntroEaseTime, 0, 1)

                    local reelAcceleration
                    if isPressed then
                        reelAcceleration = reelControl
                    else
                        reelAcceleration = -reelDrop
                    end
                    reelVelocity = math.clamp(
                        reelVelocity + reelAcceleration * dt,
                        GAME_PARAMS.MinReelVelocity,
                        GAME_PARAMS.MaxReelVelocity
                    )

                    reelPosition = math.clamp(reelPosition + reelVelocity * dt, minPosition, maxPosition)
                    gameStates.ReelPosition:set(reelPosition)

                    if reelPosition == minPosition or reelPosition == maxPosition then
                        if math.abs(reelVelocity) >= GAME_PARAMS.BounceSFXThreshold then
                            Utils.debounceCall(0.01, false, playBounceSFX)
                        end

                        reelVelocity *= -GAME_PARAMS.BounceStrength * (0.5 + (1 - control) / 2)
                    end

                    -- Fish Position
                    local movementFrequency = peek(movementFrequency)
                    local speedProfile = peek(speedProfile)

                    if now >= nextMovement then
                        local sign
                        if fishPosition == 0 then
                            sign = 1
                        elseif fishPosition == 1 then
                            sign = -1
                        else
                            sign = math.sign(random:NextNumber() - 0.5)
                        end

                        fishVelocity = sign * random:NextNumber(0.5, 1) * GAME_PARAMS.BaseFishVelocity * speedProfile
                        nextMovement = getNextMovementTime(movementFrequency)
                    end

                    fishPosition = math.clamp(fishPosition + fishVelocity * dt, 0, 1)
                    fishVelocity /= 1 + dt
                    gameStates.FishPosition:set(fishPosition)

                    -- Reel Progress
                    local trackingProfile = peek(trackingProfile)
                    local progressVelocity

                    if isPositionInControl(fishPosition, reelPosition, controlZoneSize) then
                        progressVelocity = GAME_PARAMS.InControlVelocity * trackingProfile[1]
                    else
                        progressVelocity = -GAME_PARAMS.OutControlVelocity * trackingProfile[2]
                    end

                    reelProgress = math.clamp(reelProgress + progressVelocity * startAlpha * dt, 0, 1)
                    gameStates.ReelProgress:set(reelProgress)

                    -- Game Result
                    if reelProgress == 0 then
                        gameStates.IsVictory:set(false)
                    elseif reelProgress == 1 then
                        gameStates.IsVictory:set(true)
                    end
                end)
            )

            if RunService:IsRunning() then
                scope:BindInput("FishInput", function(isPressing: boolean)
                    isPressed = isPressing
                end)
            else
                table.insert(
                    scope,
                    game.UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
                        if gameProcessedEvent or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                            return
                        end
                        isPressed = true
                    end)
                )
                table.insert(
                    scope,
                    game.UserInputService.InputEnded:Connect(function(input: InputObject, gameProcessedEvent: boolean)
                        if gameProcessedEvent or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                            return
                        end
                        isPressed = false
                    end)
                )
            end

            scope:Observer(hasResult):onChange(function()
                useLoopSFX:Destroy()
                props.OnResult(peek(gameStates.IsVictory))

                table.insert(
                    scope,
                    task.delay(GAME_PARAMS.EndDelay + 0.25, function()
                        promptScope:doCleanup()
                    end)
                )
            end)

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 12),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = scope:InsetPadding("Top", UDim.new(0, 64), true),
                            PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 64), true),
                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 48), true),
                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 48), true)
                        },
                        scope:ThemedBlock({
                            Theme = "Color",
                            BackgroundColor3 = Colors.WaterShadow,
                            BackgroundTransparency = semiTransparency,
                            Visible = scope:Not(hasResult),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use)
                                        local keyDisplayName = use(inputStates.KeyDisplayName)
                                        return `Hold {keyDisplayName} to keep bar on fish!`
                                    end),
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    TextColor3 = Colors.WaterWhite,
                                    StrokeColor = Colors.WaterShadow,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        }),
                        Bar = scope:ThemedBlock({
                            Size = scope:Lerp(UDim2.fromScale(0.25, 0), UDim2.fromScale(0.5, 0), alpha),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 8),

                            Theme = "Water",
                            BackgroundTransparency = semiTransparency,
                            StrokeTransparency = semiTransparency,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8),
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingRight = UDim.new(0, 8)
                                },
                                scope:ThemedBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Theme = "DarkWater",
                                    BackgroundTransparency = transparency,
                                    StrokeTransparency = transparency,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 2),
                                            PaddingBottom = UDim.new(0, 2),
                                            PaddingLeft = UDim.new(0, 2),
                                            PaddingRight = UDim.new(0, 2)
                                        },
                                        scope:ThemedBlock({
                                            Size = scope:Computed(function(use)
                                                local reelProgress = use(gameStates.ReelProgress) or 0.5
                                                return UDim2.new(reelProgress, 0, 0, 4)
                                            end),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Theme = "Water",
                                            BackgroundColor3 = Colors.White,
                                            StrokeColor = Colors.White,
                                            BackgroundTransparency = transparency,
                                            StrokeTransparency = transparency
                                        })
                                    }
                                }),
                                scope:ThemedBlock({
                                    Size = UDim2.new(1, 0, 0, 24),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Theme = "DarkWater",
                                    BackgroundTransparency = transparency,
                                    StrokeTransparency = transparency,

                                    Overlay = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 2),
                                            PaddingBottom = UDim.new(0, 2),
                                            PaddingLeft = UDim.new(0, 2),
                                            PaddingRight = UDim.new(0, 2)
                                        },
                                        scope:ThemedBlock({
                                            Size = scope:Computed(function(use)
                                                local controlSize = use(fishingRodStats.ControlZoneSize) or 0.5
                                                return UDim2.fromScale(controlSize, 1)
                                            end),
                                            AutomaticSize = Enum.AutomaticSize.None,
                                            Position = scope:Computed(function(use)
                                                local reelPosition = use(gameStates.ReelPosition) or 0.5
                                                return UDim2.fromScale(reelPosition, 0)
                                            end),
                                            AnchorPoint = Vector2.new(0.5, 0),
                                            Theme = "Water",
                                            BackgroundColor3 = Colors.WaterPrimary,
                                            StrokeColor = Colors.WaterWhite,
                                            BackgroundTransparency = transparency,
                                            StrokeTransparency = transparency
                                        }),

                                        Fish = scope:Icon_26px({
                                            Size = scope:Switch(isFishInControl)({
                                                Default = UDim2.fromOffset(26, 26),
                                                [true] = UDim2.fromOffset(32, 32)
                                            }),
                                            Position = scope:Computed(function(use)
                                                local fishPosition = use(gameStates.FishPosition) or 0.5
                                                return UDim2.fromScale(fishPosition, 0.5)
                                            end),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Icon = Images.Icons_26px.Fish,
                                            ImageGradient = scope:Switch(isFishInControl)({
                                                Default = Colors.Gradients.SummerWhite,
                                                [true] = Colors.Gradients.SolidWhite
                                            }),
                                            ImageTransparency = transparency,
                                            ZIndex = 10,

                                            [Children] = {
                                                VictoryEffect = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(gameStates.IsVictory) ~= true then
                                                        return
                                                    end

                                                    local scale = scope:Spring(scope:Value(1), 12)
                                                    scale:addVelocity(80)

                                                    return {
                                                        scope:New "UIScale" {
                                                            Scale = scale
                                                        },
                                                        scope:Burst({
                                                            Size = UDim2.fromOffset(320, 320),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            Gradient = Utils.overlay(gradient),
                                                            Count = 8,
                                                            Lifetime = 2,
                                                            ZIndex = 10
                                                        }),
                                                        scope:SparkleRing({
                                                            Size = UDim2.fromOffset(80, 80),
                                                            Position = UDim2.fromScale(0.5, 0.5),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            Gradient = Utils.overlay(gradient),
                                                            GradientRotation = 45,
                                                            ImageTransparency = 0.25,
                                                            ZIndex = 100
                                                        })
                                                    }
                                                end)
                                            }
                                        })
                                    }
                                })
                            },
                            Styling = {
                                VictoryEffect = scope:Computed(function(use, scope: typeof(scope))
                                    if use(gameStates.IsVictory) ~= true then
                                        return
                                    end

                                    return {
                                        scope:ShineSwipe({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundTransparency = 0,
                                            Gradient = Utils.overlay(gradient),
                                            Lifetime = 1.5,
                                            Rotation = 0,
                                            CornerRadius = Constants.CornerRadius.Block,
                                            ZIndex = 100
                                        })
                                    }
                                end)
                            },
                            Overlay = {
                                ResultText = scope:Computed(function(use, scope: typeof(scope))
                                    local isVictory = use(gameStates.IsVictory)
                                    if isVictory == nil then
                                        return
                                    end

                                    local intro = scope:Intro(4)

                                    return scope:BouncingTextLabel({
                                        Position = UDim2.new(0.5, 0, 0, -8),
                                        AnchorPoint = Vector2.new(0.5, 1),

                                        Text = scope:Switch(isVictory)({
                                            [true] = "CAUGHT!",
                                            [false] = "LOST!"
                                        }),
                                        TextSize = 36,
                                        TextGradient = scope:Switch(isVictory)({
                                            [true] = Colors.Gradients.BrightYellow,
                                            [false] = Colors.Gradients.LightGrey
                                        }),
                                        TextTransparency = transparency,
                                        StrokeTransparency = transparency,
                                        BounceHeight = scope:Lerp(64, 12, intro)
                                    })
                                end)
                            },
                            [Children] = {
                                ResultScale = scope:Computed(function(use, scope: typeof(scope))
                                    local isVictory = use(gameStates.IsVictory)
                                    if isVictory == nil then
                                        return
                                    end

                                    local scale = scope:Spring(scope:Value(1), 8)
                                    scale:addVelocity(5)

                                    return scope:New "UIScale" {
                                        Scale = scale
                                    }
                                end)
                            }
                        })
                    },
                    Styling = {
                        scope:Image({
                            Size = UDim2.fromScale(1, 1),
                            Image = Images.VignetteOverlay,
                            ImageColor3 = Colors.Black,
                            ImageTransparency = scope:Lerp(1, 0, alpha),
                            ScaleType = Enum.ScaleType.Stretch
                        })
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill,
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        },
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    }
                })
            })
        end
    }))
    return promptScope
end
