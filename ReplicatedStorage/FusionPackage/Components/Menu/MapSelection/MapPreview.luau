local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MapProcessor = require(Package.Components.Processors.Map)
local RewardProcessor = require(Package.Components.Processors.Reward)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    ActUnlockProcessor = require(Package.Components.Processors.ActUnlock),
    ActUnlockHint = require(Package.Components.Menu.MapSelection.ActUnlockHint),
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DifficultyButton = require(Package.Components.Base.Button.Difficulty),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    GameModifierIcon = require(Package.Components.Icons.GameModifier),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    EnemyResistanceIcon = require(Package.Components.Icons.EnemyResistance),
    ImageRain = require(Package.Components.Effects.ImageRain),
    EclipseEffect = require(Package.Components.Effects.EclipseEffect),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StageHeader = require(Package.Components.Menu.MapSelection.StageHeader),
    BossPreview = require(Package.Components.Menu.MapSelection.BossPreview),
    GameModifierInfo = require(Package.Components.Menu.MapSelection.GameModifierInfo),
    RaidTotemInfo = require(Package.Components.Menu.Raid.RaidTotemInfo),
    AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs),
    StageInfoProcessor = require(Package.Components.Processors.StageInfo)
}

type Properties = StyledBlock.Properties & {
    MapStates: MapProcessor.State,
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }>?,
    QueueData: Fusion.UsedAs<Types.QueueData?>,
    GoldenHourMap: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    SlotContentConstructor: ((scope: Fusion.Scope<any>, assetStates: RewardProcessor.State) -> any)?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 32)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates: MapProcessor.State = props.MapStates
    local unlockStates = scope:ActUnlockProcessor(mapStates)
    local selectedDifficulty = scope:GetState("SelectedDifficulty")

    local stageInfoStates = scope:StageInfoProcessor(mapStates)
    local assetBuffStates = scope:AssetBuffsProcessor(Utils.merge(mapStates, {
        Rewards = props.Rewards
    }))

    local hasRewards = scope:IsFilled(assetBuffStates.BuffedRewards)
    local hasDifficulties = scope:IsGreaterThan(scope:Length(mapStates.Difficulties), 1)
    local hasGameModifiers = scope:IsFilled(mapStates.GameModifiers)
    local hasEnemyResistances = scope:IsFilled(mapStates.EnemyResistances)
    local hasEnemyModifiers = scope:IsFilled(stageInfoStates.EnemyModifiers)
    local hasModifiers = scope:Or(hasGameModifiers, hasEnemyResistances, hasEnemyModifiers)
    local hasTeamPreset = scope:IsFilled(mapStates.TeamPreset)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = scope:Fallback(props.Gradient, mapStates.GamemodeGradient)
    local isEclipse = scope:IsEqual(mapStates.Gamemode, "EclipseEvent")
    local isGoldenHour = scope:IsEqual(mapStates.Gamemode, "GoldenHourEvent")

    table.insert(
        scope,
        scope:Observer(mapStates.ActName):onChange(function()
            intro:setPosition(0)
        end)
    )
    table.insert(
        scope,
        scope:Observer(mapStates.Gamemode):onChange(function()
            intro:setPosition(0)
        end)
    )

    -- Keep the lower stage details anchored without feeding the canvas height back into
    -- the gap.
    local scrollingFrame = scope:Value()
    local windowSize = scope:PropertyOf(scrollingFrame, "AbsoluteWindowSize")
    local headerSize = scope:Value(Vector2.zero)
    local detailsSize = scope:Value(Vector2.zero)
    local deviceScale = scope:DeviceScale()

    -- UI Navigation
    local navigationButton = scope:Value()
    local navigationMapName = scope:KeyOf(props.QueueData, "MapName")
    local navigationDifficulty = scope:KeyOf(props.QueueData, "Difficulty")

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            UINavigation = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.UINavigation) ~= "EnterGamemode" then
                    return
                end
                if use(navigationMapName) ~= use(mapStates.MapName) then
                    return
                end

                local navigationDifficulty = use(navigationDifficulty) or use(mapStates.Difficulty)
                local selectedDifficulty = use(mapStates.Difficulty)
                if navigationDifficulty == selectedDifficulty then
                    return
                end

                scope:HighlightInput({
                    GuiObjects = { navigationButton }
                })
            end),

            scope:DarkGrayScrollingFrame({
                Size = UDim2.fromScale(1, 1),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollingFrame = scrollingFrame,
                BackgroundTransparency = 1,
                PaddingTop = UDim.new(),
                PaddingBottom = UDim.new(),
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                Padding = UDim.new(),
                InactiveScrollingDirection = Enum.ScrollingDirection.X,
                Intro = 1,

                Content = {
                    TopPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        BackgroundTransparency = 1,
                        LayoutOrder = -10000
                    },
                    BottomPadding = scope:New "Frame" {
                        Size = UDim2.fromOffset(0, 12),
                        BackgroundTransparency = 1,
                        LayoutOrder = 10000
                    },
                    HeaderContent = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 12),

                        [Out("AbsoluteSize")] = headerSize,
                        [Children] = {
                            props.Content,
                            Header = scope:StageHeader({
                                Header = mapStates.GamemodeDisplayName,
                                Title = mapStates.Label,
                                Subtitle = mapStates.DifficultyLabel,
                                Gradient = mapStates.GamemodeGradient,
                                SubtitleGradient = mapStates.DifficultyGradient
                            }),
                            EntryRequirement = scope:Computed(function(use, scope: typeof(scope))
                                if
                                    not mapStates.EntryRequirement or not use(mapStates.EntryRequirement.HasRequirement)
                                then
                                    return
                                end
                                return scope:ActUnlockHint({
                                    RequirementStates = mapStates.EntryRequirement,
                                    LayoutOrder = 3
                                })
                            end),
                            Unlock = scope:Computed(function(use, scope: typeof(scope))
                                if not use(unlockStates.HasUnlock) or use(unlockStates.Unlocked) then
                                    return nil
                                end
                                return scope:ActUnlockHint({
                                    UnlockStates = unlockStates,
                                    Gradient = gradient,
                                    LayoutOrder = 3
                                })
                            end),
                            Difficulties = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasDifficulties) then
                                    local difficulties = scope:Fallback(mapStates.Difficulties, {})

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 5,

                                        [Children] = {
                                            Label = scope:FlowLabel({
                                                Size = UDim2.new(),
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Icon = Images.Icons_26px.Skull,
                                                Text = "Difficulties",
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            Buttons = scope:Block({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 8),
                                                LayoutOrder = 10,
                                                ZIndex = 10,

                                                [Children] = scope:ForPairs(difficulties, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    difficulty: string
                                                )
                                                    local isSelected = scope:IsEqual(mapStates.Difficulty, difficulty)
                                                    local button = scope:DifficultyButton({
                                                        Difficulty = difficulty,
                                                        Selected = isSelected,

                                                        [OnEvent("Activated")] = function()
                                                            selectedDifficulty:set(difficulty)
                                                        end
                                                    })

                                                    -- UI Navigation
                                                    local function updateNavigationButton()
                                                        local navigationDifficulty = peek(navigationDifficulty)

                                                        if navigationDifficulty == difficulty then
                                                            navigationButton:set(button)
                                                        end
                                                    end
                                                    scope:Observer(navigationDifficulty):onBind(updateNavigationButton)

                                                    return index, button
                                                end)
                                            })
                                        }
                                    })
                                end
                            end)
                        }
                    }),
                    FlexibleGap = scope:New "Frame" {
                        Size = scope:Computed(function(use)
                            local window = use(windowSize) or Vector2.zero
                            local header = use(headerSize)
                            local details = use(detailsSize)
                            local availableHeight = (window.Y - header.Y - details.Y) / use(deviceScale) - 24
                            return UDim2.fromOffset(0, math.max(12, availableHeight))
                        end),
                        BackgroundTransparency = 1,
                        LayoutOrder = 10
                    },
                    Wrapped = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 12),
                        Wraps = true,
                        LayoutOrder = 100,

                        [Out("AbsoluteSize")] = detailsSize,
                        [Children] = {
                            Modifiers = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasModifiers) then
                                    local orderedGameModifiers = scope:OrderedKeys(mapStates.GameModifiers)
                                    local orderedEnemyModifiers = scope:OrderedKeys(stageInfoStates.EnemyModifiers)

                                    return scope:Block({
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 60,

                                        [Children] = {
                                            Label = scope:FlowLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Icon = Images.Icons_26px.Stats,
                                                Text = "Stage Effects",
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            Content = scope:Block({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Wraps = true,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:ForPairs(
                                                        scope:StableKeys(orderedGameModifiers),
                                                        function(use, scope: typeof(scope), index: number)
                                                            local modifier = scope:KeyOf(orderedGameModifiers, index)
                                                            local value = scope:KeyOf(mapStates.GameModifiers, modifier)

                                                            return modifier,
                                                                scope:GameModifierIcon({
                                                                    Size = UDim2.fromOffset(64, 64),
                                                                    Modifier = modifier,
                                                                    Value = value,
                                                                    Gradient = gradient,
                                                                    HasTooltip = true,
                                                                    LayoutOrder = index
                                                                })
                                                        end
                                                    ),
                                                    scope:ForPairs(
                                                        scope:StableKeys(orderedEnemyModifiers),
                                                        function(use, scope: typeof(scope), index: number)
                                                            local modifier = scope:KeyOf(orderedEnemyModifiers, index)

                                                            return modifier,
                                                                scope:EnemyModifierIcon({
                                                                    Size = UDim2.fromOffset(64, 64),
                                                                    Modifier = modifier,
                                                                    HasTooltip = true,
                                                                    LayoutOrder = 10000 + index
                                                                })
                                                        end
                                                    ),
                                                    scope:ForPairs(
                                                        scope:StableKeys(mapStates.EnemyResistances),
                                                        function(use, scope: typeof(scope), resistance: string)
                                                            local value =
                                                                scope:KeyOf(mapStates.EnemyResistances, resistance)

                                                            return resistance,
                                                                scope:EnemyResistanceIcon({
                                                                    Size = UDim2.fromOffset(64, 64),
                                                                    ResistanceType = resistance,
                                                                    ResistanceAmount = value,
                                                                    HasTooltip = true,
                                                                    LayoutOrder = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        local value = use(value) or 100
                                                                        return 20000 - value
                                                                    end)
                                                                })
                                                        end
                                                    )
                                                }
                                            })
                                        }
                                    })
                                end
                            end),
                            TeamPreset = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasTeamPreset) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 65,

                                        [Children] = {
                                            Label = scope:FlowLabel({
                                                Size = UDim2.new(),
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Icon = Images.Icons_26px.Stats,
                                                Text = "Preset Team",
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            Content = scope:Block({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 8),
                                                Wraps = true,
                                                LayoutOrder = 10,

                                                [Children] = {
                                                    scope:ForPairs(scope:StableKeys(mapStates.TeamPreset), function(
                                                        use,
                                                        scope: typeof(scope),
                                                        slotIndex: string
                                                    )
                                                        local presetData = scope:KeyOf(mapStates.TeamPreset, slotIndex)
                                                        local maxLevel = Dependencies.Information.UnitLevelInfo.MaxLevel

                                                        return slotIndex,
                                                            scope:Slot({
                                                                Size = UDim2.fromOffset(100, 100),
                                                                AssetType = "Unit",
                                                                Asset = scope:KeyOf(presetData, "Asset"),
                                                                Data = scope:Merge(
                                                                    presetData,
                                                                    scope:Computed(function(use, scope: typeof(scope))
                                                                        return {
                                                                            Level = use(maxLevel)
                                                                        }
                                                                    end)
                                                                ),
                                                                DisplayType = "Inventory",
                                                                LayoutOrder = tonumber(slotIndex)
                                                            })
                                                    end)
                                                }
                                            })
                                        }
                                    })
                                end
                            end),
                            RaidTotem = scope:Computed(function(use, scope: typeof(scope))
                                if use(mapStates.Gamemode) == "Raid" then
                                    return scope:RaidTotemInfo({
                                        MapStates = mapStates,
                                        LayoutOrder = 90
                                    })
                                end
                            end),
                            Rewards = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasRewards) then
                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Padding = UDim.new(0, 8),
                                        LayoutOrder = 100,

                                        [Children] = {
                                            Label = scope:FlowLabel({
                                                Icon = Images.Icons_26px.Gift,
                                                Text = "Rewards",
                                                TextSize = 20,
                                                TextGradient = gradient,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                            }),
                                            Slots = scope:DarkGrayVirtualScroller({
                                                BackgroundTransparency = 0.5,
                                                Rewards = assetBuffStates.BuffedRewards,
                                                ScrollingDirection = Enum.ScrollingDirection.X,
                                                ScrollingFrameConstructor = Components.RewardScroller,
                                                SlotContentConstructor = props.SlotContentConstructor,
                                                Intro = intro,
                                                LayoutOrder = 10
                                            })
                                        }
                                    })
                                end
                            end)
                        }
                    })
                }
            })
        },
        Styling = {
            props.Styling,

            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = scope:Fallback(mapStates.PreviewImage, ""),
                ImageTransparency = 0.25,
                ScaleType = Enum.ScaleType.Crop,
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UIGradient" {
                        Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0, Colors.White),
                            ColorSequenceKeypoint.new(1, Colors.Black)
                        }),
                        Rotation = 90
                    },
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 8)
                    },
                    scope:BossPreview({
                        MapStates = mapStates,
                        Position = scope:Switch(mapStates.Gamemode)({
                            KaijuEvent = UDim2.fromScale(0.2, 0.05),
                            SoulFurnace = UDim2.fromScale(0.2, 0.05)
                        }),
                        FitModel = scope:Switch(mapStates.Gamemode)({
                            KaijuEvent = true
                        }),
                        FitModelScale = scope:Switch(mapStates.Gamemode)({
                            KaijuEvent = 0.65
                        }),
                        ZIndex = 10
                    }),
                    Eclipse = scope:Computed(function(use, scope: typeof(scope))
                        if not use(isEclipse) then
                            return
                        end

                        local intro = scope:Intro(4)

                        return {
                            scope:EclipseEffect({
                                Size = UDim2.fromOffset(320, 320),
                                Position = UDim2.fromScale(1, 0),
                                AnchorPoint = Vector2.new(1, 0),
                                ZIndex = 5
                            }),
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = scope:Lerp(1, 0.5, intro),

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                        }
                    end),

                    IsGoldenHour = scope:Computed(function(use, scope: typeof(scope))
                        if not use(isGoldenHour) then
                            return
                        end

                        local intro = scope:Intro(12)

                        return {
                            scope:ImageRain({
                                Image = "rbxassetid://135239612382433",
                                ParticleSize = 48
                            }),
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = scope:Lerp(1, 0.5, intro),

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    },
                                    scope:New "UIGradient" {
                                        Color = Colors.Gradients.BrightYellow,
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = 90
                                    }
                                }
                            })
                        }
                    end)
                }
            },
            scope:Stroke({
                Thickness = 4,
                Inset = 4,
                Color = Colors.White,
                Transparency = 0.95,
                CornerRadius = UDim.new(0, 8),
                ZIndex = 10
            })
        },
        Overlay = {
            props.Overlay,

            Transition = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = intro
            }
        }
    }))
end
