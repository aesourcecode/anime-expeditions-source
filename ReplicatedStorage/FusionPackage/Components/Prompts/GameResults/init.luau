local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    ActUnlockProcessor = require(Package.Components.Processors.ActUnlock),
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    Stroke = require(Package.Components.Base.Stroke),
    RewardGrid = require(Package.Components.Base.VirtualGrid.Rewards),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    Ring = require(Package.Components.Effects.Flipbook.Ring),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    AssetSelectionPrompt = require(Package.Components.Prompts.AssetSelection),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    RewardProcessor = require(Package.Components.Processors.Reward),
    StatLabel = require(script.StatLabel),
    IconLabel = require(script.IconLabel),
    BlackLabel = require(script.BlackLabel),
    UnitExpDisplay = require(script.UnitExpDisplay)
}

type Properties = {
    ResultData: Fusion.UsedAs<{
        Victory: boolean,
        Rewards: {},
        TotalTime: number,
        RestartDisabled: boolean?,
        GainedUnitExp: { [string]: { UnitID: Types.UnitID, EXP: number } },

        MapName: string,
        ActName: string,
        Gamemode: string,
        Difficulty: string
    }>,

    OnClose: (() -> nil)?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local isVictory = scope:KeyOf(props.ResultData, "Victory")
    local partyStates = scope:PartyDataProcessor({
        PartyData = Dependencies.PartyData
    })

    local gradient = scope:Computed(function(use, scope: typeof(scope))
        local isVictory = use(isVictory)
        if isVictory then
            return Colors.Gradients.BrightBlue
        end
        return Colors.Gradients.BrightRed
    end)

    return scope:PromptMenu({
        Size = UDim2.fromOffset(1240, 720),
        AutomaticSize = Enum.AutomaticSize.None,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = scope:Computed(function(use, scope: typeof(scope))
            local isVictory = use(isVictory)
            if isVictory then
                return "Victory"
            end
            return "Defeat"
        end),
        Gradient = gradient,
        SinkInput = false,
        HideUI = props.HideUI,
        UniqueID = "GameResults",
        StackOrder = 5,
        Parent = props.Parent,

        OnClose = props.OnClose,

        HeaderChildren = {},

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            local hasNextStage = scope:KeyOf(props.ResultData, "HasNextStage")
            local isRestartDisabled = scope:KeyOf(props.ResultData, "RestartDisabled")
            local gainedRewards = scope:KeyOf(props.ResultData, "Rewards")
            local gainedUnitExp = scope:KeyOf(props.ResultData, "GainedUnitExp")

            local mapStates = scope:QueueDataProcessor(props.ResultData)
            local _hasDifficulty = scope:IsValid(mapStates.Difficulty)
            local canPlayNextStage =
                scope:And(isVictory, mapStates.NextAllowed, hasNextStage, mapStates.NextStageUnlocked)
            local nextActName = scope:Computed(function(use)
                local maps = use(Dependencies.Information).Maps
                return maps:GetNextActName(use(mapStates.Gamemode), use(mapStates.MapName), use(mapStates.ActName))
            end)
            local nextUnlock = scope:ActUnlockProcessor({
                Gamemode = mapStates.Gamemode,
                MapName = mapStates.MapName,
                ActName = nextActName
            })

            -- The tutorial match only leads back to the lobby, where the next lessons
            -- run.
            local gamemode = scope:KeyOf(props.ResultData, "Gamemode")
            local isTutorial = scope:Computed(function(use)
                return use(gamemode) == TutorialSteps.Match.Gamemode
            end)
            local lobbyButton = scope:Value()

            local function onNextStage()
                if not peek(canPlayNextStage) then
                    return
                end
                Actions.GameNext()
            end

            local expSlots = scope:Computed(function(use, scope: typeof(scope))
                local gainedUnitExp = use(gainedUnitExp) or {}
                local output = {}

                for slotIndex, slotData in gainedUnitExp do
                    local unitId = slotData.UnitID
                    if not unitId then
                        continue
                    end

                    table.insert(output, slotIndex)
                end
                table.sort(output)
                return output
            end)

            -- Functions
            local function promptPortalSelection()
                scope:AssetSelectionPrompt({
                    Title = "Portal Selection",
                    AssetType = "Portal",
                    Gradient = Constants.GamemodeGradients.Portal,

                    OnSelect = function(portalId: string)
                        Actions.SendGameRequest("SelectPortal", portalId)
                    end
                })
            end

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,

                [Children] = {
                    Left = scope:RoundFrame({
                        Size = UDim2.fromScale(0.7, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0, 1),

                        DirectChildren = {
                            Content = scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 12),

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    MapPreview = scope:GamemodeBanner({
                                        MapStates = mapStates,
                                        ImageTransparency = 0,
                                        PaddingLeft = UDim.new(0, 24),
                                        PaddingRight = UDim.new(0, 24),
                                        PaddingTop = UDim.new(0, 48),
                                        PaddingBottom = UDim.new(0, 48),
                                        CornerRadius = UDim.new(),

                                        Styling = scope:Frame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 0,
                                            ZIndex = 10,

                                            [Children] = scope:New "UIGradient" {
                                                Transparency = NumberSequence.new(1, 0),
                                                Rotation = 90
                                            }
                                        })
                                    }),
                                    scope:FlowLabel({
                                        Text = "Game Stats",
                                        Icon = Images.Icons_26px.Stats,
                                        TextGradient = scope:ScrollingGradient({
                                            ColorSequence = Colors.Gradients.BrightBlue,
                                            Keypoints = 3
                                        }),
                                        LayoutOrder = 5,

                                        [Children] = scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 4),
                                            PaddingBottom = UDim.new(0, 4),
                                            PaddingLeft = UDim.new(0, 20),
                                            PaddingRight = UDim.new(0, 20)
                                        }
                                    }),
                                    Stats = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                        Padding = UDim.new(0, 8),
                                        Wraps = true,
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:ForPairs(
                                                { "TotalTime", "TotalYen", "TotalKills", "TotalDamage" },
                                                function(use, scope: typeof(scope), index: number, stat: string)
                                                    local value = scope:KeyOf(props.ResultData, stat)

                                                    return index,
                                                        scope:StatLabel({
                                                            Size = UDim2.new(0.5, -4, 0, 24),
                                                            Stat = stat,
                                                            Value = value,
                                                            LayoutOrder = index
                                                        })
                                                end
                                            )
                                        }
                                    }),
                                    scope:FlowLabel({
                                        Text = "Gained Rewards",
                                        Icon = Images.Icons_26px.Gift,
                                        TextGradient = scope:ScrollingGradient({
                                            ColorSequence = Colors.Gradients.Cyan,
                                            Keypoints = 3
                                        }),
                                        LayoutOrder = 15,

                                        [Children] = scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 4),
                                            PaddingBottom = UDim.new(0, 4),
                                            PaddingLeft = UDim.new(0, 20),
                                            PaddingRight = UDim.new(0, 20)
                                        }
                                    }),
                                    Rewards = scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Vertical,
                                        LayoutOrder = 20,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            scope:DarkGrayVirtualGrid({
                                                Rewards = gainedRewards,
                                                ItemHeight = 99,
                                                ItemPadding = 12,
                                                CornerRadius = UDim.new(0, 6),
                                                Throttled = true,
                                                ScrollingFrameConstructor = Components.RewardGrid
                                            })
                                        }
                                    }),
                                    NextUnlock = scope:Computed(function(use, scope: typeof(scope))
                                        if
                                            not use(isVictory)
                                            or not use(nextUnlock.HasUnlock)
                                            or use(nextUnlock.Unlocked)
                                        then
                                            return nil
                                        end
                                        return scope:BlackBlock({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            LayoutOrder = 45,
                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 8),
                                                    PaddingBottom = UDim.new(0, 8)
                                                },
                                                scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = nextUnlock.ResultRequirement,
                                                    [Keys.Tooltip] = nextUnlock.RequirementTooltip,
                                                    TextSize = 16,
                                                    TextWrapped = true,
                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium)
                                                })
                                            }
                                        })
                                    end),
                                    Bottom = scope:Block({
                                        Size = UDim2.new(1, 0, 0, 72),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 12),
                                        LayoutOrder = 50,

                                        [Children] = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 12),
                                                PaddingRight = UDim.new(0, 12)
                                            },
                                            Next = scope:Computed(function(use, scope: typeof(scope))
                                                if use(canPlayNextStage) then
                                                    return scope:PrimaryButton({
                                                        Size = UDim2.new(0, 0, 1, 0),
                                                        Gradient = Colors.Gradients.Green,
                                                        Text = scope:Switch(mapStates.Gamemode)({
                                                            Default = "Next Stage",
                                                            TowerOfGod = "Next Floor"
                                                        }),
                                                        TextSize = 24,
                                                        LayoutOrder = 10,

                                                        [OnEvent("Activated")] = onNextStage
                                                    })
                                                end
                                            end),
                                            Restart = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(isRestartDisabled) then
                                                    return scope:PrimaryButton({
                                                        Size = UDim2.new(0, 0, 1, 0),
                                                        Gradient = Colors.Gradients.Yellow,
                                                        Text = scope:Switch(mapStates.Gamemode)({
                                                            Default = "Repeat Stage",
                                                            TowerOfGod = "Repeat Floor"
                                                        }),
                                                        TextSize = 24,
                                                        LayoutOrder = 20,

                                                        [OnEvent("Activated")] = function()
                                                            Actions.GameRestart(true)
                                                        end
                                                    })
                                                end
                                            end),
                                            SelectPortal = scope:Computed(function(use, scope: typeof(scope))
                                                if use(mapStates.Gamemode) ~= "Portal" then
                                                    return
                                                end

                                                return scope:PrimaryButton({
                                                    Size = UDim2.new(0, 0, 1, 0),
                                                    Gradient = Constants.GamemodeGradients.Portal,
                                                    Text = "Select Portal",
                                                    TextSize = 24,
                                                    Disabled = scope:Not(partyStates.IsLeader),
                                                    LayoutOrder = 25,

                                                    [OnEvent("Activated")] = promptPortalSelection
                                                })
                                            end),
                                            Party = scope:Computed(function(use, scope: typeof(scope))
                                                if use(isTutorial) then
                                                    return
                                                end

                                                return scope:PrimaryButton({
                                                    Size = UDim2.new(0, 0, 1, 0),
                                                    Gradient = Colors.Gradients.Purple,
                                                    Text = "View Party",
                                                    TextSize = 24,
                                                    LayoutOrder = 30,

                                                    [OnEvent("Activated")] = function()
                                                        Actions.ToggleMenu("Play", true)
                                                    end
                                                })
                                            end),
                                            Lobby = scope:Computed(function(use, scope: typeof(scope))
                                                if use(isTutorial) then
                                                    return lobbyButton:set(scope:PrimaryButton({
                                                        Size = UDim2.new(0, 0, 1, 0),
                                                        Gradient = Colors.Gradients.Red,
                                                        Icon = Images.Icons_26px.Exit,
                                                        Text = "Return to Lobby",
                                                        TextSize = 24,
                                                        Alignment = "Center",
                                                        LayoutOrder = 40,

                                                        [OnEvent("Activated")] = function()
                                                            Actions.GameReturnLobby(true)
                                                        end
                                                    }))
                                                end

                                                return scope:PrimaryButton({
                                                    Size = UDim2.fromScale(1, 1),
                                                    Gradient = Colors.Gradients.Red,
                                                    Icon = Images.Icons_26px.Exit,
                                                    TextSize = 24,
                                                    LayoutOrder = 40,

                                                    [Keys.Tooltip] = "Back to Lobby",
                                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                                    [OnEvent("Activated")] = function()
                                                        Actions.GameReturnLobby(true)
                                                    end,

                                                    [Children] = {
                                                        scope:New "UIAspectRatioConstraint" {
                                                            AspectRatio = 1.25
                                                        },
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.None
                                                        }
                                                    }
                                                })
                                            end),
                                            Guide = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(isTutorial) then
                                                    return
                                                end

                                                scope:HighlightInput({
                                                    GuiObjects = { lobbyButton }
                                                })
                                            end)
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    Divider = scope:New "Frame" {
                        Size = UDim2.new(0, 3, 1, 0),
                        BackgroundTransparency = 0.5,
                        BackgroundColor3 = Colors.Black,
                        LayoutOrder = 10,
                        ZIndex = -10
                    },
                    Right = scope:New "Frame" {
                        Size = UDim2.fromScale(0, 1),
                        BackgroundTransparency = 1,
                        LayoutOrder = 20,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Content = scope:DarkGrayScrollingFrame({
                                StrokeTransparency = 1,
                                BackgroundTransparency = 1,
                                Content = {
                                    scope:ForPairs(
                                        expSlots,
                                        function(use, scope: typeof(scope), index: number, slotIndex: string)
                                            local slotData = scope:KeyOf(gainedUnitExp, slotIndex)
                                            local unitId = scope:KeyOf(slotData, "UnitID")
                                            local gainedExp = scope:KeyOf(slotData, "EXP")

                                            return index,
                                                scope:UnitExpDisplay({
                                                    ID = unitId,
                                                    GainedExp = gainedExp,
                                                    DelayTime = index * 0.25,
                                                    LayoutOrder = index
                                                })
                                        end
                                    )
                                }
                            }),
                            Styling = scope:RoundFrame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0,
                                BackgroundColor3 = Colors.DarkerGray,
                                CornerRadius = Constants.CornerRadius.Menu,
                                CornerPosition = Vector2.new(1, 1),
                                ZIndex = -10,

                                [Children] = {
                                    scope:Checkered({
                                        Size = UDim2.fromScale(1, 1),
                                        ImageColor3 = Colors.Black,
                                        ImageTransparency = 0.5,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = Constants.CornerRadius.Menu
                                            },
                                            scope:New "UIGradient" {
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 0),
                                                    NumberSequenceKeypoint.new(0.5, 1),
                                                    NumberSequenceKeypoint.new(1, 0)
                                                }),
                                                Rotation = 90
                                            }
                                        }
                                    })
                                }
                            })
                        }
                    }
                }
            })
        end
    })
end
