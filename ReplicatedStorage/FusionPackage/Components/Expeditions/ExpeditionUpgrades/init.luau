local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    UpgradeTree = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeTree),
    Background = require(Package.Components.Expeditions.ExpeditionUpgrades.Background),
    UpgradeTooltip = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeTooltip),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    OnClose: () -> (),
    [any]: any
}

local Parameters = {
    CornerRadius = UDim.new(0, 12),
    CanvasSize = Vector2.new(4800, 4800),
    DragPositionSpeed = 100,
    ClickPositionSpeed = 12,

    ScrollScaleSpeed = 45,
    ClickScaleSpeed = 12,
    IntroScaleSpeed = 5,

    MinScale = 0.4,
    MaxScale = 1.0,
    PixelsPerStud = 1000
}

local camera = workspace.CurrentCamera

local function screenDeltaToCanvasPixels(dp: Vector2, cam: Camera, zoomScale: number?): Vector2
    zoomScale = zoomScale or 1

    local vp = cam.ViewportSize
    local aspect = vp.X / math.max(1, vp.Y)
    local vFov = math.rad(cam.FieldOfView)
    local hFov = 2 * math.atan(math.tan(vFov * 0.5) * aspect)

    local f_px = vp.X / (2 * math.tan(hFov * 0.5))
    local f_py = vp.Y / (2 * math.tan(vFov * 0.5))

    local studsPerPxX = 1 / f_px
    local studsPerPxY = 1 / f_py

    return Vector2.new(
        dp.X * (Parameters.PixelsPerStud * studsPerPxX) * zoomScale,
        dp.Y * (Parameters.PixelsPerStud * studsPerPxY) * zoomScale
    )
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedUpgradeStates = scope:GetState("SelectedExpeditionUpgradeStates")
    local _isUpgradeSelected = scope:IsValid(selectedUpgradeStates)

    -- Styling
    local intro = scope:Intro(5)
    local deviceScale = scope:DeviceScale(nil, 1.1)

    local scale = scope:Value(0.6)
    local scaleSpring = scope:Spring(scale, 45)
    local cameraOffset = scope:Value(Vector2.zero)
    local initialPinchScale
    local dragInputCount = 0

    -- Position Camera
    local oldType = camera.CameraType
    local oldCFrame = camera.CFrame
    local oldFoV = camera.FieldOfView
    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = (oldCFrame + Vector3.new(0, -50, 0)) * CFrame.fromOrientation(math.rad(-90), 0, 0)
    camera.FieldOfView = 30
    table.insert(scope, Actions.ToggleControls(false))

    local tween = TweenService:Create(camera, TweenInfo.new(1, Enum.EasingStyle.Exponential), {
        FieldOfView = 70
    })
    tween:Play()
    table.insert(scope, tween)

    table.insert(scope, function()
        camera.CameraType = oldType
        camera.CFrame = oldCFrame
        camera.FieldOfView = oldFoV
    end)

    scope:ViewportGui({
        LightInfluence = 0,
        ZOffset = -10,

        [Children] = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black
            },
            scope:Background({
                Gradient = Colors.Gradients.Blue,
                ZIndex = 100
            })
        }
    })

    -- Functions
    local function onResetTree()
        scope:ConfirmationPrompt({
            Title = "Reset Confirmation",
            Icon = Images.Icons_26px.Change,
            Text = "Are you sure you would like to reset your upgrades?",
            SubText = "All upgrade materials will be refunded!",
            DeclineText = "Reset Tree",
            DelayTime = 1,
            OnDecline = Actions.ExpeditionResetTree,
            OnCancel = function() end
        })
    end

    return scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = props.Parent,

        [OnEvent("InputBegan")] = function(beganInput: InputObject)
            if Utils.isValidDragInput(beganInput) then
                local scope = innerScope(scope)
                local lastPos = UserInputService:GetMouseLocation()

                dragInputCount += 1

                table.insert(
                    scope,
                    RunService.RenderStepped:Connect(function()
                        if dragInputCount > 1 then
                            return
                        end

                        local currentPos = UserInputService:GetMouseLocation()
                        local delta = currentPos - lastPos
                        lastPos = currentPos

                        local scale = peek(scale)
                        local deltaCanvas = screenDeltaToCanvasPixels(delta, workspace.CurrentCamera) * scale
                        cameraOffset:set(peek(cameraOffset) - deltaCanvas)
                    end)
                )
                table.insert(scope, function()
                    dragInputCount -= 1
                end)
                table.insert(
                    scope,
                    UserInputService.InputEnded:Connect(function(endInput: InputObject)
                        if Utils.isValidDragInput(endInput) then
                            scope:doCleanup()
                        end
                    end)
                )
            end
        end,
        [OnEvent("TouchPinch")] = function(_, offset, _, state)
            if state == Enum.UserInputState.Begin then
                initialPinchScale = peek(scale)
            elseif state == Enum.UserInputState.Change then
                scale:set(math.clamp(initialPinchScale + offset, Parameters.MinScale, Parameters.MaxScale))
            end
        end,
        [OnEvent("InputChanged")] = function(changedInput: InputObject)
            if changedInput.UserInputType == Enum.UserInputType.MouseWheel then
                local currentScale = peek(scale)
                local delta = changedInput.Position.Z
                local offset = delta * -0.1
                scale:set(math.clamp(currentScale + offset, Parameters.MinScale, Parameters.MaxScale))
            end
        end,

        [Children] = {
            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:StyledBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                Content = {
                    Header = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundTransparency = 1,
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 64), true),
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 64), true)
                            },
                            scope:MenuHeader({
                                Text = "Expedition Upgrades",
                                Gradient = Colors.Gradients.Blue
                            })
                        }
                    },
                    Footer = scope:ScreenFooter({
                        Actions = {
                            Close = {
                                Text = "Close",
                                ContentType = "LeftContent",

                                [OnEvent("Activated")] = props.OnClose
                            },
                            Reset = {
                                Text = "Reset Tree",
                                Gradient = Colors.Gradients.Red,
                                ContentType = "RightContent",

                                [OnEvent("Activated")] = onResetTree
                            }
                        },
                        Content = {
                            scope:CurrencyDisplay({
                                Size = UDim2.fromOffset(160, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Currency = "ExpeditionCoin",
                                BackgroundColor3 = Colors.DarkerGray
                            })
                        }
                    }),

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:UpgradeTree({
                                CameraOffset = cameraOffset,
                                Scale = scaleSpring,
                                Gradient = Colors.Gradients.Gold,

                                OnUpgradeActivated = function(upgrade: string)
                                    Actions.ExpeditionUnlockUpgrade(upgrade)
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            })
                        }
                    })
                },
                Overlay = {
                    IntroFade = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = intro,
                        BackgroundColor3 = Colors.Black,
                        ZIndex = 10000
                    },
                    SelectedUpgrade = scope:Computed(function(use, scope: typeof(scope))
                        local upgradeStates = use(selectedUpgradeStates)
                        if not upgradeStates then
                            return
                        end

                        local intro = scope:Intro(12)

                        return scope:BlackBlock({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Position = scope:Lerp(UDim2.new(1, 48, 0.5, 0), UDim2.new(1, -48, 0.5, 0), intro),
                            AnchorPoint = Vector2.new(1, 0.5),
                            Padding = UDim.new(0, 12),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:UpgradeTooltip({
                                    UpgradeStates = upgradeStates,
                                    DisableInputs = true,
                                    UIScale = 1
                                }),
                                Upgrade = scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 64),
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        if use(upgradeStates.IsMaxed) then
                                            return "Max Upgrade"
                                        end
                                        if not use(upgradeStates.IsUnlockable) then
                                            return "Upgrade Locked"
                                        end
                                        if use(upgradeStates.IsUnlocked) then
                                            return "Unlock Next Upgrade"
                                        end
                                        return `Unlock Upgrade`
                                    end),
                                    TextSize = 24,
                                    Gradient = Colors.Gradients.Green,
                                    Disabled = scope:Or(
                                        upgradeStates.IsMaxed,
                                        scope:Not(upgradeStates.IsUnlockable),
                                        scope:Not(upgradeStates.RequirementStates.HasSufficient)
                                    ),

                                    [OnEvent("Activated")] = function()
                                        Actions.ExpeditionUnlockUpgrade(peek(upgradeStates.NextUpgradeKey))
                                    end,

                                    [Children] = scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    }
                                })
                            }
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
        }
    }
end
