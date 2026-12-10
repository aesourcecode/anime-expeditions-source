local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

-- Model state a placed unit shows by hiding its tagged parts
-- (UnitSystem/Client/ClientUnitEffects), mirrored on the viewport model (ModelDisplay
-- HiddenTags): [replica attribute] = tag
local HIDDEN_PART_TAGS = {
    ByakuyaSwordReleased = "ByakuyaSword"
}

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local Presentation = require(Package.Content.EquipmentPresentation)
local Components = {
    RiftGateAssignment = require(Package.Components.Game.RiftGateAssignment),
    Frame = require(Package.Components.Base.Frame),
    Slot = require(Package.Components.Base.Slot),
    Container = require(Package.Components.Base.Container),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Sizeless = require(Package.Components.Base.Sizeless),
    ShinyIcon = require(Package.Components.Icons.Shiny),
    TraitIcon = require(Package.Components.Icons.Trait),
    ElementIcon = require(Package.Components.Icons.Element),
    ArchetypeIcon = require(Package.Components.Icons.Archetype),
    StatusEffectIcon = require(Package.Components.Icons.StatusEffect),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    StatIconLabel = require(Package.Components.Labels.StyledIconLabel.Stat),
    TraitIconLabel = require(Package.Components.Labels.StyledIconLabel.Trait),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    AscensionIconLabel = require(Package.Components.Labels.StyledIconLabel.Ascension),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    Burst = require(Package.Components.Effects.Burst),
    StatLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.StatLabel),
    PlayerLabel = require(Package.Components.Tooltips.GameUnit.PlayerLabel),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    StatsWindow = require(Package.Components.Menu.UnitInventory.StatsWindow),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    UnitStatusEffectsProcessor = require(Package.Components.Processors.Asset.UnitStatusEffects),
    GameUnitStatusEffectsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStatusEffects),
    UnitBuffsPrompt = require(Package.Components.Prompts.UnitBuffs),
    UnitPassivesPrompt = require(Package.Components.Prompts.UnitPassives),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    GameUnitTargetingPrompt = require(Package.Components.Prompts.DropdownWindow.GameUnitTargeting),
    GameUnitMoreActionsPrompt = require(Package.Components.Prompts.DropdownWindow.GameUnitMoreActions),
    TargetingButton = require(Package.Components.Game.GameUnitView.TargetingButton),
    SellButton = require(Package.Components.Game.GameUnitView.SellButton),
    AbilityButton = require(Package.Components.Game.GameUnitView.AbilityButton),
    AutoUpgradeButton = require(Package.Components.Game.GameUnitView.AutoUpgradeButton),
    UpgradeButton = require(Package.Components.Game.GameUnitView.UpgradeButton),
    GrayLabel = require(Package.Components.Game.GameUnitView.GrayLabel),
    GameMeters = require(Package.Components.Game.GameUnitView.GameMeters),
    GameTimers = require(Package.Components.Game.GameUnitView.GameTimers),
    GameCounters = require(Package.Components.Game.GameUnitView.GameCounters),
    GameModes = require(Package.Components.Game.GameUnitView.GameModes),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    TutorialStep = require(Package.Components.Processors.TutorialStep),
    FirstMatchGuideHint = require(Package.Components.Game.FirstMatchGuide.HintOutline)
}

