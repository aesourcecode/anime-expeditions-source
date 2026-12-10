local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AutoPlayGamemodeBlacklist = Dependencies.Information.AutoPlayUtils.BlacklistedGamemodes
local StageInfoGamemodeBlacklist = {
    Lobby = true,
    Sandbox = true
}

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Container = require(Package.Components.Base.Container),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    KeyLabel = require(Package.Components.Labels.Key),
    EnemyResistanceLabel = require(Package.Components.Labels.StyledIconLabel.EnemyResistance),
    PortalLivesLabel = require(Package.Components.Labels.StyledIconLabel.PortalLives),
    PortalAugmentsLabel = require(Package.Components.Labels.StyledIconLabel.PortalAugments),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    BossHealthBars = require(Package.Components.HUD.Game.RightHUD.BossHealthBars),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local mapStates = Shared.GameMapStates
    local preferredInput = Shared.PreferredInput
    local hasDifficulty = scope:IsValid(mapStates.Difficulty, "string")

    local isStageInfoDisabled = scope:Switch(mapStates.Gamemode)(StageInfoGamemodeBlacklist, false)
    local isAutoPlayDisabled = scope:Switch(mapStates.Gamemode)(AutoPlayGamemodeBlacklist, false)
    local isPortal = scope:IsEqual(mapStates.Gamemode, "Portal")
    local tutorialStep = scope:TutorialStep()

    local eventId = scope:KeyOf(Dependencies.GameState, "Parameters", "EventId")
    local gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
    local eventDirectory = scope:ChildOf(Package.Components.Gamemodes, eventId)
    local gamemodeDirectory = scope:ChildOf(Package.Components.Gamemodes, gamemode)
    local contentConstructor =
        scope:Fallback(scope:ChildOf(eventDirectory, "RightHUD"), scope:ChildOf(gamemodeDirectory, "RightHUD"))

    local gamemodeContent = scope:Construct(contentConstructor, {
        MapStates = mapStates
    })

    -- Styling
    local _intro = scope:Intro(12)

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 32),

            [Children] = {
                props[Children],

                scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                },
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill,
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                },
                scope:New "UIPadding" {
                    PaddingRight = UDim.new(0, 16),
                    PaddingTop = scope:InsetPadding("Top", UDim.new(0, 8), true)
                },
                Top = scope:Block({
                    Size = scope:Switch(preferredInput)({
                        Default = UDim2.fromScale(1, 1),
                        [Enum.PreferredInput.Touch] = UDim2.fromScale(1, 0.35)
                    }),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:BossHealthBars({
                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:KeyOf(gamemodeContent, "Top")
                    }
                }),
                Center = scope:StyledBlock({
                    Visible = scope:Computed(function(use)
                        return TutorialHUD.IsRevealed(use(tutorialStep), "StageLabel")
                    end),
                    Size = UDim2.fromOffset(200, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Vertical,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    VerticalAlignment = scope:Switch(Shared.PreferredInput)({
                        Default = Enum.VerticalAlignment.Center,
                        [Enum.PreferredInput.Touch] = Enum.VerticalAlignment.Top
                    }),
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 50,

                    Content = {
                        scope:Block({
                            Size = UDim2.fromOffset(0, 17),
                            AutomaticSize = Enum.AutomaticSize.X,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            Padding = UDim.new(0, 4),

                            [Children] = {
                                scope:Icon_26px({
                                    Icon = Images.Icons_26px.Compass,

                                    [Children] = {
                                        scope:Icon_26px({
                                            Icon = Images.Icons_26px.Compass,

                                            [Children] = {
                                                scope:New "UIGradient" {
                                                    Color = mapStates.GamemodeGradient,
                                                    Rotation = 90
                                                }
                                            }
                                        })
                                    }
                                }),
                                Gamemode = scope:GlowTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = mapStates.GamemodeDisplayName,
                                    TextSize = 20,
                                    TextTransparency = 0.1,
                                    TextGradient = mapStates.GamemodeGradient,
                                    GradientRotation = 90,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    LayoutOrder = 10
                                }),
                                Name = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = mapStates.Label,
                                    TextSize = 20,
                                    TextTransparency = 0.1,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                    TextXAlignment = Enum.TextXAlignment.Right,
                                    LayoutOrder = 20,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 4)
                                        }
                                    }
                                })
                            }
                        }),

                        Center = scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            Padding = UDim.new(0, 4),
                            LayoutOrder = 30,

                            [Children] = {
                                Difficulty = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(hasDifficulty) or use(isPortal) then
                                        return
                                    end

                                    return scope:ThemedBlock({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        VerticalAlignment = Enum.VerticalAlignment.Center,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                        Padding = UDim.new(0, 4),
                                        Theme = "Black",
                                        BackgroundColor3 = Colors.DarkerGray,
                                        BackgroundTransparency = 0.1,
                                        TransparencyGradient = NumberSequence.new(1, 0),

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 64),
                                                PaddingRight = UDim.new(0, 12),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = mapStates.DifficultyLabel,
                                                TextSize = 18,
                                                TextTransparency = 0.1,
                                                TextGradient = mapStates.DifficultyGradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                TextXAlignment = Enum.TextXAlignment.Left,
                                                LayoutOrder = 15
                                            })
                                        }
                                    })
                                end),
                                Labels = scope:Container({
                                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                                        return scope:ThemedBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            Padding = UDim.new(0, 8),
                                            Wraps = true,
                                            Theme = "Black",
                                            BackgroundColor3 = Colors.DarkerGray,
                                            BackgroundTransparency = 0.1,
                                            TransparencyGradient = NumberSequence.new(1, 0),
                                            LayoutOrder = 10,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 12),
                                                    PaddingBottom = UDim.new(0, 12)
                                                },
                                                content
                                            }
                                        })
                                    end,
                                    Content = {
                                        PortalInfo = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(isPortal) then
                                                return
                                            end

                                            local portalData =
                                                scope:TKeyOf(Shared.GameStates.Parameters, { "PortalData" })

                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:PortalLivesLabel({
                                                        Data = portalData
                                                    }),
                                                    scope:PortalAugmentsLabel({
                                                        Data = portalData,
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            })
                                        end),
                                        GameResistances = scope:Computed(function(use, scope: typeof(scope))
                                            local resistances = Shared.GameStates.GameResistances
                                            local hasResistances = scope:IsFilled(resistances)

                                            return scope:Computed(function(use, scope: typeof(scope))
                                                if not use(hasResistances) then
                                                    return
                                                end

                                                local sortedTypes = scope:Computed(function(use, scope: typeof(scope))
                                                    local resistances = use(resistances) or {}
                                                    local output = {}

                                                    for resistanceType, resistanceAmount in resistances do
                                                        table.insert(output, resistanceType)
                                                    end
                                                    table.sort(output, function(a, b)
                                                        local amountA, amountB = resistances[a], resistances[b]
                                                        if amountA ~= amountB then
                                                            return amountA > amountB
                                                        end
                                                        return a < b
                                                    end)
                                                    return output
                                                end)
                                                local stableKeys = scope:StableKeys(sortedTypes)

                                                return scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 20,

                                                    [Children] = {
                                                        scope:ForPairs(stableKeys, function(
                                                            use,
                                                            scope: typeof(scope),
                                                            index: number
                                                        )
                                                            local resistanceType = scope:KeyOf(sortedTypes, index)
                                                            local resistanceAmount =
                                                                scope:KeyOf(resistances, resistanceType)

                                                            return index,
                                                                scope:EnemyResistanceLabel({
                                                                    ResistanceType = resistanceType,
                                                                    ResistanceAmount = resistanceAmount,
                                                                    Animated = false,
                                                                    HasGlow = false,
                                                                    LayoutOrder = index
                                                                })
                                                        end)
                                                    }
                                                })
                                            end)
                                        end)
                                    }
                                })
                            }
                        }),

                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 50,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 6)
                                },
                                UnitManager = scope:PrimaryButton({
                                    Visible = scope:Computed(function(use)
                                        return TutorialHUD.IsRevealed(use(tutorialStep), "UnitManager")
                                    end),
                                    Size = UDim2.new(1, 0, 0, 48),
                                    Text = "Unit Manager",
                                    TextSize = 22,
                                    Color = Colors.DeepBlue,

                                    [OnEvent("Activated")] = function()
                                        Actions.ToggleMenu("UnitManager")
                                    end,

                                    Overlay = {
                                        Key = scope:KeyLabel({
                                            AnchorPoint = Vector2.new(0.2, 0.2),
                                            Input = "ToggleUnitManager",
                                            ZIndex = 20
                                        })
                                    }
                                }),
                                StageInfo = scope:Computed(function(use, scope: typeof(scope))
                                    if
                                        use(isStageInfoDisabled)
                                        or not TutorialHUD.IsRevealed(use(tutorialStep), "StageInfo")
                                    then
                                        return
                                    end

                                    return scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = "Stage Info",
                                        TextSize = 22,
                                        Color = Colors.Yellow,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("StageInfo")
                                        end,

                                        Overlay = {
                                            Key = scope:KeyLabel({
                                                AnchorPoint = Vector2.new(0.2, 0.2),
                                                Input = "ToggleStageInfo",
                                                ZIndex = 20
                                            })
                                        }
                                    })
                                end),
                                AutoPlay = scope:Computed(function(use, scope: typeof(scope))
                                    if
                                        use(isAutoPlayDisabled)
                                        or not TutorialHUD.IsRevealed(use(tutorialStep), "AutoPlay")
                                    then
                                        return
                                    end

                                    return scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = scope:Switch(Shared.AutoPlayEnabled)({
                                            Default = "Auto Play",
                                            [true] = "Auto Playing"
                                        }),
                                        TextSize = 22,
                                        Outlined = Shared.AutoPlayEnabled,
                                        Gradient = Colors.Gradients.BrightGreen,
                                        PaddingLeft = UDim.new(0, 4),
                                        PaddingRight = UDim.new(0, 4),
                                        LayoutOrder = 15,

                                        [OnEvent("Activated")] = function()
                                            Actions.SetAutoPlayEnabled(not peek(Shared.AutoPlayEnabled))
                                        end,

                                        Content = scope:DarkIconButton({
                                            Icon = Images.Icons_26px.Settings,
                                            LayoutOrder = -10,

                                            [Keys.Tooltip] = "Settings",
                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                            [OnEvent("Activated")] = function()
                                                Actions.ToggleMenu("AutoPlaySettings")
                                            end
                                        })
                                    })
                                end),
                                Sandbox = scope:Computed(function(use, scope: typeof(scope))
                                    if use(mapStates.Gamemode) ~= "Sandbox" then
                                        return
                                    end

                                    return scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 48),
                                        Text = "Sandbox Controls",
                                        TextSize = 22,
                                        Color = Colors.Green,
                                        LayoutOrder = 20,

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("SandboxControls")
                                        end
                                    })
                                end),

                                scope:KeyOf(gamemodeContent, "Buttons")
                            }
                        })
                    }
                }),
                Bottom = scope:Block({
                    Size = scope:Switch(preferredInput)({
                        Default = UDim2.fromScale(1, 1),
                        [Enum.PreferredInput.Touch] = UDim2.fromScale(1, 8)
                    }),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    LayoutOrder = 100,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                })
            }
        })
    })
end
