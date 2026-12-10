local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local RewardProcessor = require(Package.Components.Processors.Reward)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ActButton = require(Package.Components.Base.PrimaryButton.Act),
    FourthGateActButton = require(Package.Components.Menu.MapSelection.FourthGateActButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Menu = require(Package.Components.Base.Menu),
    MapPreview = require(Package.Components.Menu.MapSelection.MapPreview),
    ActSelection = require(Package.Components.Menu.MapSelection.ActSelection),
    ClearStats = require(Package.Components.Menu.MapSelection.ClearStats),
    StarMissions = require(Package.Components.Menu.MapSelection.StarMissions),
    SelectButton = require(Package.Components.Menu.MapSelection.SelectButton),
    AssetBuffsButton = require(Package.Components.Menu.MapSelection.AssetBuffsButton),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton),
    EclipseActButton = require(Package.Components.Menu.MapSelection.EclipseActButton),
    GoldenHourActButton = require(Package.Components.Menu.MapSelection.GoldenHourActButton),
    InfernalCultActButton = require(Package.Components.Menu.MapSelection.InfernalCultActButton),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

export type Properties = {
    MapStates: QueueDataProcessor.State?,
    QueueData: Fusion.UsedAs<Types.QueueData?>,

    Gamemode: Fusion.UsedAs<string>?,
    ViewingGamemode: Fusion.UsedAs<string>?,
    Rewards: Fusion.UsedAs<{ Types.RewardEntry }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HideActs: Fusion.UsedAs<boolean>?,
    HideExtraActs: Fusion.UsedAs<boolean>?,

    OnSelect: ((queueData: Types.QueueData) -> ())?,
    OnMatchmake: ((queueData: Types.QueueData) -> ())?,
    OnClose: (() -> ())?,
    SlotContentConstructor: ((scope: Fusion.Scope<any>, assetStates: RewardProcessor.State) -> any)?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(1200, 720),
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local baseGamemode = props.MapStates and props.MapStates.Gamemode or props.Gamemode
    local parameters = {
        Gamemode = scope:GetState("SelectedGamemode", peek(baseGamemode)),
        MapName = scope:GetState("SelectedMap"),
        ActName = scope:GetState("SelectedAct", "Act 1"),
        Difficulty = scope:GetState("SelectedDifficulty")
    }

    local mapStates: QueueDataProcessor.State = props.MapStates or scope:QueueDataProcessor(parameters)
    local baseMapStates: QueueDataProcessor.State = props.MapStates
        or scope:QueueDataProcessor(Utils.merge(parameters, {
            Gamemode = baseGamemode
        }))
    local hasStarMissions = scope:IsGreaterThan(mapStates.StarMissionCount, 0)

    table.insert(
        scope,
        scope:Observer(mapStates.Difficulties):onBind(function()
            local difficulties = peek(mapStates.Difficulties) or {}
            if not table.find(difficulties, peek(parameters.Difficulty)) then
                parameters.Difficulty:set(difficulties[1])
            end
        end)
    )

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = scope:Fallback(props.Gradient, mapStates.GamemodeGradient)

    -- UI Navigation
    local navigationButton = scope:Value()

    return scope:Menu(Utils.merge(props, {
        Title = props.Title or mapStates.GamemodeDisplayName,
        Gradient = gradient,

        OnClose = function()
            parameters.MapName:set(nil)

            if props.OnClose then
                props.OnClose()
            end
        end,

        [Children] = {
            UINavigation = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.UINavigation) ~= "EnterGamemode" then
                    return
                end

                local navigationQueueData = use(props.QueueData)
                if not navigationQueueData then
                    return
                end

                for key, value in navigationQueueData do
                    local currentValue = use(parameters[key])
                    local navigationValue = use(value)

                    if currentValue ~= navigationValue then
                        return
                    end
                end

                scope:HighlightInput({
                    GuiObjects = { navigationButton }
                })
            end),

            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            PaddedContent = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Acts = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.HideActs) or not use(baseMapStates.HasActs) or props.MapStates then
                            return
                        end

                        return scope:ActSelection({
                            MapStates = baseMapStates,
                            FourthGateStates = props.FourthGateStates,
                            Gamemode = parameters.Gamemode,
                            Gradient = gradient,
                            QueueData = props.QueueData,

                            OnActSelected = function(actName: string, gamemode: string)
                                parameters.ActName:set(actName)
                                parameters.Gamemode:set(gamemode)
                            end,

                            Content = {
                                ExtraStoryActs = scope:Computed(function(use, scope: typeof(scope))
                                    if use(props.HideExtraActs) or use(baseGamemode) ~= "Story" then
                                        return
                                    end

                                    local infiniteStates = scope:QueueDataProcessor({
                                        MapName = parameters.MapName,
                                        Difficulty = parameters.Difficulty,
                                        Gamemode = "Infinite"
                                    })
                                    local masteryStates = scope:QueueDataProcessor({
                                        MapName = parameters.MapName,
                                        Difficulty = parameters.Difficulty,
                                        Gamemode = "Mastery"
                                    })

                                    return {
                                        Infinite = scope:ActButton({
                                            Icon = Images.Icons_26px.Infinity,
                                            Index = 6,
                                            StarMissionKey = infiniteStates.StarMissionKey,
                                            Selected = scope:IsEqual(parameters.Gamemode, "Infinite"),
                                            Locked = scope:Not(infiniteStates.MapUnlocked),
                                            LayoutOrder = 6,
                                            ZIndex = -6,

                                            [OnEvent("Activated")] = function()
                                                parameters.ActName:set("Act 1")
                                                parameters.Gamemode:set("Infinite")
                                            end
                                        }),
                                        Mastery = scope:ActButton({
                                            Text = "M",
                                            Index = 7,
                                            StarMissionKey = masteryStates.StarMissionKey,
                                            Selected = scope:IsEqual(parameters.Gamemode, "Mastery"),
                                            Locked = scope:Not(masteryStates.MapUnlocked),
                                            LayoutOrder = 7,
                                            ZIndex = -7,

                                            [OnEvent("Activated")] = function()
                                                parameters.ActName:set("Act 1")
                                                parameters.Gamemode:set("Mastery")
                                            end
                                        }),
                                        scope:FourthGateActButton({
                                            MapStates = mapStates,
                                            FourthGateStates = props.FourthGateStates,
                                            Selected = scope:IsEqual(parameters.Gamemode, "FourthGate"),
                                            LayoutOrder = -110,
                                            ZIndex = 1,
                                            OnSelect = function(queueData)
                                                parameters.ActName:set(queueData.ActName)
                                                parameters.Difficulty:set(queueData.Difficulty)
                                                parameters.Gamemode:set(queueData.Gamemode)
                                            end
                                        }),
                                        scope:EclipseActButton({
                                            Index = 0,
                                            MapStates = mapStates,
                                            Selected = scope:IsEqual(parameters.Gamemode, "EclipseEvent"),
                                            Locked = scope:Not(masteryStates.MapUnlocked),
                                            LayoutOrder = -100,
                                            ZIndex = 0,

                                            OnCleanup = function()
                                                parameters.Gamemode:set(peek(baseGamemode))
                                            end,
                                            [OnEvent("Activated")] = function()
                                                parameters.ActName:set("Act 1")
                                                parameters.Gamemode:set("EclipseEvent")
                                            end
                                        }),
                                        scope:InfernalCultActButton({
                                            Index = 0,
                                            MapStates = mapStates,
                                            Selected = scope:IsEqual(parameters.Gamemode, "InfernalCult"),
                                            Locked = scope:Not(masteryStates.MapUnlocked),
                                            LayoutOrder = -101,
                                            ZIndex = 0,

                                            OnCleanup = function()
                                                parameters.Gamemode:set(peek(baseGamemode))
                                            end,
                                            [OnEvent("Activated")] = function()
                                                parameters.ActName:set("Act 1")
                                                parameters.Gamemode:set("InfernalCult")
                                            end
                                        }),
                                        scope:GoldenHourActButton({
                                            Index = 0,
                                            MapStates = mapStates,
                                            Selected = scope:IsEqual(parameters.Gamemode, "GoldenHourEvent"),
                                            LayoutOrder = -90,
                                            ZIndex = 0,

                                            OnCleanup = function()
                                                parameters.Gamemode:set(peek(baseGamemode))
                                            end,
                                            [OnEvent("Activated")] = function()
                                                parameters.ActName:set("Act 1")
                                                parameters.Gamemode:set("GoldenHourEvent")
                                            end
                                        })
                                    }
                                end)
                            }
                        })
                    end),
                    Center = scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:MapPreview({
                                Size = UDim2.fromScale(1, 1),
                                MapStates = mapStates,
                                FourthGateStates = props.FourthGateStates,
                                Rewards = props.Rewards,
                                Gradient = gradient,
                                QueueData = props.QueueData,
                                SlotContentConstructor = props.SlotContentConstructor,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            }),
                            Actions = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 10,

                                [Children] = {
                                    Select = scope:Computed(function(use, scope: typeof(scope))
                                        if props.OnSelect then
                                            return navigationButton:set(scope:SelectButton({
                                                MapStates = mapStates,
                                                OnSelect = props.OnSelect
                                            }))
                                        end
                                    end),
                                    Matchmake = scope:Computed(function(use, scope: typeof(scope))
                                        if props.OnMatchmake then
                                            return scope:MatchmakingButton({
                                                MapStates = mapStates,
                                                OnMatchmake = props.OnMatchmake,
                                                LayoutOrder = 10
                                            })
                                        end
                                    end),
                                    AssetBuffs = scope:Computed(function(use, scope: typeof(scope))
                                        if use(mapStates.HasAssetBuffs) then
                                            return scope:AssetBuffsButton({
                                                MapStates = mapStates,
                                                StackOrder = props.StackOrder,
                                                LayoutOrder = 20
                                            })
                                        end
                                    end)
                                }
                            })
                        }
                    })
                }
            }),
            Right = scope:Computed(function(use, scope: typeof(scope))
                if use(hasStarMissions) then
                    return scope:StyledBlock({
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        ClipsDescendants = true,
                        LayoutOrder = 20,

                        Content = {
                            StarMissions = scope:StarMissions({
                                MapStates = mapStates,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            ClearStats = scope:ClearStats({
                                MapStates = mapStates,
                                LayoutOrder = 10
                            })
                        },
                        Styling = scope:RoundFrame({
                            BackgroundTransparency = 0.5,
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = Constants.CornerRadius.Menu,
                            CornerPosition = Vector2.new(1, 1)
                        })
                    })
                end
            end)
        }
    }))
end
