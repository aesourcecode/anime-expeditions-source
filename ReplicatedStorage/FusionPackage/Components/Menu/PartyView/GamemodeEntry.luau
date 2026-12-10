local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PartyDataProcessor = require(Package.Components.Processors.PartyData)
local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ToggleButton = require(Package.Components.Base.PrimaryButton.Toggle),
    Stroke = require(Package.Components.Base.Stroke),
    Button = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    PlayerLabel = require(Package.Components.Labels.PlayerLabel),
    MemberTooltip = require(script.Parent.MemberTooltip),
    RiftStartCountdown = require(script.Parent.RiftStartCountdown),
    RiftStatus = require(script.Parent.RiftStatus),
    RiftStatusProcessor = require(Package.Components.Processors.RiftStatus),
    RiftStartTime = require(Package.Components.Processors.RiftStartTime),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs),
    MatchmakingButton = require(Package.Components.Menu.MapSelection.MatchmakingButton),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

type Properties = {
    PartyStates: PartyDataProcessor.State,
    MapStates: QueueDataProcessor.State,
    QueueData: Fusion.UsedAs<Types.QueueData>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    RiftEndTime: Fusion.UsedAs<number?>?,
    RiftStatusStates: {}?,

    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local mapStates: QueueDataProcessor.State = props.MapStates
    local partyStates: PartyDataProcessor.State = props.PartyStates
    local assetBuffStates = scope:AssetBuffsProcessor(mapStates)
    local maxPlayers = scope:Fallback(partyStates.MaxPlayers, mapStates.MaxPlayers)
    local memberTeams = scope:KeyOf(partyStates.Data, "MemberTeams")
    local riftEndTime = props.RiftEndTime or scope:RiftStartTime(partyStates.Data)

    local playerCount = scope:Length(partyStates.Players)
    local playerLabelCount = scope:Output(math.max, maxPlayers, playerCount)
    local playerTable = scope:Output(table.create, playerLabelCount, true)
    local isScrollable = scope:IsGreaterThan(playerLabelCount, 6)
    local exceedsMaxPlayers = scope:IsGreaterThan(playerLabelCount, maxPlayers)
    local hasSpace = scope:IsLessThan(playerCount, maxPlayers)

    local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
    local _isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")

    local playerLabels = scope:ForPairs(playerTable, function(use, scope: typeof(scope), index: number)
        local player = scope:KeyOf(partyStates.Players, index)
        local hasPlayer = scope:IsValid(player, "Instance")
        local isPlayerLeader = scope:Computed(function(use, scope: typeof(scope))
            return use(player) == use(partyStates.Leader)
        end)

        return index,
            scope:PlayerLabel({
                Size = scope:Switch(playerLabelCount)({
                    Default = UDim2.new(0.5, -8 / 2 - 1, 0, 96),
                    [1] = UDim2.new(1, 0, 0, 96)
                }),
                Player = player,
                Leader = isPlayerLeader,
                BackgroundColor3 = Colors.DarkerGray,
                BackgroundTransparency = scope:Switch(hasPlayer)({
                    [true] = 0,
                    [false] = 0.5
                }),
                CornerRadius = UDim.new(0, 8),
                LayoutOrder = index,

                OnInvite = scope:Computed(function(use, scope: typeof(scope))
                    if use(partyStates.IsLeader) and not use(hasPlayer) then
                        return Actions.PromptInvitePlayer
                    end
                end),
                OnKick = scope:Computed(function(use, scope: typeof(scope))
                    if use(partyStates.IsLeader) and use(hasPlayer) and not use(isPlayerLeader) then
                        return function()
                            Actions.PartyRemovePlayer(peek(player))
                        end
                    end
                end),

                [Keys.Tooltip] = scope:Computed(function(use)
                    if not use(hasPlayer) then
                        return
                    end

                    return function(tooltipScope: Fusion.Scope)
                        return Components.MemberTooltip(tooltipScope, {
                            Player = player,
                            MemberTeams = memberTeams
                        })
                    end
                end),

                [Children] = scope:New "UISizeConstraint" {
                    MinSize = Vector2.new(300, 0)
                }
            })
    end)

    -- UI Navigation
    local navigationButton = scope:Value()

    return scope:BlackBlock({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 0.1,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            Navigation = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.UINavigation) ~= "EnterGamemode" then
                    return
                end

                local navigationQueueData = use(props.QueueData)
                if not navigationQueueData then
                    return
                end

                for key, value in navigationQueueData do
                    local currentValue = use(mapStates[key])
                    local navigationValue = use(value)

                    if currentValue ~= navigationValue then
                        return
                    end
                end

                scope:HighlightInput({
                    GuiObjects = { navigationButton }
                })
            end),

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 18),
                PaddingBottom = UDim.new(0, 18),
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18)
            },
            GamemodeBanner = scope:Computed(function(use, scope: typeof(scope))
                if use(partyStates.HasQueueData) then
                    return scope:GamemodeBanner({
                        MapStates = mapStates,
                        PaddingTop = UDim.new(0, 18),
                        PaddingBottom = UDim.new(0, 18),
                        PaddingLeft = UDim.new(0, 18),
                        PaddingRight = UDim.new(0, 18)
                    })
                end
                return scope:DarkGrayBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    CornerRadius = UDim.new(0, 6),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8)
                        },
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Party Leader is selecting a map...",
                            TextSize = 20,
                            TextTransparency = 0.25,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        })
                    }
                })
            end),
            Rewards = scope:Computed(function(use, scope: typeof(scope))
                if use(mapStates.HasRewards) then
                    return scope:DarkGrayVirtualScroller({
                        BackgroundTransparency = 1,
                        Rewards = assetBuffStates.BuffedRewards,
                        ItemHeight = 72,
                        SlotSize = 80,
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        ScrollingFrameConstructor = Components.RewardScroller,
                        LayoutOrder = 10
                    })
                end
            end),
            RiftProgress = scope:Computed(function(use, scope: typeof(scope))
                if use(mapStates.Gamemode) ~= "Rift" then
                    return
                end

                return scope:RiftStatus({
                    Status = props.RiftStatusStates or scope:RiftStatusProcessor({ Rewards = mapStates.Rewards }),
                    LayoutOrder = 12
                })
            end),
            Privacy = scope:Computed(function(use, scope: typeof(scope))
                if
                    use(partyStates.IsLeader)
                    and not use(Shared.IsInGame)
                    and use(hasSpace)
                    and not use(isMatchmaking)
                then
                    return scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 15,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 18),
                                PaddingRight = UDim.new(0, 18)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(partyStates.IsPublic)({
                                            Default = "Private Party",
                                            [true] = "Public Party"
                                        }),
                                        TextSize = 24,
                                        TextXAlignment = Enum.TextXAlignment.Left
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(partyStates.IsPublic)({
                                            Default = "Only invited players can join your party!",
                                            [true] = "Any player can join your party!"
                                        }),
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                    })
                                }
                            }),
                            scope:ToggleButton({
                                Value = partyStates.IsPublic,
                                DisabledIcon = Images.Icons_26px.Locked,
                                EnabledIcon = Images.Icons_26px.Unlocked,
                                LayoutOrder = 20,

                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [Keys.Tooltip] = scope:Switch(partyStates.IsPublic)({
                                    Default = "Change to Public Party",
                                    [true] = "Change to Private Party"
                                }),

                                [OnEvent("Activated")] = Actions.TogglePublicParty
                            })
                        }
                    })
                end
            end),
            PartyMembers = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 8),
                Wraps = true,
                LayoutOrder = 20,

                [Children] = {
                    scope:Computed(function(use, scope: typeof(scope))
                        if use(isScrollable) then
                            return scope:DarkGrayScrollingFrame({
                                Size = UDim2.new(1, 0, 0, 260),
                                BackgroundTransparency = 1,
                                ScrollingDirection = Enum.ScrollingDirection.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                Padding = UDim.new(0, 8),
                                Wraps = true,
                                Content = playerLabels
                            })
                        end
                        return use(playerLabels)
                    end)
                }
            }),
            PlayerWarning = scope:Computed(function(use, scope: typeof(scope))
                if use(exceedsMaxPlayers) then
                    return scope:GradientBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Gradient = Colors.Gradients.BrightRed,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        CornerRadius = UDim.new(0, 6),
                        LayoutOrder = 25,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local maxPlayers = use(maxPlayers) or 1
                                    local playerLabelCount = use(playerLabelCount) or 1
                                    local excessCount = playerLabelCount - maxPlayers
                                    local suffix = if excessCount ~= 1 then "s" else ""
                                    return `You have {excessCount} excess player{suffix}!`
                                end),
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    })
                end
            end),
            RiftCountdown = scope:Computed(function(use, scope: typeof(scope))
                if not use(riftEndTime) then
                    return
                end

                return scope:RiftStartCountdown({
                    EndTime = riftEndTime,
                    LayoutOrder = 27
                })
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(partyStates.IsLeader) then
                    return scope:Block({
                        Size = UDim2.new(1, 0, 0, 64),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 30,

                        [Children] = {
                            PartyActions = scope:Computed(function(use, scope: typeof(scope))
                                if not use(isMatchmaking) then
                                    return {
                                        Start = navigationButton:set(scope:PrimaryButton({
                                            Text = "Start",
                                            TextSize = 24,
                                            Gradient = Colors.Gradients.Green,
                                            Disabled = scope:Or(exceedsMaxPlayers, partyStates.IsStartDisabled),

                                            [OnEvent("Activated")] = Actions.StartGame
                                        })),
                                        ChangeMap = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(mapStates.MapLocked) then
                                                return scope:PrimaryButton({
                                                    Text = "Change Map",
                                                    TextSize = 24,
                                                    Gradient = Colors.Gradients.Purple,
                                                    LayoutOrder = 10,

                                                    [OnEvent("Activated")] = Actions.ChangeMap
                                                })
                                            end
                                        end),
                                        ChangeGamemode = scope:Computed(function(use, scope: typeof(scope))
                                            if use(Shared.IsInGame) then
                                                return scope:PrimaryButton({
                                                    Text = "Change Gamemode",
                                                    TextSize = 24,
                                                    Gradient = Colors.Gradients.Yellow,
                                                    LayoutOrder = 20,

                                                    [OnEvent("Activated")] = Actions.ChangeGamemode
                                                })
                                            end
                                        end),
                                        Disband = scope:Computed(function(use, scope: typeof(scope))
                                            if not use(Shared.IsInGame) then
                                                return scope:PrimaryButton({
                                                    Text = "Disband",
                                                    TextSize = 24,
                                                    Gradient = Colors.Gradients.Red,
                                                    LayoutOrder = 20,

                                                    [OnEvent("Activated")] = Actions.DisbandParty
                                                })
                                            end
                                        end)
                                    }
                                end
                            end),
                            MatchmakingActions = scope:Computed(function(use, scope: typeof(scope))
                                if use(isMatchmaking) then
                                    return scope:MatchmakingButton({
                                        MapStates = mapStates,
                                        OnMatchmake = function()
                                            Actions.CancelMatchmaking()
                                        end,
                                        LayoutOrder = 10
                                    })
                                end
                            end)
                        }
                    })
                end
            end)
        }
    })
end
