local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Tag = Fusion.Tag
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local PlayerPreview = require(script.PlayerPreview)
local ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel)
local Components = {
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    LockCamera = require(Package.Components.Camera.LockCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    KeybindLabel = require(Package.Components.Labels.KeybindLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    AssetHeader = require(Package.Components.Prompts.ViewAsset.Header),
    GreenScreenLighting = require(Package.Components.Prompts.ViewAsset.GreenScreenLighting),
    UnitViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Unit),
    AssetViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Asset),
    EmoteViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Emote),
    MountViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Mount),
    EnemyViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Enemy),
    PortalViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Portal),
    PayloadViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Payload),
    EquipmentViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Equipment),
    AccessoryViewportDisplay = require(Package.Components.Base.ViewportGui.ViewportModel.Accessory)
}
local DisplayConstructors = {
    Unit = Components.UnitViewportDisplay,
    Skin = Components.UnitViewportDisplay,
    Emote = Components.EmoteViewportDisplay,
    Mount = Components.MountViewportDisplay,
    Enemy = Components.EnemyViewportDisplay,
    Portal = Components.PortalViewportDisplay,
    Payload = Components.PayloadViewportDisplay,
    Equipment = Components.EquipmentViewportDisplay,
    Accessory = Components.AccessoryViewportDisplay,
    Default = Components.AssetViewportDisplay
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?,
    RarityAura: Fusion.UsedAs<boolean>?,
    TraitAura: Fusion.UsedAs<boolean>?,
    AssetAura: Fusion.UsedAs<boolean>?,
    Interface: Fusion.UsedAs<boolean>?,
    Settings: Fusion.UsedAs<boolean>?,
    GreenScreen: Fusion.UsedAs<boolean>?,
    Transformation: Fusion.UsedAs<string>?,

    Intro: Fusion.UsedAs<number>?,
    GreenScreenColor: Fusion.UsedAs<Color3>?,
    InstantClose: Fusion.UsedAs<boolean>?,
    EffectPauseTime: Fusion.UsedAs<number>?,
    Brightness: Fusion.UsedAs<number>?,
    PlayerPreview: Fusion.UsedAs<boolean>?,
    PlayerDummy: Fusion.UsedAs<boolean>?,
    CosmeticPreview: Fusion.UsedAs<boolean>?,
    PlayerModel: Fusion.UsedAs<PlayerPreview.Mode>?
}
local DefaultProperties: Properties = {
    RarityAura = true,
    TraitAura = true,
    AssetAura = true,
    Interface = true,
    Settings = false,
    GreenScreen = false,
    GreenScreenColor = Color3.new(0, 1, 0),
    EffectPauseTime = 0,
    Brightness = 1
}
local PlayerModelParameter = {
    Parameter = "PlayerModel",
    DisplayName = "Player Model",
    InputType = "Dropdown",
    Options = { "Dummy", "Avatar" },
    DisplayNames = {
        Dummy = "Blank Dummy",
        Avatar = "Own Avatar"
    }
}
local Parameters = {
    RotationSpeed = math.pi * 1,
    InitialRotation = math.pi / 2,
    Offset = Vector3.zero,
    ScrollSpeed = 1.5,
    Distance = 5.5,
    Scale = 0.1,
    IntroScale = 0.005
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        HideUI = true,
        SinkInput = false,
        StackOrder = -1,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local props = Utils.merge(DefaultProperties, props)

            -- States
            local modelState = scope:Value()
            local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
            local currentCamera = workspace.CurrentCamera
            local traitAuraSetting = scope:KeyOf(Dependencies.PlayerData, "Settings", "TraitAuraEnabled")
            local unitAuraSetting = scope:KeyOf(Dependencies.PlayerData, "Settings", "UnitAuraEnabled")

            local controlStates = {
                RarityAura = scope:Value(peek(props.RarityAura)),
                TraitAura = scope:Value(peek(props.TraitAura) and peek(traitAuraSetting) ~= false),
                AssetAura = scope:Value(peek(props.AssetAura) and peek(unitAuraSetting) ~= false),
                Interface = scope:Value(peek(props.Interface)),
                Settings = scope:Value(peek(props.Settings)),
                GreenScreen = scope:Value(peek(props.GreenScreen)),
                GreenScreenColor = scope:Value(peek(props.GreenScreenColor)),
                GreenScreenBrightness = scope:Value(peek(props.Brightness)),
                DepthOfField = scope:Value(true),
                FieldOfView = scope:Value(0),
                X = scope:Value(0),
                Y = scope:Value(0),
                Z = scope:Value(0),
                Rotation = scope:Value(0),
                Upgrade = scope:Value(0),
                PlayerDummy = scope:Value(peek(props.PlayerDummy) == true),
                CosmeticPreview = scope:Value(peek(props.CosmeticPreview) == true),
                PlayerModel = scope:Value(peek(props.PlayerModel) or "Dummy"),

                HasTraitAura = scope:IsValid(scope:ChildOf(modelState, "TraitAura")),
                RotateLeft = scope:InputState("DisplayUnitRotateLeft"),
                RotateRight = scope:InputState("DisplayUnitRotateRight")
            }
            local rotationSpring = scope:Spring(controlStates.Rotation, 25)
            local displayConstructor = scope:Computed(function(use)
                local assetType = use(assetStates.Type)
                if (assetType == "Unit" or assetType == "Skin") and use(controlStates.CosmeticPreview) then
                    return PlayerPreview.CosmeticDisplay
                end
                return DisplayConstructors[assetType] or DisplayConstructors.Default
            end)
            local previewCharacter = if peek(props.PlayerPreview)
                then PlayerPreview.Character(scope, controlStates.PlayerModel)
                else nil

            -- Depth of field blurs translucent parts away, so showing the player dummy
            -- turns it off
            scope:Observer(controlStates.PlayerDummy):onBind(function()
                if peek(controlStates.PlayerDummy) then
                    controlStates.DepthOfField:set(false)
                end
            end)

            local isDestroying = scope:Value(false)
            local isScreenDimDisabled = scope:GetState("ScreenDimDisabled")
            local toggledBillboards = Actions.ToggleBillboards(false)

            isScreenDimDisabled:set(true)
            scope:DisableDepthOfField()
            scope:LockCamera()

            scope:New "DepthOfFieldEffect" {
                Enabled = controlStates.DepthOfField,
                InFocusRadius = 2.5,
                Parent = currentCamera,
                [Tag("Whitelisted")] = true
            }

            table.insert(scope, Actions.ToggleControls(false))
            table.insert(scope, function()
                isScreenDimDisabled:set(false)
                Actions.ToggleBillboards(true, toggledBillboards)
            end)

            local hasCutscene = scope:Computed(function(use)
                local assetName = use(assetStates.Asset)
                local assetId = use(assetStates.ID)
                if not assetName or not assetId then
                    return
                end

                local cutsceneId = Dependencies.Information.Evolutions:GetObtainmentCutsceneID(assetName)
                return cutsceneId ~= nil
            end)

            -- Styling
            local intro = props.Intro or scope:Intro(10, 0.6)
            local rotationIntro = props.Intro or scope:Intro(8, 0.75)
            local outro = scope:Intro(25, nil, nil, isDestroying)
            local alpha = scope:Lerp(0, scope:Lerp(1, 0, outro), intro)
            local deviceScale = scope:DeviceScale()
            local displaySize = scope:DisplaySize()

            scope:PlaySound("ShowReward", 0.1)

            -- Functions
            local rotationConnection

            local function updateRotation()
                local shouldRotate = peek(controlStates.RotateLeft) or peek(controlStates.RotateRight)

                if shouldRotate and not rotationConnection then
                    rotationConnection = RunService.Heartbeat:Connect(function(deltaTime: number)
                        local currentRotation = peek(controlStates.Rotation)
                        local alpha = 0

                        if peek(controlStates.RotateLeft) then
                            alpha -= 1
                        end
                        if peek(controlStates.RotateRight) then
                            alpha += 1
                        end

                        local newRotation = math.clamp(currentRotation + alpha * deltaTime, -1, 1)
                        local newRotation = Utils.roundNumber(newRotation, 2)
                        controlStates.Rotation:set(newRotation)
                    end)
                elseif not shouldRotate and rotationConnection then
                    rotationConnection:Disconnect()
                    rotationConnection = nil
                end
            end
            scope:Observer(controlStates.RotateLeft):onChange(updateRotation)
            scope:Observer(controlStates.RotateRight):onChange(updateRotation)

            table.insert(scope, function()
                if rotationConnection then
                    rotationConnection:Disconnect()
                    rotationConnection = nil
                end
            end)

            scope:BindInputEnded("DisplayUnitSettings", function()
                controlStates.Settings:set(not peek(controlStates.Settings))
            end)
            scope:BindAction("ViewObtainmentCutscene", function()
                Actions.RequestViewObtainmentCutscene(peek(assetStates.ID))
                promptScope:doCleanup()
            end)

            scope:Observer(controlStates.FieldOfView):onChange(function()
                local zoom = peek(controlStates.FieldOfView) or 0
                currentCamera.FieldOfView = math.lerp(70, 100, -zoom)
            end)

            -- Whitelist Inputs
            table.insert(
                scope,
                Actions.WhitelistInputs({ "DisplayUnitRotateLeft", "DisplayUnitSettings", "DisplayUnitRotateRight" })
            )

            scope:Observer(isDestroying):onChange(function()
                task.delay(0.1, function()
                    promptScope:doCleanup()
                end)
            end)

            -- Background
            scope:ViewportGui({
                Transparency = scope:Switch(controlStates.GreenScreen)({
                    [false] = 1,
                    [true] = 0
                }),
                Brightness = controlStates.GreenScreenBrightness,
                Distance = 3,

                [Children] = {
                    Dim = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.DarkerGray,
                        BackgroundTransparency = scope:Lerp(0, scope:Lerp(0.35, 1, outro), intro)
                    },
                    GreenScreen = scope:Computed(function(use, scope: typeof(scope))
                        if use(controlStates.GreenScreen) then
                            scope:GreenScreenLighting()

                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = controlStates.GreenScreenColor,
                                BackgroundTransparency = 0
                            }
                        end
                    end)
                }
            })

            return {
                scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ZIndex = -100,

                    [OnEvent("InputChanged")] = function(changedInput: InputObject)
                        if changedInput.UserInputType == Enum.UserInputType.MouseWheel then
                            local zoom = peek(controlStates.Z)
                            local delta = changedInput.Position.Z
                            local offset = delta * -1
                            controlStates.Z:set(Utils.roundNumber(math.clamp(zoom + offset, -10, 10), 2))
                        end
                    end,
                    [OnEvent("Activated")] = function()
                        if peek(props.InstantClose) then
                            promptScope:doCleanup()
                        elseif not peek(controlStates.Interface) then
                            controlStates.Interface:set(true)
                        else
                            isDestroying:set(true)
                        end
                    end,

                    [Children] = {
                        scope:New "UIListLayout" {},
                        scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 24),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = scope:Switch(assetStates.Type)({
                                        Default = UDim.new(0, 48),
                                        Unit = UDim.new(0, 32)
                                    }),
                                    PaddingBottom = UDim.new(0, 48)
                                },
                                UpgradeBar = scope:Computed(function(use, scope: typeof(scope))
                                    if use(assetStates.Type) == "Unit" then
                                        local unitStates = scope:UnitProcessor({
                                            AssetStates = assetStates,
                                            Upgrade = controlStates.Upgrade
                                        })

                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Visible = controlStates.Interface,
                                            LayoutOrder = -10,

                                            [Children] = {
                                                scope:New "UIPadding" {
                                                    PaddingTop = scope:Lerp(UDim.new(0, 128), UDim.new(), alpha)
                                                },
                                                scope:StyledBlock({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    Padding = UDim.new(0, 16),

                                                    Content = {
                                                        scope:New "UIPadding" {
                                                            PaddingLeft = UDim.new(0, 8),
                                                            PaddingRight = UDim.new(0, 8),
                                                            PaddingTop = UDim.new(0, 8),
                                                            PaddingBottom = UDim.new(0, 8)
                                                        },
                                                        scope:UpgradeBar({
                                                            Size = UDim2.fromOffset(640, 24),
                                                            AutomaticSize = Enum.AutomaticSize.None,
                                                            UnitStates = unitStates,
                                                            IncludePlacement = true,
                                                            OnUpgrade = function(selected: number)
                                                                controlStates.Upgrade:set(selected)
                                                            end,

                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 1)
                                                        })
                                                    },
                                                    Styling = {
                                                        scope:New "Frame" {
                                                            Size = UDim2.fromScale(1, 1),
                                                            BackgroundTransparency = 0,
                                                            BackgroundColor3 = Colors.Black,

                                                            [Children] = scope:New "UICorner" {
                                                                CornerRadius = Constants.CornerRadius.Tooltip
                                                            }
                                                        }
                                                    }
                                                })
                                            }
                                        })
                                    end
                                end),
                                Header = scope:AssetHeader({
                                    AssetStates = assetStates,
                                    Intro = alpha,
                                    Visible = controlStates.Interface,
                                    LayoutOrder = 10
                                }),
                                Content = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    LayoutOrder = 50,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Footer = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Visible = scope:And(controlStates.Interface, scope:Not(controlStates.Settings)),
                                    LayoutOrder = 60,

                                    [Children] = {
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = "(Click anywhere to close)",
                                            TextSize = 24,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                            LayoutOrder = 10
                                        })
                                    }
                                }),
                                Keybinds = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 16),
                                    Visible = controlStates.Interface,
                                    LayoutOrder = 100,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = scope:Switch(displaySize)({
                                                Default = 0.9,
                                                [Enum.DisplaySize.Small] = 1.1
                                            })
                                        },
                                        scope:ForPairs({
                                            "DisplayUnitRotateLeft",
                                            "DisplayUnitSettings",
                                            "DisplayUnitRotateRight"
                                        }, function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            input: string
                                        )
                                            return index,
                                                scope:KeybindLabel({
                                                    Input = input,
                                                    LayoutOrder = index
                                                })
                                        end)
                                    }
                                })
                            },
                            Styling = {
                                ViewportModel = scope:Computed(function(use, scope: typeof(scope))
                                    local constructor = use(displayConstructor)
                                    local hasPlayerDummy = use(controlStates.PlayerDummy)
                                    if constructor then
                                        local props = Utils.merge(props, assetStates)
                                        local success, result = pcall(
                                            constructor,
                                            scope,
                                            Utils.merge(
                                                props,
                                                {
                                                    Size = scope:Lerp(
                                                        UDim2.fromOffset(0, 0),
                                                        UDim2.fromOffset(600, 600),
                                                        rotationIntro
                                                    ),
                                                    Position = UDim2.fromScale(0.5, 0.55),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    ModelOutput = modelState,
                                                    Offset = scope:Computed(function(use, scope: typeof(scope))
                                                        local alpha = use(alpha)
                                                        local intro = use(rotationIntro)
                                                        local rotation = use(rotationSpring) * 3.14
                                                        local rotationIntro = (1 - intro) * Parameters.InitialRotation
                                                        local rotationCFrame =
                                                            CFrame.fromOrientation(0, rotation + rotationIntro, 0)
                                                        local x = use(controlStates.X)
                                                        local y = use(controlStates.Y)
                                                        local z = use(controlStates.Z)
                                                        local positionOffset = CFrame.new(
                                                            -x * Parameters.Scale,
                                                            y * Parameters.Scale,
                                                            z * Parameters.Scale
                                                        )
                                                        return positionOffset
                                                            * CFrame.new(0, Parameters.Scale / 2 * alpha, 0)
                                                            * rotationCFrame
                                                    end),
                                                    Scale = scope:Lerp(Parameters.IntroScale, Parameters.Scale, alpha),
                                                    MaxScale = Parameters.Scale,
                                                    Distance = Parameters.Distance,
                                                    TraitAuraEnabled = controlStates.TraitAura,
                                                    RarityAuraEnabled = controlStates.RarityAura,
                                                    AssetAuraEnabled = controlStates.AssetAura,
                                                    PreviewCharacter = previewCharacter,

                                                    OnModelCreated = function(scope: Fusion.Scope, model: Model)
                                                        if hasPlayerDummy then
                                                            PlayerPreview.AttachDummy(
                                                                scope,
                                                                model,
                                                                peek(assetStates.Type),
                                                                peek(assetStates.Asset)
                                                            )
                                                        end

                                                        local effectPauseTime = peek(props.EffectPauseTime) or 0
                                                        local animationSpeed = peek(props.AnimationSpeed) or 1

                                                        if effectPauseTime > 0 then
                                                            table.insert(
                                                                scope,
                                                                task.delay(effectPauseTime, function()
                                                                    for _, particleEmitter: ParticleEmitter in
                                                                        model:QueryDescendants("ParticleEmitter")
                                                                    do
                                                                        particleEmitter.TimeScale = 0
                                                                    end
                                                                    for _, beam: Beam in model:QueryDescendants("Beam") do
                                                                        beam.TextureSpeed = 0
                                                                    end
                                                                end)
                                                            )
                                                        end
                                                        if animationSpeed ~= 1 then
                                                            local delayTime = if animationSpeed == 0
                                                                then effectPauseTime
                                                                else 0

                                                            table.insert(
                                                                scope,
                                                                task.delay(delayTime, function()
                                                                    for _, tagged in
                                                                        model:QueryDescendants(
                                                                            ".RotateWeld, .RotatePart, .RotateModel"
                                                                        )
                                                                    do
                                                                        local initialSpeed = tagged:GetAttribute(
                                                                            "RotationSpeed"
                                                                        ) or 20

                                                                        scope:Observer(props.AnimationSpeed):onBind(
                                                                            function()
                                                                                local animationSpeed = peek(
                                                                                    props.AnimationSpeed
                                                                                ) or 1
                                                                                tagged:SetAttribute(
                                                                                    "RotationSpeed",
                                                                                    initialSpeed * animationSpeed
                                                                                )
                                                                            end
                                                                        )
                                                                    end
                                                                end)
                                                            )
                                                        end
                                                    end
                                                } :: ViewportModel.Properties
                                            )
                                        )
                                        if not success then
                                            warn(result)
                                            return
                                        end
                                        return result
                                    end
                                end),

                                Overlay = scope:AssetTooltip({
                                    Position = scope:Lerp(
                                        UDim2.new(1.25, 0, 0.5, 0),
                                        UDim2.new(1, -80, 0.5, 0),
                                        rotationIntro
                                    ),
                                    AnchorPoint = Vector2.new(1, 0.5),
                                    AssetStates = assetStates,
                                    Upgrade = controlStates.Upgrade,
                                    HidePreview = true,
                                    Visible = controlStates.Interface,
                                    TooltipAlignment = Enum.HorizontalAlignment.Left,
                                    UIScale = 1
                                })
                            },
                            Overlay = {
                                Settings = scope:Computed(function(use, scope: typeof(scope))
                                    if use(controlStates.Settings) then
                                        local intro = scope:Intro(12)
                                        local parameters = scope:Computed(function(use)
                                            local output = {
                                                {
                                                    Parameter = "RarityAura",
                                                    DisplayName = "Rarity Aura",
                                                    InputType = "Toggle"
                                                },
                                                {
                                                    Parameter = "AssetAura",
                                                    DisplayName = "Base Aura",
                                                    InputType = "Toggle"
                                                },
                                                {
                                                    Parameter = "TraitAura",
                                                    DisplayName = "Trait Aura",
                                                    InputType = "Toggle"
                                                },
                                                {
                                                    Parameter = "Interface",
                                                    InputType = "Toggle"
                                                },
                                                {
                                                    Parameter = "DepthOfField",
                                                    DisplayName = "Depth of Field",
                                                    InputType = "Toggle"
                                                },
                                                {
                                                    Parameter = "Rotation",
                                                    InputType = "Slider",
                                                    Min = -1,
                                                    Max = 1,
                                                    Step = 0.01,
                                                    DragUpdates = true
                                                },
                                                {
                                                    Parameter = "X",
                                                    DisplayName = "Horizontal Offset",
                                                    InputType = "Slider",
                                                    Min = -10,
                                                    Max = 10,
                                                    Step = 0.1,
                                                    DragUpdates = true
                                                },
                                                {
                                                    Parameter = "Y",
                                                    DisplayName = "Vertical Offset",
                                                    InputType = "Slider",
                                                    Min = -10,
                                                    Max = 10,
                                                    Step = 0.1,
                                                    DragUpdates = true
                                                },
                                                {
                                                    Parameter = "Z",
                                                    DisplayName = "Zoom",
                                                    InputType = "Slider",
                                                    Min = -10,
                                                    Max = 10,
                                                    Step = 0.1,
                                                    DragUpdates = true
                                                },
                                                {
                                                    Parameter = "FieldOfView",
                                                    DisplayName = "Field of View",
                                                    InputType = "Slider",
                                                    Min = -1,
                                                    Max = 1,
                                                    Step = 0.01,
                                                    DragUpdates = true
                                                },
                                                {
                                                    Parameter = "GreenScreen",
                                                    DisplayName = "Green Screen",
                                                    InputType = "Toggle"
                                                }
                                            }
                                            if use(props.PlayerPreview) then
                                                local assetType = use(assetStates.Type)
                                                if assetType == "Accessory" or assetType == "Mount" then
                                                    table.insert(output, 1, {
                                                        Parameter = "PlayerDummy",
                                                        DisplayName = "Player Dummy",
                                                        InputType = "Toggle"
                                                    })
                                                elseif assetType == "Emote" then
                                                    table.insert(output, 1, PlayerModelParameter)
                                                elseif assetType == "Unit" or assetType == "Skin" then
                                                    table.insert(output, 1, {
                                                        Parameter = "CosmeticPreview",
                                                        DisplayName = "View On Player",
                                                        InputType = "Toggle"
                                                    })
                                                    if use(controlStates.CosmeticPreview) then
                                                        table.insert(output, 2, PlayerModelParameter)
                                                    end
                                                end
                                            end
                                            if use(hasCutscene) then
                                                table.insert(output, 1, {
                                                    Parameter = "ViewCutscene",
                                                    DisplayName = "View Cutscene",
                                                    InputType = "Action",
                                                    Action = "ViewObtainmentCutscene",
                                                    Gradient = Colors.Gradients.Blue,
                                                    Icon = Images.Icons_26px.Eye
                                                })
                                            end
                                            if use(controlStates.GreenScreen) then
                                                Utils.Table.MutExtend(output, {
                                                    {
                                                        Parameter = "GreenScreenColor",
                                                        DisplayName = "Green Screen Color",
                                                        InputType = "Color"
                                                    },
                                                    {
                                                        Parameter = "GreenScreenBrightness",
                                                        DisplayName = "Green Screen Brightness",
                                                        InputType = "Slider",
                                                        Min = 0,
                                                        Max = 3,
                                                        Step = 0.1,
                                                        DragUpdates = true
                                                    }
                                                })
                                            end
                                            return output
                                        end)

                                        return {
                                            scope:New "UIPadding" {
                                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 32), true),
                                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 32), true),
                                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 32), true)
                                            },
                                            scope:Block({
                                                -- Size = UDim2.new(0, 400, 1, 0),
                                                Size = scope:Switch(displaySize)({
                                                    Default = UDim2.new(0, 400, 1, 0),
                                                    [Enum.DisplaySize.Small] = UDim2.new(0, 400, 0, 600)
                                                }),

                                                AutomaticSize = Enum.AutomaticSize.None,
                                                Position = scope:Lerp(
                                                    UDim2.new(0, -480, 0.5, 0),
                                                    UDim2.new(0, 0, 0.5, 0),
                                                    intro
                                                ),
                                                AnchorPoint = Vector2.new(0, 0.5),
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 16),
                                                Visible = controlStates.Interface,
                                                LayoutOrder = 80,

                                                [Children] = {
                                                    scope:ParameterInputs({
                                                        Parameters = parameters,
                                                        Output = controlStates,
                                                        Gradient = assetStates.Gradient,
                                                        LayoutOrder = 20,

                                                        OnParameterChanged = function(parameter: string, newValue: any)
                                                            controlStates[parameter]:set(newValue)
                                                        end,

                                                        [Children] = scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    })
                                                }
                                            })
                                        }
                                    end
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
            }
        end
    })

    return promptScope
end
