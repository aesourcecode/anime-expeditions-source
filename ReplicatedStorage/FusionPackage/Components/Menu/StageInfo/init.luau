local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    StageInfoProcessor = require(Package.Components.Processors.StageInfo),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    EnemyResistanceInfo = require(Package.Components.Menu.MapSelection.EnemyResistanceInfo),
    EnemyModifierInfo = require(Package.Components.Menu.MapSelection.EnemyModifierInfo),
    GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo),
    TournamentScoreTypeInfo = require(Package.Components.Menu.Tournament.ScoreTypeInfo),
    RaidTotemInfo = require(Package.Components.Menu.Raid.RaidTotemInfo),
    StageInfoCards = require(Package.Components.Menu.StageInfo.StageInfoCards),
    AssetBuffsPrompt = require(Package.Components.Prompts.AssetBuffs)
}

type Properties = {
    Placement: Fusion.UsedAs<"Left" | "Right">,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local mapStates = scope:GameMapProcessor()
    local stageInfoStates = scope:StageInfoProcessor(mapStates)
    local assetBuffStates = scope:AssetBuffsProcessor(mapStates)

    local gameView = ClientData.Game:View(scope)
    local hasDifficulty = scope:IsValid(mapStates.Difficulty)
    local hasMap = scope:IsValid(mapStates.MapName)
    local hasBosses = scope:IsGreaterThan(stageInfoStates.BossCount, 0)
    local hasEnemies = scope:IsGreaterThan(stageInfoStates.EnemyCount, 0)
    local hasEnemyModifiers = scope:IsGreaterThan(stageInfoStates.EnemyModifierCount, 0)
    local hasGameModifiers = scope:IsGreaterThan(stageInfoStates.GameModifierCount, 0)
    local hasEnemyResistances = scope:IsFilled(mapStates.EnemyResistances)

    -- Encounter (set by encounter extensions such as the 4th Gate)
    local encounterName = scope:KeyOf(Dependencies.GameState, "EncounterName")
    local encounterStage = scope:KeyOf(Dependencies.GameState, "EncounterStage")
    local encounterStageCount = scope:KeyOf(Dependencies.GameState, "EncounterStageCount")
    local hasEncounter = scope:IsValid(encounterName)
    local encounterText = scope:Computed(function(use)
        local name = use(encounterName) or ""
        local stage = use(encounterStage)
        local stageCount = use(encounterStageCount)
        if stage and stageCount then
            return `{name} · Stage {stage}/{stageCount}`
        end
        return name
    end)

    -- Membership drives ordering; individual stat changes only update their own label.
    local statKeys = gameView:Keys("SessionStats")
    local statOrder = scope:Computed(function(use)
        local names = {}
        local order = {}

        for stat in use(statKeys) or {} do
            table.insert(names, stat)
        end

        table.sort(names)

        for index, stat in names do
            order[stat] = index
        end

        return table.freeze(order)
    end)

    -- Gamemode Component
    local gamemodeDirectory = scope:ChildOf(Package.Components.Gamemodes, mapStates.Gamemode)
    local gamemodeConstructor = scope:ChildOf(gamemodeDirectory, "StageInfo")

    -- Styling
    local deviceScale = scope:DeviceScale()
    local _guiInset = scope:GuiInset()
    local intro = scope:Intro(20)
    local gradient = Colors.Gradients.BrightYellow

    local initialAnchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0.1, 0.5),
        Default = Vector2.new(0.9, 0.5)
    })
    local anchorPoint = scope:Switch(props.Placement)({
        Right = Vector2.new(0, 0.5),
        Default = Vector2.new(1, 0.5)
    })

    -- Functions
    local function enemyObtained(rowScope, assetName)
        return ClientData.Player:At(rowScope, { "Index", "Enemy" }, assetName):Value("Obtained")
    end

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = scope:Switch(props.Placement)({
                    Default = Enum.HorizontalAlignment.Right,
                    ["Left"] = Enum.HorizontalAlignment.Left
                }),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = scope:Lerp(1, 0.1, intro),
                        BackgroundColor3 = Colors.Black,
                        Active = true,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIGradient" {
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0.25),
                                    NumberSequenceKeypoint.new(0.75, 0),
                                    NumberSequenceKeypoint.new(1, 0)
                                })
                            },
                            scope:New "UIPadding" {
                                PaddingRight = scope:InsetPadding("Right", nil, true)
                            },
                            Header = scope:StyledBlock({
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                        PaddingBottom = UDim.new(0, 16),
                                        PaddingLeft = UDim.new(0.05, 0),
                                        PaddingRight = UDim.new(0.05, 0)
                                    },
                                    scope:GlowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Stage Info",
                                        TextSize = 36,
                                        TextGradient = gradient,
                                        GradientRotation = 90,
                                        StrokeThickness = 3
                                    }),
                                    StageLabel = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasMap) then
                                            return scope:DarkGrayBlock({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                BackgroundTransparency = 1,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 6),

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 6),
                                                        PaddingBottom = UDim.new(0, 6),
                                                        PaddingLeft = UDim.new(0, 18),
                                                        PaddingRight = UDim.new(0, 18)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Compass,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = mapStates.GamemodeGradient,
                                                            Rotation = 90
                                                        }
                                                    }),
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = mapStates.GamemodeDisplayName,
                                                        TextSize = 22,
                                                        TextGradient = mapStates.GamemodeGradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 10
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = mapStates.Label,
                                                        TextSize = 22,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 20
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    DifficultyLabel = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasDifficulty) then
                                            return scope:DarkGrayBlock({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 6),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 4),
                                                        PaddingBottom = UDim.new(0, 4),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Skull,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = mapStates.DifficultyGradient,
                                                            Rotation = 90
                                                        }
                                                    }),
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = scope:Output(
                                                            string.format,
                                                            "%s Difficulty",
                                                            mapStates.Difficulty
                                                        ),
                                                        TextSize = 22,
                                                        TextGradient = mapStates.DifficultyGradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 30
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    EncounterLabel = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasEncounter) then
                                            return scope:DarkGrayBlock({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 6),
                                                LayoutOrder = 20,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 4),
                                                        PaddingBottom = UDim.new(0, 4),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Portal,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = Colors.Gradients.FourthGate,
                                                            Rotation = 90
                                                        }
                                                    }),
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = encounterText,
                                                        TextSize = 22,
                                                        TextGradient = Colors.Gradients.FourthGate,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        ),
                                                        LayoutOrder = 30
                                                    })
                                                }
                                            })
                                        end
                                    end)
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = scope:Lerp(1, 0, intro),
                                    BackgroundColor3 = Colors.DarkerGray,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 1),
                                                NumberSequenceKeypoint.new(0.5, 0),
                                                NumberSequenceKeypoint.new(1, 1)
                                            })
                                        }
                                    }
                                }
                            }),
                            Content = scope:StyledScrollingFrame({
                                Size = UDim2.fromOffset(640, 0),
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder,
                                Padding = UDim.new(0, 24),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                LayoutOrder = 20,

                                Content = {
                                    GamemodeContent = scope:Construct(gamemodeConstructor, {
                                        MapStates = mapStates,
                                        Gradient = gradient
                                    }),

                                    Stats = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        Padding = UDim.new(0, 8),

                                        [Children] = {
                                            scope:GlowTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = "Session Stats",
                                                TextSize = 22,
                                                TextGradient = gradient,
                                                GradientRotation = 90,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            scope:BlackBlock({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingTop = UDim.new(0, 12),
                                                        PaddingBottom = UDim.new(0, 12),
                                                        PaddingLeft = UDim.new(0, 12),
                                                        PaddingRight = UDim.new(0, 12)
                                                    },
                                                    scope:ForPairs(
                                                        statKeys,
                                                        function(_use, scope: typeof(scope), stat: string)
                                                            local value = ClientData.Game
                                                                :At(scope, "SessionStats", stat)
                                                                :Value("")

                                                            return stat,
                                                                scope:GrayLabel({
                                                                    Stat = stat,
                                                                    Value = value,
                                                                    LayoutOrder = scope:KeyOf(statOrder, stat)
                                                                })
                                                        end
                                                    ),
                                                    scope:GrayLabel({
                                                        Stat = "SessionTime",
                                                        Value = gameView:Value("SessionTime"),
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            })
                                        }
                                    }),
                                    DroppedRewards = scope:Computed(function(use, scope: typeof(scope))
                                        if use(stageInfoStates.HasDroppedRewards) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Gained Rewards",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackVirtualScroller({
                                                        Rewards = stageInfoStates.DroppedRewards,
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        ScrollingFrameConstructor = Components.RewardScroller,
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    Rewards = scope:Computed(function(use, scope: typeof(scope))
                                        if use(stageInfoStates.HasRewards) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 20,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Stage Rewards",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackVirtualScroller({
                                                        Rewards = assetBuffStates.BuffedRewards,
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        ScrollingFrameConstructor = Components.RewardScroller,
                                                        LayoutOrder = 10
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    AssetBuffs = scope:Computed(function(use, scope: typeof(scope))
                                        if use(mapStates.HasAssetBuffs) then
                                            -- Functions
                                            local function promptAssetBuffs()
                                                scope:AssetBuffsPrompt({
                                                    AssetBuffStates = assetBuffStates
                                                })
                                            end

                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 25,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Stage Buffs",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        FillDirection = Enum.FillDirection.Horizontal,
                                                        Padding = UDim.new(0, 8),
                                                        Wraps = true,
                                                        LayoutOrder = 10,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:ForPairs(
                                                                scope:StableKeys(assetBuffStates.PossibleAssetBuffs),
                                                                function(use, scope: typeof(scope), buffedStat: string)
                                                                    local statValue = scope:KeyOf(
                                                                        assetBuffStates.CalculatedStats,
                                                                        buffedStat
                                                                    )

                                                                    return buffedStat,
                                                                        scope:GrayLabel({
                                                                            Size = UDim2.new(0.5, -4, 0, 36),
                                                                            Stat = buffedStat,
                                                                            Value = scope:Computed(function(
                                                                                use,
                                                                                scope: typeof(scope)
                                                                            )
                                                                                local statValue = use(statValue) or 0
                                                                                local formattedValue =
                                                                                    Utils.formatNumber(statValue * 100)
                                                                                local prefix = if statValue < 0
                                                                                    then ""
                                                                                    else "+"
                                                                                return `{prefix}{formattedValue}%`
                                                                            end),
                                                                            LayoutOrder = scope:Computed(function(
                                                                                use,
                                                                                scope: typeof(scope)
                                                                            )
                                                                                local statValue = use(statValue) or 0
                                                                                return -statValue
                                                                            end)
                                                                        })
                                                                end
                                                            ),
                                                            scope:PrimaryButton({
                                                                Size = UDim2.new(1, 0, 0, 64),
                                                                Text = "View All Buffs",
                                                                TextSize = 24,
                                                                Gradient = Colors.Gradients.Grey,
                                                                LayoutOrder = 1000000,

                                                                [OnEvent("Activated")] = promptAssetBuffs
                                                            })
                                                        }
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    Bosses = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasBosses) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 30,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Stage Bosses",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackVirtualScroller({
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        LayoutOrder = 10,

                                                        ItemHeight = 100,
                                                        ItemPadding = 8,
                                                        ItemCount = stageInfoStates.BossCount,

                                                        RenderItem = function(
                                                            scope: typeof(scope),
                                                            index: Fusion.UsedAs<number>
                                                        )
                                                            local assetName =
                                                                scope:KeyOf(stageInfoStates.OrderedBossAssets, index)
                                                            local isIndexed = enemyObtained(scope, assetName)
                                                            local assetStates = scope:AssetDataProcessor({
                                                                AssetType = "Enemy",
                                                                Asset = assetName
                                                            })
                                                            local bossInfo =
                                                                scope:KeyOf(stageInfoStates.BossAssetInfo, assetName)
                                                            local rarity = scope:Fallback(
                                                                scope:KeyOf(bossInfo, "Rarity"),
                                                                assetStates.Rarity
                                                            )
                                                            local bossStates = Utils.merge(assetStates, {
                                                                Info = scope:Computed(function(use)
                                                                    return Utils.merge(
                                                                        use(assetStates.Info) or {},
                                                                        use(bossInfo) or {}
                                                                    )
                                                                end),
                                                                Name = scope:Fallback(
                                                                    scope:KeyOf(bossInfo, "DisplayName"),
                                                                    assetStates.Name
                                                                ),
                                                                Rarity = rarity,
                                                                Gradient = scope:Switch(rarity)(
                                                                    Colors.Gradients,
                                                                    Colors.Gradients.White
                                                                )
                                                            })

                                                            return scope:Slot({
                                                                AssetType = "Enemy",
                                                                Asset = assetName,
                                                                AssetStates = bossStates,
                                                                IsIndexed = isIndexed
                                                            })
                                                        end
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    EnemyIndex = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasEnemies) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 40,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Enemy Index",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackVirtualScroller({
                                                        ScrollingDirection = Enum.ScrollingDirection.X,
                                                        LayoutOrder = 10,

                                                        ItemHeight = 100,
                                                        ItemPadding = 8,
                                                        ItemCount = stageInfoStates.EnemyCount,

                                                        RenderItem = function(
                                                            scope: typeof(scope),
                                                            index: Fusion.UsedAs<number>
                                                        )
                                                            local assetName =
                                                                scope:KeyOf(stageInfoStates.OrderedAssets, index)

                                                            local isUnlocked = enemyObtained(scope, assetName)
                                                            local isHidden = scope:Not(isUnlocked)

                                                            return scope:Slot({
                                                                AssetType = "Enemy",
                                                                Asset = assetName,
                                                                IsIndexed = isUnlocked,
                                                                Hidden = isHidden,
                                                                Disabled = isHidden
                                                            })
                                                        end
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    RaidTotem = scope:Computed(function(use, scope: typeof(scope))
                                        if use(mapStates.Gamemode) == "Raid" then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 45,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Raid Totem",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = 10,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:RaidTotemInfo({
                                                                Size = UDim2.fromScale(1, 0),
                                                                MapStates = mapStates
                                                            })
                                                        }
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    Tournament = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasEnemyResistances) then
                                            return
                                        end

                                        return {
                                            Scoring = scope:Computed(function(use, scope: typeof(scope))
                                                if use(mapStates.Gamemode) ~= "Tournament" then
                                                    return
                                                end

                                                local tournamentId = scope:KeyOf(mapStates.Parameters, "TournamentId")
                                                local tournamentStates = scope:TournamentProcessor({
                                                    TournamentId = tournamentId
                                                })

                                                return scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 5,

                                                    [Children] = {
                                                        scope:GlowTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = "Scoring Condition",
                                                            TextSize = 22,
                                                            TextGradient = gradient,
                                                            GradientRotation = 90,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        }),
                                                        scope:BlackBlock({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Padding = UDim.new(0, 8),
                                                            LayoutOrder = 10,

                                                            Content = {
                                                                scope:New "UIPadding" {
                                                                    PaddingTop = UDim.new(0, 12),
                                                                    PaddingBottom = UDim.new(0, 12),
                                                                    PaddingLeft = UDim.new(0, 12),
                                                                    PaddingRight = UDim.new(0, 12)
                                                                },
                                                                scope:TournamentScoreTypeInfo({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    ScoreType = tournamentStates.ScoreType,
                                                                    Gradient = tournamentStates.Gradient
                                                                })
                                                            }
                                                        })
                                                    }
                                                })
                                            end),
                                            Resistances = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(hasEnemyResistances) then
                                                    return
                                                end

                                                return scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 70,

                                                    [Children] = {
                                                        scope:GlowTextLabel({
                                                            AutomaticSize = Enum.AutomaticSize.XY,
                                                            Text = "Enemy Resistances",
                                                            TextSize = 22,
                                                            TextGradient = gradient,
                                                            GradientRotation = 90,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.ExtraBold
                                                            )
                                                        }),
                                                        scope:BlackBlock({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Padding = UDim.new(0, 8),
                                                            LayoutOrder = 10,

                                                            Content = {
                                                                scope:New "UIPadding" {
                                                                    PaddingTop = UDim.new(0, 12),
                                                                    PaddingBottom = UDim.new(0, 12),
                                                                    PaddingLeft = UDim.new(0, 12),
                                                                    PaddingRight = UDim.new(0, 12)
                                                                },
                                                                scope:ForPairs(
                                                                    scope:StableKeys(mapStates.EnemyResistances),
                                                                    function(
                                                                        use,
                                                                        scope: typeof(scope),
                                                                        resistanceType: string
                                                                    )
                                                                        local resistanceAmount = scope:KeyOf(
                                                                            mapStates.EnemyResistances,
                                                                            resistanceType
                                                                        )

                                                                        return resistanceType,
                                                                            scope:EnemyResistanceInfo({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                ResistanceType = resistanceType,
                                                                                ResistanceAmount = resistanceAmount,
                                                                                LayoutOrder = scope:Computed(function(
                                                                                    use,
                                                                                    scope: typeof(scope)
                                                                                )
                                                                                    local value = use(resistanceAmount)
                                                                                        or 100
                                                                                    return -value
                                                                                end)
                                                                            })
                                                                    end
                                                                )
                                                            }
                                                        })
                                                    }
                                                })
                                            end)
                                        }
                                    end),
                                    EnemyModifiers = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasEnemyModifiers) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 50,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Enemy Modifiers",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = 10,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:ForPairs(
                                                                scope:StableKeys(stageInfoStates.OrderedEnemyModifiers),
                                                                function(use, scope: typeof(scope), index: number)
                                                                    local modifier = scope:KeyOf(
                                                                        stageInfoStates.OrderedEnemyModifiers,
                                                                        index
                                                                    )

                                                                    return index,
                                                                        scope:EnemyModifierInfo({
                                                                            Size = UDim2.fromScale(1, 0),
                                                                            Modifier = modifier,
                                                                            LayoutOrder = index
                                                                        })
                                                                end
                                                            )
                                                        }
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    GameModifiers = scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasGameModifiers) then
                                            return scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 60,

                                                [Children] = {
                                                    scope:GlowTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = "Game Modifiers",
                                                        TextSize = 22,
                                                        TextGradient = gradient,
                                                        GradientRotation = 90,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    }),
                                                    scope:BlackBlock({
                                                        Size = UDim2.fromScale(1, 0),
                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                        Padding = UDim.new(0, 8),
                                                        LayoutOrder = 10,

                                                        Content = {
                                                            scope:New "UIPadding" {
                                                                PaddingTop = UDim.new(0, 12),
                                                                PaddingBottom = UDim.new(0, 12),
                                                                PaddingLeft = UDim.new(0, 12),
                                                                PaddingRight = UDim.new(0, 12)
                                                            },
                                                            scope:ForPairs(
                                                                scope:StableKeys(stageInfoStates.OrderedGameModifiers),
                                                                function(use, scope: typeof(scope), index: number)
                                                                    local modifier = scope:KeyOf(
                                                                        stageInfoStates.OrderedGameModifiers,
                                                                        index
                                                                    )
                                                                    local value = scope:KeyOf(
                                                                        stageInfoStates.GameModifiers,
                                                                        modifier
                                                                    )

                                                                    return index,
                                                                        scope:GameModifierInfo({
                                                                            Size = UDim2.fromScale(1, 0),
                                                                            Modifier = modifier,
                                                                            Value = value,
                                                                            LayoutOrder = index
                                                                        })
                                                                end
                                                            )
                                                        }
                                                    })
                                                }
                                            })
                                        end
                                    end),
                                    scope:StageInfoCards({})
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Footer = scope:Block({
                                Size = UDim2.fromOffset(640, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Position = UDim2.fromScale(0, 1),
                                AnchorPoint = Vector2.yAxis,
                                BackgroundTransparency = scope:Lerp(1, 0, intro),
                                BackgroundColor3 = Colors.DarkerGray,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),
                                ClipsDescendants = true,
                                LayoutOrder = 30,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.5, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    },
                                    SessionRewards = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Gradient = gradient,
                                        Text = "Session Rewards",
                                        TextSize = 22,
                                        LayoutOrder = 2,

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("SessionRewards")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }),
                                    Close = scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 64),
                                        Color = Colors.Gray,
                                        Text = "Close",
                                        TextSize = 24,
                                        LayoutOrder = scope:Computed(function(use, scope: typeof(scope))
                                            local placement = use(props.Placement) or "Right"
                                            return if placement == "Right" then 1 else 3
                                        end),

                                        [OnEvent("Activated")] = function()
                                            Actions.ToggleMenu("StageInfo")
                                        end,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    })
                                }
                            })
                        }
                    })
                }
            })
        }
    })
end