type UnitStates = GameUnitProcessor.State & GameUnitStatsProcessor.State
type Properties = {
    UnitStates: UnitStates?,
    GameUnitData: Fusion.UsedAs<{}>,
    OnClose: (() -> nil)?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    Position = UDim2.fromScale(0, 0.5),
    AnchorPoint = Vector2.new(0, 0.5),
    CornerRadius = UDim.new(0, 12),
    IsStatsExpanded = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates: UnitStates = props.UnitStates
        or Utils.merge(
            scope:GameUnitProcessor({ Data = props.GameUnitData }),
            scope:GameUnitStatsProcessor({ Data = props.GameUnitData })
        )
    local unitAttributes = scope:KeyOf(unitStates.GameData, "Attributes")
    local hiddenTags = scope:Computed(function(use)
        local attributes = use(unitAttributes) or {}
        local tags = {}
        for attribute, tag in HIDDEN_PART_TAGS do
            if attributes[attribute] then
                table.insert(tags, tag)
            end
        end
        return tags
    end)

    -- Upgrade stats' effects plus ones the unit gained at runtime; runtime wins for the
    -- same effect
    local upgradeStatusEffects = scope:UnitStatusEffectsProcessor(unitStates)
    local runtimeStatusEffects = scope:GameUnitStatusEffectsProcessor({ GameData = unitStates.GameData })
    local statusEffects = scope:Computed(function(use)
        return Utils.merge(use(upgradeStatusEffects), use(runtimeStatusEffects))
    end)

    local _hasUnit = scope:IsValid(unitStates.UnitData, "table")
    local _hasTrait = scope:IsValid(unitStates.Trait, "string")
    local _hasElement = scope:IsValid(unitStates.Element, "string")
    local playerYen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local canRelocate = scope:KeyOf(unitStates.GameData, "CanRelocate")
    local gateAssignment = scope:KeyOf(unitStates.GameData, "RiftGateAssignment")
    local sessionTime = scope:KeyOf(Dependencies.GameState, "SessionTime")
    local draggingUnit = scope:GetState("DraggingUnit")

    -- Tutorial
    local tutorialStep = scope:TutorialStep()
    local firstMatchGuide = scope:GetState("FirstMatchGuide")
    local function isRevealed(element: string)
        return scope:Computed(function(use)
            return TutorialHUD.IsRevealed(use(tutorialStep), element)
        end)
    end
    local isUpgradeRevealed = scope:Computed(function(use)
        local guide = use(firstMatchGuide)
        return (guide ~= nil and guide.Action == "Upgrade") or TutorialHUD.IsRevealed(use(tutorialStep), "Upgrade")
    end)
    local isPassivesLocked = scope:Not(isRevealed("Passives"))
    local isTargetingLocked = scope:Not(isRevealed("Targeting"))
    local isAutoUpgradeLocked = scope:Not(isRevealed("AutoUpgrade"))
    local isExtrasLocked = scope:Not(isRevealed("UnitExtras"))
    local isUpgradeLocked = scope:Not(isUpgradeRevealed)

    -- Styling
    local component = scope:Value()
    local modelDisplay = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local modelIntro = scope:Intro(12)
    local intro = scope:Intro(12)
    local isStatsExpanded = scope:Value(props.IsStatsExpanded)

    local equipmentAppearance = scope:Computed(function(use)
        return Presentation.FindEquipped(use(unitStates.Equipment))
            or Presentation.FindEquipped(use(unitStates.EquipmentData))
    end)
    local windowGradient = scope:KeyOf(equipmentAppearance, "UnitWindowGradient")
    local hasEquipmentAppearance = scope:IsValid(windowGradient)
    local gradient = unitStates.Gradient
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 3,
        Disabled = scope:Not(unitStates.HasUnit)
    })
    -- Preserve the rarity label; the equipment accent belongs to the window itself.
    local frameGradient = scope:Fallback(windowGradient, scrollingGradient)

    scope:Observer(isStatsExpanded):onChange(function()
        DefaultProperties.IsStatsExpanded = peek(isStatsExpanded)
    end)
    scope:Observer(props.Visible):onChange(function()
        if peek(props.Visible) then
            intro:setPosition(0)
            modelIntro:setPosition(0)
        end
    end)

    -- Upgrade Animation
    local upgradeSpring = scope:Spring(scope:Value(0), 15, 0.4)
    local modelScale = scope:Spring(scope:Value(1), 10, 0.5)
    local effectStart = scope:Value()
    local shineParent = scope:Value()
    local lastUpgrade, lastGameUnitId, updateThread

    local function playUpgradeAnimation()
        modelScale:addVelocity(-2)
        upgradeSpring:addVelocity(25)
        effectStart:set(os.clock())

        scope:Burst({
            Size = UDim2.fromScale(2, 2),
            Position = UDim2.fromScale(0.5, 0.6),
            Gradient = Utils.overlay(peek(unitStates.Gradient)),
            Count = 8,
            Lifetime = 2,
            Parent = modelDisplay,
            ZIndex = 10
        })
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = unitStates.Gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = -20,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end

    local function checkUpgrade()
        if not updateThread then
            updateThread = task.delay(0, function()
                local upgrade = peek(unitStates.Upgrade) or 0
                local gameUnitID = peek(unitStates.GameUnitID)

                if lastGameUnitId == gameUnitID and lastUpgrade and upgrade > lastUpgrade then
                    Utils.debounceCall(0.25, false, playUpgradeAnimation)
                end
                lastUpgrade, lastGameUnitId, updateThread = upgrade, gameUnitID, nil
            end)
        end
    end
    scope:Observer(unitStates.UnitData):onChange(checkUpgrade)
    scope:Observer(unitStates.Upgrade):onBind(checkUpgrade)

    -- Swap unit UI animation
    scope:Observer(unitStates.GameUnitID):onChange(function()
        modelIntro:setPosition(0)
        upgradeSpring:addVelocity(25)
    end)

    -- Functions
    local function onRelocate()
        Actions.RelocateUnit(peek(unitStates.GameUnitID))
    end

    return scope:Frame(Utils.merge(props, {
        Visible = true,

        [Children] = {
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.HasUnit) then
                    scope:BindAction("PromptTargetingDropdown", function()
                        scope:GameUnitTargetingPrompt(unitStates)
                    end)
                    scope:BindAction("PromptMoreDropdown", function()
                        scope:GameUnitMoreActionsPrompt(unitStates)
                    end)
                    scope:BindAction("ViewUnitPassives", function()
                        local guide = peek(firstMatchGuide)
                        local isGuided = guide ~= nil and guide.Action == "Passives"
                        local prompt = scope:UnitPassivesPrompt({
                            UnitStates = unitStates,
                            -- The tutorial points back at the button if the panel closes
                            -- before its lesson is done.
                            OnClose = if isGuided
                                then function()
                                    Actions.FireNode("TUTORIAL_ACKNOWLEDGE", "FireServer", "PassivesClosed")
                                end
                                else nil
                        })
                        Actions.FireNode("TUTORIAL_ACKNOWLEDGE", "FireServer", "ViewPassives")
                        if isGuided then
                            -- Closed for the player once the passives lesson moves on.
                            table.insert(
                                prompt,
                                scope:Observer(firstMatchGuide):onChange(function()
                                    local current = peek(firstMatchGuide)
                                    if
                                        not current
                                        or (current.Action ~= "Passives" and current.Action ~= "PassiveInfo")
                                    then
                                        prompt:doCleanup()
                                    end
                                end)
                            )
                        end
                    end)
                    scope:BindAction("ViewBuffs", function()
                        scope:UnitBuffsPrompt(unitStates)
                    end)
                end
            end),

            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            component:set(scope:StyledBlock({
                Size = UDim2.fromOffset(600, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = scope:Lerp(UDim2.new(0, 32, 0.5, 80), UDim2.new(0, 32, 0.5, 0), intro),
                AnchorPoint = Vector2.new(0, 0.5),
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            Left = scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                Padding = UDim.new(0, 8),

                                Content = {
                                    Labels = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8)
                                            },
                                            scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Output(string.format, "%s Unit", unitStates.Rarity),
                                                TextSize = 18,
                                                TextGradient = scrollingGradient,
                                                GradientRotation = 0,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = unitStates.Name,
                                                TextSize = 24,
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                TextWrapped = true,
                                                LayoutOrder = 10
                                            })
                                        }
                                    }),
                                    Tags = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),
                                        Wraps = true,
                                        LayoutOrder = 30,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8)
                                            },
                                            GameDPS = scope:StatIconLabel({
                                                Stat = "GameDPS",
                                                Label = "DPS",
                                                Value = scope:KeyOf(Dependencies.GameUnitDPS, unitStates.GameUnitID),
                                                Gradient = unitStates.Gradient
                                            }),
                                            Owner = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(unitStates.IsOwner) then
                                                    return scope:StyledIconLabel({
                                                        Text = scope:PropertyOf(unitStates.Owner, "DisplayName"),
                                                        Visible = scope:IsValid(unitStates.Owner),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12),
                                                        LayoutOrder = 10
                                                    })
                                                end
                                            end)
                                        }
                                    }),
                                    StatusEffects = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 4),
                                        Wraps = true,
                                        LayoutOrder = -10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8)
                                            },
                                            scope:ForPairs(
                                                scope:StableKeys(statusEffects),
                                                function(use, scope: typeof(scope), effect: string)
                                                    local effectStates = scope:KeyOf(statusEffects, effect)

                                                    return effect,
                                                        scope:Computed(function(use, scope: typeof(scope))
                                                            local effectStates = use(effectStates)
                                                            if effectStates then
                                                                return scope:StatusEffectIcon({
                                                                    Size = UDim2.fromOffset(36, 36),
                                                                    StatusEffectStates = effectStates
                                                                })
                                                            end
                                                        end)
                                                end
                                            )
                                        }
                                    }),
                                    Buttons = scope:StyledBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 8),
                                        Wraps = true,
                                        LayoutOrder = 50,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            Spectate = scope:DarkGrayButton({
                                                Size = UDim2.fromOffset(40, 40),
                                                Icon = Images.Icons_26px.Eye,
                                                Disabled = scope:Or(Shared.IsUnitSpectateDisabled, isExtrasLocked),

                                                [Keys.Tooltip] = "Spectate",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = Actions.SpectateUnit
                                            }),
                                            Passives = scope:DarkGrayButton({
                                                Size = UDim2.fromOffset(40, 40),
                                                Icon = Images.Icons_26px.Stats,
                                                Disabled = scope:Or(
                                                    scope:Not(unitStates.HasPassives),
                                                    isPassivesLocked
                                                ),
                                                LayoutOrder = 10,

                                                Overlay = scope:FirstMatchGuideHint({
                                                    Action = "Passives",
                                                    UnitId = unitStates.GameUnitID
                                                }),

                                                [Keys.Tooltip] = "Passives & Abilities",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = Actions.ViewUnitPassives
                                            }),
                                            Buffs = scope:DarkGrayButton({
                                                Size = UDim2.fromOffset(40, 40),
                                                Icon = Images.Icons_26px.Upgrade,
                                                Disabled = scope:Or(scope:Not(unitStates.HasBuffs), isExtrasLocked),
                                                LayoutOrder = 20,

                                                [Keys.Tooltip] = "Buffs",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = Actions.ViewBuffs
                                            }),
                                            More = scope:DarkGrayButton({
                                                Size = UDim2.fromOffset(40, 40),
                                                Icon = Images.Icons_26px.More,
                                                Disabled = isExtrasLocked,
                                                LayoutOrder = 30,

                                                [Keys.Tooltip] = "More...",
                                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                [OnEvent("Activated")] = Actions.PromptMoreDropdown
                                            })
                                        },
                                        Styling = {
                                            scope:Frame({
                                                Size = UDim2.fromScale(1, 1),
                                                BackgroundColor3 = Colors.Black,
                                                BackgroundTransparency = 0.5,

                                                [Children] = scope:New "UICorner" {
                                                    CornerRadius = Constants.CornerRadius.Block
                                                }
                                            })
                                            -- scope:Stroke { Thickness = 3, Inset = 3,
                                            -- CornerRadius =
                                            -- Constants.CornerRadius.Block,

                                            --  [Children] = scope:New "UIGradient" {
                                            --  Transparency = NumberSequence.new(0, 1),
                                            --  Rotation = 90, }, },
                                        }
                                    })
                                },
                                Styling = {
                                    Specks = scope:Computed(function(use, scope: typeof(scope))
                                        if use(unitStates.HasUnit) then
                                            return scope:DirectionalSpecks({
                                                Size = UDim2.fromScale(1.1, 1.5),
                                                Position = UDim2.fromScale(0.5, 1),
                                                AnchorPoint = Vector2.new(0.5, 1),
                                                Gradient = unitStates.Gradient,
                                                Direction = -Vector2.yAxis,
                                                Count = 12,
                                                ZIndex = 1000
                                            })
                                        end
                                    end),
                                    modelDisplay:set(scope:ModelDisplay({
                                        Size = scope:Lerp(UDim2.new(1, 0, 0, 320), UDim2.new(2, 0, 0, 320), modelScale),
                                        Position = UDim2.fromScale(0.5, 1),
                                        AnchorPoint = Vector2.new(0.5, 1),
                                        Model = unitStates.Model,
                                        ModelOffset = unitStates.ViewportOffset,
                                        HiddenTags = hiddenTags,

                                        Accessory = unitStates.Accessory,
                                        ImageColor3 = scope:Switch(unitStates.IsPhantom)({
                                            Default = Colors.White,
                                            [true] = Colors.PhantomCyan
                                        }),
                                        ImageTransparency = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(unitStates.IsOwner) then
                                                return 0.5
                                            end
                                            if use(unitStates.IsPhantom) then
                                                return 0.5
                                            end
                                            return 0
                                        end),
                                        ShadowTransparency = scope:Switch(unitStates.IsPhantom)({
                                            Default = 0,
                                            [true] = 0.5
                                        }),
                                        CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                                            local inputPosition = use(inputPosition) or Vector2.zero
                                            return inputPosition.X * -0.75
                                        end),
                                        CameraOffset = scope:Lerp(
                                            Vector3.new(0, 1.5, 0),
                                            scope:Lerp(Vector3.new(0, 0.5, 0), Vector3.new(0, 1, 0), modelScale),
                                            modelIntro
                                        ),
                                        CameraDistance = scope:Lerp(9.5, scope:Lerp(0, 8.5, modelScale), modelIntro),

                                        [Children] = {
                                            scope:SparkleRing({
                                                Size = UDim2.fromScale(1, 1),
                                                Position = UDim2.fromScale(0.5, 0.6),
                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                Gradient = scope:Output(Utils.overlay, unitStates.Gradient),
                                                GradientRotation = 45,
                                                ImageTransparency = 0.25,
                                                StartTime = effectStart,
                                                Delay = 0.1,
                                                Cleanup = false,
                                                ZIndex = 100
                                            }),
                                            Shine = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(unitStates.HasUnit) then
                                                    return
                                                end

                                                return scope:Shine({
                                                    Size = UDim2.fromScale(1.75, 1.75),
                                                    Position = UDim2.fromScale(0.5, 0.7),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Gradient = unitStates.Gradient,
                                                    GradientRotation = 90,
                                                    StaticGradient = true,
                                                    TransparencyGradient = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 0),
                                                        NumberSequenceKeypoint.new(0.6, 1),
                                                        NumberSequenceKeypoint.new(1, 1)
                                                    }),
                                                    ZIndex = -50,

                                                    [Children] = {
                                                        scope:New "UIAspectRatioConstraint" {}
                                                    }
                                                })
                                            end)
                                        }
                                    }))
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill,
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            }),
                            Right = scope:Block({
                                Size = UDim2.fromOffset(280, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,

                                [Children] = {
                                    Stats = scope:StatsWindow({
                                        Size = scope:Switch(isStatsExpanded)({
                                            Default = UDim2.new(1, 0, 0, 240),
                                            [true] = UDim2.new(1, 0, 0, 280)
                                        }),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        UnitStates = unitStates,
                                        ExpandedPadding = UDim.new(),
                                        IsExpanded = isStatsExpanded,
                                        IsGameUnit = true,
                                        HideEquipmentMultipliers = true,
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    }),

                    Tags = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = -10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 4)
                            },
                            scope:ForPairs(
                                { "Element", "Archetype" },
                                function(use, scope: typeof(scope), index: number, stat: string)
                                    local gradient =
                                        scope:Switch(unitStates[stat])(Colors.Gradients, Colors.Gradients.LightGrey)
                                    local icon = Images.Icons_26px[stat]
                                        or scope:Switch(unitStates[stat])(Images.Icons_26px)
                                    local hasIcon = scope:IsValid(icon)

                                    return index,
                                        scope:StatIconLabel({
                                            Stat = stat,
                                            Value = unitStates[stat],
                                            Icon = icon,
                                            Gradient = gradient,
                                            TextTransparency = 0.25,
                                            LayoutOrder = index,
                                            Visible = hasIcon,
                                            HideLabel = true,

                                            StyledBlockConstructor = Components.BlackOutlineBlock
                                        })
                                end
                            ),
                            Trait = scope:Computed(function(use, scope: typeof(scope))
                                if use(unitStates.HasTrait) then
                                    return scope:TraitIconLabel({
                                        Trait = unitStates.Trait
                                    })
                                end
                            end),
                            -- Removed shiny because no space... Shiny =
                            -- scope:Computed(function(use, scope: typeof(scope)) if
                            -- use(unitStates.Shiny) then return scope:ShinyIconLabel {
                            -- LayoutOrder = 10, } end end),
                            Ascension = scope:AscensionIconLabel({
                                Ascension = unitStates.Ascension,
                                Visible = scope:Switch(unitStates.Rarity)({
                                    Default = false,
                                    Mythic = true
                                }),
                                LayoutOrder = 20
                            })
                        }
                    }),
                    Actions = scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            MainActions = scope:Block({
                                Size = UDim2.new(1, 0, 0, 52),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),

                                [Children] = {
                                    Priority = scope:TargetingButton({
                                        Locked = isTargetingLocked,
                                        Size = UDim2.fromOffset(128, 52),
                                        UnitStates = unitStates,

                                        [OnEvent("Activated")] = Actions.PromptTargetingDropdown
                                    }),
                                    Sell = scope:SellButton({
                                        Locked = isExtrasLocked,
                                        Size = UDim2.fromOffset(96, 52),
                                        UnitStates = unitStates,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = Actions.SellGameUnit
                                    }),
                                    scope:UpgradeButton({
                                        Size = UDim2.fromOffset(0, 52),
                                        UnitStates = unitStates,
                                        CurrencyAmount = playerYen,
                                        Locked = isUpgradeLocked,
                                        LayoutOrder = 20,

                                        [OnEvent("Activated")] = function()
                                            Actions.UpgradeGameUnit()
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    AutoUpgrade = scope:Computed(function(use, scope: typeof(scope))
                                        if use(unitStates.IsUpgradeable) then
                                            return scope:AutoUpgradeButton({
                                                Locked = isAutoUpgradeLocked,
                                                Size = UDim2.fromOffset(64, 52),
                                                UnitStates = unitStates,
                                                LayoutOrder = 30
                                            })
                                        end
                                    end),
                                    Relocate = scope:Computed(function(use, scope: typeof(scope))
                                        if use(unitStates.IsOwner) and use(canRelocate) and not use(gateAssignment) then
                                            return scope:PrimaryButton({
                                                Disabled = isExtrasLocked,
                                                Size = UDim2.fromOffset(64, 52),
                                                Icon = Images.Icons_26px.Move,
                                                Gradient = scope:ScrollingGradient({
                                                    ColorSequence = Colors.Gradients.Rainbow,
                                                    Keypoints = 3
                                                }),
                                                Outlined = true,
                                                LayoutOrder = 40,

                                                [OnEvent("Activated")] = onRelocate
                                            })
                                        end
                                    end)
                                }
                            }),
                            GateAssignment = scope:Computed(function(use, scope: typeof(scope))
                                if not use(unitStates.IsOwner) or not use(gateAssignment) then
                                    return
                                end
                                return scope:RiftGateAssignment({
                                    Assignment = gateAssignment,
                                    SessionTime = sessionTime,
                                    CanRelocate = canRelocate,
                                    IsPlacing = scope:IsValid(draggingUnit),
                                    OnRelocate = onRelocate,
                                    LayoutOrder = 90
                                })
                            end)
                        },
                        [Children] = scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        }
                    }),
                    UpgradeBar = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.new(0, 0, 1, 8),
                        AnchorPoint = Vector2.new(0, 0),
                        LayoutOrder = 100,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 4),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:UpgradeBar({
                                Size = UDim2.new(1, 0, 0, 24),
                                UnitStates = unitStates,
                                Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen"),
                                Disabled = scope:Or(scope:Not(unitStates.IsOwner), isUpgradeLocked),
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                OnUpgrade = function(newUpgrade: number)
                                    Actions.UpgradeGameUnit(newUpgrade)
                                end
                            })
                        }
                    })
                },
                Styling = {
                    Fill = shineParent:set(scope:New "Frame" {
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 6), upgradeSpring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.2,
                        Active = true,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            Clipped = scope:New "Frame" {
                                Size = UDim2.new(1, -6, 1, -6),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,
                                Active = true,
                                ZIndex = -100,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            },
                            Gradient = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.White,
                                BackgroundTransparency = 0.9,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1),
                                        Color = frameGradient,
                                        Rotation = 90
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = scope:Switch(hasEquipmentAppearance)({ [true] = 1, Default = 2 }),
                                Inset = 4,
                                Color = Colors.White,
                                Transparency = scope:Switch(hasEquipmentAppearance)({ [true] = 0.65, Default = 0.25 }),
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = scope:Switch(hasEquipmentAppearance)({
                                        [true] = NumberSequence.new(0),
                                        Default = NumberSequence.new(0, 1)
                                    }),
                                    Color = frameGradient,
                                    Rotation = 90
                                }
                            }),
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 7,
                                Color = Colors.White,
                                Transparency = scope:Switch(hasEquipmentAppearance)({ [true] = 1, Default = 0.85 }),
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 1),
                                    Color = scrollingGradient,
                                    Rotation = 90
                                }
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                CornerRadius = props.CornerRadius
                            })
                        }
                    }),

                    Outer = {
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Position = UDim2.new(0.5, 0, 0, -24),
                            AnchorPoint = Vector2.new(0.5, 1),
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 8),
                            Wraps = true,

                            [Children] = {
                                scope:GameMeters({
                                    UnitStates = unitStates,
                                    ParentID = unitStates.GameUnitID,
                                    LayoutOrder = 10000,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 4)
                                    }
                                }),
                                scope:GameTimers({
                                    UnitStates = unitStates,
                                    ParentID = unitStates.GameUnitID,
                                    LayoutOrder = -10000
                                }),
                                scope:GameCounters({
                                    UnitStates = unitStates,
                                    ParentID = unitStates.GameUnitID,
                                    LayoutOrder = -20000
                                }),
                                -- Full width, so meters, timers and counters wrap above
                                -- the mode buttons
                                scope:GameModes({
                                    UnitStates = unitStates,
                                    LayoutOrder = 20000
                                })
                            }
                        }),
                        scope:StyledBlock({
                            Size = UDim2.fromScale(0, 1),
                            AutomaticSize = Enum.AutomaticSize.X,
                            Position = UDim2.new(1, 16, 0.5, 0),
                            AnchorPoint = Vector2.new(0, 0.5),
                            Padding = UDim.new(0, 12),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                },
                                scope:ForPairs(
                                    unitStates.Abilities,
                                    function(use, scope: typeof(scope), index: number, abilityStates)
                                        return index,
                                            scope:AbilityButton({
                                                AbilityStates = abilityStates,
                                                UnitStates = unitStates,
                                                ParentID = unitStates.GameUnitID,
                                                LayoutOrder = index,

                                                [OnEvent("Activated")] = function()
                                                    Actions.ActivateUnitAbility(peek(abilityStates.Ability))
                                                end
                                            })
                                    end
                                )
                            }
                        })
                    }
                },
                Overlay = {
                    scope:CloseButton({
                        Size = UDim2.fromOffset(52, 52),
                        Position = UDim2.new(1, 8, 0, -8),
                        AnchorPoint = Vector2.xAxis,
                        ZIndex = 200,

                        [OnEvent("Activated")] = props.OnClose
                    })
                },

                [Children] = {
                    props[Children]
                }
            }))
        }
    }))
end
