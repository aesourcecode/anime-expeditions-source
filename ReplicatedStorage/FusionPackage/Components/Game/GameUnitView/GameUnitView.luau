local Players = game:GetService("Players")

if not Players.LocalPlayer or Players.LocalPlayer.Name == "Cadaful" then
    return require(script.GameUnitView)
end

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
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

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Slot = require(Package.Components.Base.Slot),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    ShinyIcon = require(Package.Components.Icons.Shiny),
    TraitIcon = require(Package.Components.Icons.Trait),
    ElementIcon = require(Package.Components.Icons.Element),
    ArchetypeIcon = require(Package.Components.Icons.Archetype),
    StatusEffectIcon = require(Package.Components.Icons.StatusEffect),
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
    GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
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
    GameCounters = require(Package.Components.Game.GameUnitView.GameCounters)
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

    local canRelocate = scope:KeyOf(unitStates.GameData, "CanRelocate")
    local _hasUnit = scope:IsValid(unitStates.UnitData, "table")
    local _hasTrait = scope:IsValid(unitStates.Trait, "string")
    local _hasElement = scope:IsValid(unitStates.Element, "string")
    local playerYen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")

    -- Styling
    local component = scope:Value()
    local modelDisplay = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local modelIntro = scope:Intro(12)
    local intro = scope:Intro(12)
    local isStatsExpanded = scope:Value(props.IsStatsExpanded)

    local gradient = unitStates.Gradient
    local scrollingGradient = scope:ScrollingGradient({
        ColorSequence = gradient,
        Keypoints = 3,
        Disabled = scope:Not(unitStates.HasUnit)
    })

    scope:Observer(isStatsExpanded):onChange(function()
        DefaultProperties.IsStatsExpanded = peek(isStatsExpanded)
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
        Actions.UnitView_RelocateUnit(peek(unitStates.GameUnitID))
    end

    return scope:Frame(Utils.merge(props, {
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
                        scope:UnitPassivesPrompt({
                            Passives = unitStates.Passives,
                            Abilities = unitStates.Abilities,
                            UnitStates = unitStates
                        })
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
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = scope:Lerp(UDim2.new(0, 32, 0.5, 80), UDim2.new(0, 32, 0.5, 0), intro),
                AnchorPoint = Vector2.new(0, 0.5),
                Padding = UDim.new(0, 12),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Switch(isStatsExpanded)({
                            [false] = UDim.new(0, 48),
                            [true] = UDim.new(0, 24)
                        })
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            Left = scope:Block({
                                Size = UDim2.fromOffset(240, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 16),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    Viewport = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:Block({
                                                Size = UDim2.fromScale(1, 1),
                                                AutomaticSize = Enum.AutomaticSize.None,
                                                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                                Padding = UDim.new(0, 4),

                                                [Children] = {
                                                    scope:New "UIFlexItem" {
                                                        FlexMode = Enum.UIFlexMode.Fill
                                                    },
                                                    Labels = scope:Block({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        LayoutOrder = 20,

                                                        [Children] = {
                                                            scope:GlowTextLabel({
                                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                                Text = scope:Output(
                                                                    string.format,
                                                                    "%s Unit",
                                                                    unitStates.Rarity
                                                                ),
                                                                TextSize = 18,
                                                                TextGradient = scrollingGradient,
                                                                GradientRotation = 0,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                FontFace = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            }),
                                                            scope:StyledTextLabel({
                                                                Size = UDim2.fromScale(1, 0),
                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                Text = unitStates.Name,
                                                                TextSize = 28,
                                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                                TextWrapped = true,
                                                                LayoutOrder = 10
                                                            })
                                                        }
                                                    }),
                                                    Icons = scope:Block({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Padding = UDim.new(0, 8),
                                                        Wraps = true,
                                                        LayoutOrder = 10,

                                                        [Children] = {
                                                            Unit = scope:Block({
                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                Padding = UDim.new(0, 4),
                                                                LayoutOrder = 10,

                                                                [Children] = {
                                                                    Element = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(unitStates.HasElement) then
                                                                            return scope:ElementIcon({
                                                                                Size = UDim2.fromOffset(36, 36),
                                                                                Element = unitStates.Element,
                                                                                HasTooltip = true
                                                                            })
                                                                        end
                                                                    end),
                                                                    Archetype = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(unitStates.HasArchetype) then
                                                                            return scope:ArchetypeIcon({
                                                                                Size = UDim2.fromOffset(36, 36),
                                                                                Archetype = unitStates.Archetype,
                                                                                HasTooltip = true,
                                                                                LayoutOrder = 10
                                                                            })
                                                                        end
                                                                    end)
                                                                }
                                                            }),
                                                            Extra = scope:Block({
                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                Padding = UDim.new(0, 4),

                                                                [Children] = {
                                                                    Trait = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(unitStates.HasTrait) then
                                                                            return scope:TraitIcon({
                                                                                Size = UDim2.fromOffset(36, 36),
                                                                                Trait = unitStates.Trait,
                                                                                HasTooltip = true,
                                                                                LayoutOrder = 10
                                                                            })
                                                                        end
                                                                    end),
                                                                    Shiny = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        if use(unitStates.Shiny) then
                                                                            return scope:StyledBlock({
                                                                                Size = UDim2.fromOffset(36, 36),
                                                                                AutomaticSize = Enum.AutomaticSize.None,
                                                                                LayoutOrder = 15,
                                                                                ZIndex = -10,

                                                                                [Keys.Tooltip] = "Shiny",

                                                                                Overlay = scope:ShinyIcon({
                                                                                    Size = UDim2.fromOffset(44, 44),
                                                                                    Position = UDim2.fromScale(
                                                                                        0.5,
                                                                                        0.5
                                                                                    ),
                                                                                    AnchorPoint = Vector2.new(0.5, 0.5)
                                                                                })
                                                                            })
                                                                        end
                                                                    end)
                                                                }
                                                            })
                                                        }
                                                    }),
                                                    StatusEffects = scope:Block({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        Padding = UDim.new(0, 4),
                                                        Wraps = true,

                                                        [Children] = {
                                                            scope:ForPairs(
                                                                scope:StableKeys(unitStates.StatusEffects),
                                                                function(use, scope: typeof(scope), effect: string)
                                                                    local effectStates =
                                                                        scope:KeyOf(unitStates.StatusEffects, effect)

                                                                    return effect,
                                                                        scope:Computed(function(
                                                                            use,
                                                                            scope: typeof(scope)
                                                                        )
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
                                                    })
                                                }
                                            }),
                                            scope:Block({
                                                Size = UDim2.fromScale(0, 1),
                                                AutomaticSize = Enum.AutomaticSize.X,
                                                Padding = UDim.new(0, 4),

                                                [Children] = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = scope:Lerp(UDim.new(0, 24), UDim.new(), intro)
                                                    },
                                                    Passives = scope:Computed(function(use, scope: typeof(scope))
                                                        if use(unitStates.HasPassives) then
                                                            return scope:DarkIconButton({
                                                                Size = UDim2.fromOffset(40, 40),
                                                                Icon = Images.Icons_26px.Stats,

                                                                [Keys.Tooltip] = "View Passives & Abilities",
                                                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                                                                [OnEvent("Activated")] = Actions.ViewUnitPassives
                                                            })
                                                        end
                                                    end),
                                                    Spectate = scope:Computed(function(use, scope: typeof(scope))
                                                        if not use(Shared.IsUnitSpectateDisabled) then
                                                            return scope:DarkIconButton({
                                                                Size = UDim2.fromOffset(40, 40),
                                                                Icon = Images.Icons_26px.Eye,
                                                                LayoutOrder = 10,

                                                                [Keys.Tooltip] = "Spectate",
                                                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                                                                [OnEvent("Activated")] = Actions.SpectateUnit
                                                            })
                                                        end
                                                    end),
                                                    Buffs = scope:Computed(function(use, scope: typeof(scope))
                                                        if use(unitStates.HasBuffs) then
                                                            return scope:DarkIconButton({
                                                                Size = UDim2.fromOffset(40, 40),
                                                                Icon = Images.Icons_26px.Upgrade,
                                                                LayoutOrder = 15,

                                                                [Keys.Tooltip] = "View Buffs",
                                                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                                                                [OnEvent("Activated")] = Actions.ViewBuffs
                                                            })
                                                        end
                                                    end),
                                                    More = scope:DarkIconButton({
                                                        Size = UDim2.fromOffset(40, 40),
                                                        Icon = Images.Icons_26px.More,
                                                        LayoutOrder = 20,

                                                        [Keys.Tooltip] = "More...",
                                                        [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                                                        [OnEvent("Activated")] = Actions.PromptMoreDropdown
                                                    })
                                                }
                                            }),
                                            scope:Sizeless({
                                                ZIndex = -10,
                                                [Children] = {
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
                                                        Size = scope:Lerp(
                                                            UDim2.new(1, 0, 0, 340),
                                                            UDim2.new(2, 0, 0, 340),
                                                            modelScale
                                                        ),
                                                        Position = UDim2.fromScale(0.5, 1),
                                                        AnchorPoint = Vector2.new(0.5, 1),
                                                        Model = unitStates.Model,
                                                        Accessory = unitStates.Accessory,
                                                        ImageColor3 = scope:Switch(unitStates.IsPhantom)({
                                                            Default = Colors.White,
                                                            [true] = Colors.PhantomCyan
                                                        }),
                                                        ImageTransparency = scope:Computed(function(
                                                            use,
                                                            scope: typeof(scope)
                                                        )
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
                                                        CameraRotation = scope:Computed(function(
                                                            use,
                                                            scope: typeof(scope)
                                                        )
                                                            local inputPosition = use(inputPosition) or Vector2.zero
                                                            return inputPosition.X * -0.75
                                                        end),
                                                        CameraOffset = scope:Lerp(
                                                            Vector3.new(0, 1.5, 0),
                                                            scope:Lerp(
                                                                Vector3.new(0, 0.5, 0),
                                                                Vector3.new(0, 1, 0),
                                                                modelScale
                                                            ),
                                                            modelIntro
                                                        ),
                                                        CameraDistance = scope:Lerp(
                                                            11,
                                                            scope:Lerp(0, 9, modelScale),
                                                            modelIntro
                                                        ),

                                                        [Children] = {
                                                            scope:SparkleRing({
                                                                Size = UDim2.fromScale(1, 1),
                                                                Position = UDim2.fromScale(0.5, 0.6),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                Gradient = scope:Output(
                                                                    Utils.overlay,
                                                                    unitStates.Gradient
                                                                ),
                                                                GradientRotation = 45,
                                                                ImageTransparency = 0.25,
                                                                StartTime = effectStart,
                                                                Delay = 0.1,
                                                                Cleanup = false,
                                                                ZIndex = 100
                                                            }),
                                                            Shine = scope:Computed(function(use, scope: typeof(scope))
                                                                if use(unitStates.HasUnit) then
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
                                                                end
                                                            end)
                                                        }
                                                    }))
                                                }
                                            })
                                        }
                                    }),
                                    Extra = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 2),
                                        LayoutOrder = 15,

                                        [Children] = {
                                            GameDPS = scope:MinorStatLabel({
                                                Stat = "GameDPS",
                                                Value = scope:KeyOf(Dependencies.GameUnitDPS, unitStates.GameUnitID),
                                                Gradient = unitStates.Gradient,
                                                LayoutOrder = 1
                                            }),
                                            Owner = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(unitStates.IsOwner) then
                                                    return scope:PlayerLabel({
                                                        Label = "Owner",
                                                        Player = unitStates.Owner,
                                                        LayoutOrder = 2
                                                    })
                                                end
                                            end)
                                        }
                                    }),
                                    Actions = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            Priority = scope:TargetingButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                UnitStates = unitStates,

                                                [OnEvent("Activated")] = Actions.PromptTargetingDropdown
                                            }),
                                            Sell = scope:SellButton({
                                                Size = UDim2.fromOffset(0, 56),
                                                UnitStates = unitStates,
                                                LayoutOrder = 10,

                                                [OnEvent("Activated")] = Actions.SellGameUnit
                                            })
                                        }
                                    })
                                }
                            }),

                            Right = scope:Block({
                                Size = scope:Lerp(UDim2.fromOffset(320, 0), UDim2.fromOffset(340, 0), upgradeSpring),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,

                                [Children] = {
                                    Stats = scope:StatsWindow({
                                        Size = scope:Switch(isStatsExpanded)({
                                            Default = UDim2.fromScale(1, 0),
                                            [true] = UDim2.new(1, 0, 0, 280)
                                        }),
                                        AutomaticSize = scope:Switch(isStatsExpanded)({
                                            Default = Enum.AutomaticSize.Y,
                                            [true] = Enum.AutomaticSize.None
                                        }),
                                        UnitStates = unitStates,
                                        ExpandedPadding = UDim.new(),
                                        IsExpanded = isStatsExpanded,
                                        IsGameUnit = true,
                                        HideEquipmentMultipliers = true,
                                        LayoutOrder = 10
                                    }),
                                    scope:Block({
                                        Size = scope:Lerp(
                                            UDim2.new(1, 0, 0, 56),
                                            UDim2.new(1, 0, 0, 64),
                                            upgradeSpring
                                        ),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 20,

                                        [Children] = {
                                            Relocate = scope:Computed(function(use, scope: typeof(scope))
                                                if use(canRelocate) then
                                                    return scope:PrimaryButton({
                                                        Size = UDim2.new(0, 72, 1, 0),
                                                        Icon = Images.Icons_26px.Move,
                                                        Gradient = scope:ScrollingGradient({
                                                            ColorSequence = Colors.Gradients.Rainbow,
                                                            Keypoints = 3
                                                        }),
                                                        Outlined = true,
                                                        LayoutOrder = 20,

                                                        [OnEvent("Activated")] = onRelocate
                                                    })
                                                end
                                            end),
                                            scope:UpgradeButton({
                                                Size = UDim2.fromScale(0, 1),
                                                UnitStates = unitStates,
                                                CurrencyAmount = playerYen,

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
                                                        UnitStates = unitStates,
                                                        LayoutOrder = 10
                                                    })
                                                end
                                            end)
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:UpgradeBar({
                                Size = UDim2.new(1, 0, 0, 24),
                                UnitStates = unitStates,
                                Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen"),
                                Disabled = scope:Not(unitStates.IsOwner),
                                LayoutOrder = 10,

                                OnUpgrade = function(newUpgrade: number)
                                    Actions.UpgradeGameUnit(newUpgrade)
                                end
                            })
                        },
                        Styling = scope:RoundFrame({
                            BackgroundColor3 = Colors.Black,
                            CornerRadius = props.CornerRadius,
                            CornerPosition = Vector2.new(0.5, 1)
                        })
                    })
                },
                Styling = {
                    Fill = shineParent:set(scope:New "Frame" {
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 12), upgradeSpring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.1,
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
                                    },
                                    scope:StarDecal({
                                        Size = UDim2.fromScale(1.1, 1.1),
                                        Position = scope:Computed(function(use, scope: typeof(scope))
                                            if use(unitStates.HasUnit) then
                                                local inputPosition = use(inputPosition) or Vector2.zero
                                                return UDim2.fromScale(
                                                    0.5 + inputPosition.X * 0.1,
                                                    0.5 + inputPosition.Y * 0.1
                                                )
                                            end
                                            return UDim2.new()
                                        end),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = 0.9,
                                        ZIndex = 20,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = scrollingGradient,
                                                Rotation = 90
                                            }
                                        }
                                    })
                                }
                            },
                            scope:Checkered({
                                Size = UDim2.fromScale(1, 1),
                                ImageTransparency = 0.75,
                                ZIndex = -10,

                                [Children] = scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                }
                            }),
                            Gradient = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.White,
                                BackgroundTransparency = 0.8,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new(0, 1),
                                        Color = scrollingGradient,
                                        Rotation = 90
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 4,
                                Color = Colors.White,
                                Transparency = 0.25,
                                CornerRadius = props.CornerRadius,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(0, 1),
                                    Color = scrollingGradient,
                                    Rotation = 90
                                }
                            }),
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 7,
                                Color = Colors.White,
                                Transparency = 0.85,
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
                            Position = UDim2.new(0.5, 0, 0, -12),
                            AnchorPoint = Vector2.new(0.5, 1),
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            Padding = UDim.new(0, 8),
                            Wraps = true,

                            [Children] = {
                                scope:GameMeters({
                                    ParentID = unitStates.GameUnitID,

                                    [Children] = scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 4)
                                    }
                                }),
                                scope:GameTimers({
                                    ParentID = unitStates.GameUnitID,
                                    LayoutOrder = -10000
                                }),
                                scope:GameCounters({
                                    ParentID = unitStates.GameUnitID,
                                    LayoutOrder = -20000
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
                        Size = UDim2.fromOffset(56, 56),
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
