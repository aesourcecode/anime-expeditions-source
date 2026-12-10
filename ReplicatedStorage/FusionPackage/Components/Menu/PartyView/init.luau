local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local getCameraCFrame = require(Package.Components.Menu.PartyView.getCameraCFrame)
local Components = {
    NewTrials = require(Package.Components.Processors.NewTrials),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ScrollingFrame = require(Package.Components.Base.ScrollingFrame),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    GamemodeButton = require(Package.Components.Menu.PartyView.GamemodeButton),
    GamemodeEntry = require(Package.Components.Menu.PartyView.GamemodeEntry),
    MouseCamera = require(Package.Components.Camera.MouseCamera),
    DisableDepthOfField = require(Package.Components.Camera.DisableDepthOfField),
    InvitePlayerPrompt = require(Package.Components.Prompts.InvitePlayer),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    JoinPartyPrompt = require(Package.Components.Prompts.JoinParty),
    TeleporterCharacter = require(script.Character),
    CharacterBillboard = require(script.CharacterBillboard),
    MemberPreview = require(script.MemberPreview)
}
local GamemodeMenus = {
    Story = require(Package.Components.Menu.Story),
    Raid = require(Package.Components.Menu.Raid),
    Challenge = require(Package.Components.Menu.Challenge),
    Tournament = require(Package.Components.Menu.Tournament),
    GlobalTournament = require(Package.Components.Menu.Tournament.GlobalTournament),
    Sandbox = require(Package.Components.Menu.Sandbox),
    Expedition = require(Package.Components.Menu.ExpeditionMap),
    TowerOfGod = require(Package.Components.Menu.TowerOfGod),
    BossRush = require(Package.Components.Menu.BossRush)
}

type Properties = {
    QueueData: Fusion.UsedAs<Types.QueueData?>,
    Page: Fusion.UsedAs<string>?,
    Parent: Fusion.Child?,
    [any]: any
}
local Parameters = {
    BaseCFrame = script.CameraCFrame.Value,
    FocusCFrame = script.FocusCFrame.Value,
    OffsetCFrame = script.FocusCFrame.Value:ToObjectSpace(script.CameraCFrame.Value),
    TweenInfo = TweenInfo.new(1.25, Enum.EasingStyle.Exponential),

    CategoryGamemodes = {
        -- Featured = { "Summer2026Event", "Portal" },
        Progressive = { "Story", "Raid", "BossRush", "Challenge", "Expedition", "Trial" },
        Competitive = { "Tournament", "GlobalTournament", "TowerOfGod" },
        Other = { "Sandbox" }
    }
}

-- local TournamentModes = { "Tournament", "GlobalTournament" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local newTrials = scope:NewTrials()
    local parameters = {
        Gamemode = scope:GetState("ViewingGamemode", peek(props.Gamemode)),
        MapName = scope:GetState("SelectedMap", peek(props.MapName)),
        ActName = scope:GetState("SelectedAct", peek(props.ActName) or "Act 1"),
        Difficulty = scope:GetState("SelectedDifficulty", peek(props.Difficulty))
    }
    local isViewingGamemode = scope:IsValid(parameters.Gamemode, "string")
    local selectedGamemode = scope:GetState("SelectedGamemode", peek(props.Gamemode))
    local selectedPage = scope:Value(peek(props.Page))
    local isChangingGamemode = scope:Value(false)

    local partyStates = scope:PartyDataProcessor(props)
    local mapStates = scope:QueueDataProcessor(partyStates.QueueData)

    local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
    local _isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")
    local localQueueData = scope:GetState("LocalPartyQueueData")

    local maxPlayers = scope:Fallback(partyStates.MaxPlayers, mapStates.MaxPlayers)
    local playerTable = scope:Output(table.create, maxPlayers, true)

    local isGamemodeEntryVisible = scope:Computed(function(use, scope: typeof(scope))
        return use(partyStates.HasQueueData) or (use(partyStates.IsInParty) and not use(partyStates.IsLeader))
    end)

    scope:Observer(parameters.Gamemode):onChange(function()
        parameters.MapName:set(nil)
        parameters.ActName:set("Act 1")
        selectedGamemode:set(peek(parameters.Gamemode))
    end)
    scope:Observer(parameters.MapName):onChange(function()
        parameters.ActName:set("Act 1")
    end)
    scope:Observer(isMatchmaking):onChange(function()
        if peek(isMatchmaking) then
            parameters.Gamemode:set(nil)
        end
    end)

    scope:Observer(props.Page):onChange(function()
        if not peek(isViewingGamemode) then
            return
        end
        selectedPage:set(peek(props.Page))
    end)
    scope:Observer(isViewingGamemode):onChange(function()
        if not peek(isViewingGamemode) then
            selectedPage:set(nil)
        end
    end)

    -- Updates selected states if external queue data is updated. External props get
    -- updated when calling Actions.ViewGamemode()
    local function updateQueueData()
        local queueData = peek(props.QueueData) or {}

        for _, key in { "Gamemode", "MapName", "ActName", "Difficulty", "ChallengeType", "ChallengeIndex" } do
            local state = parameters[key]
            local value = queueData[key]

            if value ~= nil then
                -- If directed to view Infinite or Mastery gamemode, redirect to Story
                -- menu
                if value == "Infinite" or value == "Mastery" then
                    state:set("Story")
                    parameters.Gamemode:set(value)
                else
                    state:set(value)
                end
            end
        end
    end
    scope:Observer(props.QueueData):onBind(updateQueueData)

    -- Styling
    local intro = scope:Intro(12)
    local deviceScale = scope:DeviceScale()
    local viewportSize = scope:ViewportSize()
    local preferredInput = scope:PreferredInput()

    -- Position camera scene
    local cameraCframe = scope:Computed(function(use, scope: typeof(scope))
        local viewportSize = use(viewportSize) or Vector2.one
        return getCameraCFrame(Parameters.FocusCFrame, Parameters.OffsetCFrame, 70, viewportSize, 0.225)
    end)

    scope:MouseCamera(cameraCframe)
    scope:DisableDepthOfField()
    table.insert(scope, Actions.ToggleControls(false))

    -- Setup party member models
    local teleporterCharacters = scope:ForPairs(playerTable, function(use, scope: typeof(scope), index: number)
        return index,
            scope:TeleporterCharacter({
                Index = index,
                Player = scope:KeyOf(partyStates.Players, index),
                Highlighted = scope:Switch(parameters.Gamemode)({
                    Default = true,
                    Expedition = false,
                    TowerOfGod = false,
                    BossRush = false
                })
            })
    end)
    scope:Observer(teleporterCharacters):onChange(function() end)

    -- If created/joined party, clear local queue data and instead rely on server's
    table.insert(
        scope,
        scope:Observer(partyStates.IsInParty):onBind(function()
            if peek(partyStates.IsInParty) then
                localQueueData:set(nil)
            end
        end)
    )

    -- Actions
    scope:BindAction("PromptInvitePlayer", function()
        scope:InvitePlayerPrompt({
            Title = "Invite Players",
            Blacklist = partyStates.Players,
            Gradient = Colors.Gradients.Play,

            OnInvite = function(player: Player)
                Actions.PartyInvitePlayer(player, peek(partyStates.QueueData))
            end
        })
    end)
    scope:BindAction("PromptJoinParty", function()
        scope:JoinPartyPrompt({
            PartyStates = partyStates,
            Gradient = Colors.Gradients.Play,

            OnJoin = function(leader: Player)
                Actions.PartyJoinParty(leader)
            end
        })
    end)
    scope:BindAction("SetQueueData", function(queueData)
        Actions.PartySetQueueData(queueData)
        parameters.Gamemode:set(nil)
        isChangingGamemode:set(false)
    end)
    scope:BindAction("ChangeMap", function()
        local queueData = peek(partyStates.QueueData)
        local gamemode = queueData and queueData.Gamemode
        parameters.Gamemode:set(gamemode)
    end)
    scope:BindAction("ChangeGamemode", function()
        isChangingGamemode:set(true)
    end)
    scope:BindAction("DisbandParty", function()
        Actions.PartyDisband()
        localQueueData:set(nil)
    end)
    scope:BindAction("StartGame", function()
        Actions.PartyStartGame(peek(localQueueData))
    end)
    scope:BindAction("TogglePublicParty", function()
        Actions.PartySetPublic(peek(localQueueData))
    end)

    return {
        Play = scope:ScreenGui({
            Name = "Play",
            ClipToDeviceSafeArea = false,
            ScreenInsets = Enum.ScreenInsets.None,
            DisplayOrder = 10,

            [Children] = {
                GamemodeMenu = scope:Computed(function(use, scope: typeof(scope))
                    local gamemode = use(parameters.Gamemode)
                    if not gamemode then
                        return
                    end

                    local menuConstructor = GamemodeMenus[gamemode] or GamemodeMenus.Story

                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Switch(gamemode)({
                            Default = 0.5,
                            Expedition = 1,
                            TowerOfGod = 1,
                            BossRush = 1
                        }),
                        BackgroundColor3 = Colors.Black,

                        [Children] = menuConstructor(
                            scope,
                            Utils.merge(props, {
                                ViewingGamemode = props.Gamemode,
                                Page = selectedPage,
                                Parent = props.Parent,

                                OnClose = function()
                                    parameters.Gamemode:set(nil)
                                end,
                                OnSelect = function(queueData: Types.QueueData)
                                    Actions.CancelMatchmaking()
                                    Actions.SetQueueData(queueData)
                                end,
                                OnMatchmake = function(queueData: Types.QueueData)
                                    Actions.StartMatchmaking(queueData)
                                end
                            })
                        )
                    }
                end),
                GamemodeSelection = scope:Block(Utils.merge(props, {
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        Content = {
                            PartyView = scope:Computed(function(use, scope: typeof(scope))
                                if use(isViewingGamemode) then
                                    return
                                end

                                return {
                                    Content = scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Position = UDim2.fromScale(1, 0.5),
                                        AnchorPoint = Vector2.new(1, 0.5),
                                        HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                        ClipsDescendants = true,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                FlexMode = Enum.UIFlexMode.Fill
                                            },
                                            scope:New "UIPadding" {
                                                PaddingRight = scope:InsetPadding("Right", UDim.new(0, 24), true),
                                                PaddingTop = UDim.new(0, 64),
                                                PaddingBottom = UDim.new(0, 64)
                                            },
                                            Gamemodes = scope:Computed(function(use, scope: typeof(scope))
                                                if use(isGamemodeEntryVisible) and not use(isChangingGamemode) then
                                                    return
                                                end

                                                local intro = scope:Intro(12)

                                                return scope:ScrollingFrame({
                                                    Size = scope:Switch(preferredInput)({
                                                        Default = UDim2.fromScale(1, 1),
                                                        [Enum.PreferredInput.Touch] = UDim2.new(0, 1032, 1, 0)
                                                    }),
                                                    CanvasSize = scope:Switch(preferredInput)({
                                                        Default = UDim2.fromScale(1, 0),
                                                        [Enum.PreferredInput.Touch] = UDim2.fromOffset(1032, 0)
                                                    }),
                                                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                                                    ScrollBarImageColor3 = Colors.White,
                                                    ScrollBarImageTransparency = 0.5,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                                    ClipsDescendants = false,
                                                    Padding = scope:Lerp(UDim.new(0, 160), UDim.new(0, 64), intro),
                                                    Active = false,

                                                    [Children] = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = scope:Lerp(
                                                                UDim.new(0, 128),
                                                                UDim.new(),
                                                                intro
                                                            ),
                                                            PaddingRight = UDim.new(0, 32)
                                                        },
                                                        scope:ForPairs(
                                                            { "Progressive", "Competitive", "Other" },
                                                            function(
                                                                use,
                                                                scope: typeof(scope),
                                                                index: number,
                                                                category: string
                                                            )
                                                                -- Split displayed
                                                                -- gamemodes into rows of
                                                                -- 2
                                                                local gamemodes = Parameters.CategoryGamemodes[category]
                                                                local rows = { {} }

                                                                for _, gamemode in gamemodes do
                                                                    table.insert(rows[#rows], gamemode)

                                                                    if #rows[#rows] >= 2 then
                                                                        table.insert(rows, {})
                                                                    end
                                                                end

                                                                return index,
                                                                    scope:StyledBlock({
                                                                        Size = UDim2.fromOffset(1000, 0),
                                                                        AutomaticSize = Enum.AutomaticSize.Y,
                                                                        Padding = UDim.new(0, 16),
                                                                        LayoutOrder = index,

                                                                        Content = {
                                                                            -- scope:New
                                                                            -- "UIPadding"
                                                                            -- {
                                                                            -- PaddingTop =
                                                                            -- UDim.new(0,
                                                                            -- 16),
                                                                            -- PaddingBottom =
                                                                            -- UDim.new(0,
                                                                            -- 16),
                                                                            -- PaddingLeft =
                                                                            -- UDim.new(0,
                                                                            -- 16),
                                                                            -- PaddingRight =
                                                                            -- UDim.new(0,
                                                                            -- 16), },
                                                                            Label = scope:Block({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                LayoutOrder = -10,

                                                                                [Children] = {
                                                                                    scope:New "UIPadding" {
                                                                                        PaddingLeft = UDim.new(0, -32)
                                                                                    },
                                                                                    scope:MenuHeader({
                                                                                        Text = category,
                                                                                        Gradient = scope:Switch(
                                                                                            category
                                                                                        )({
                                                                                            Featured = Colors.Gradients.SummerYellowBlue,
                                                                                            Progressive = Colors.Gradients.BrightBlue,
                                                                                            Competitive = Colors.Gradients.BrightYellow,
                                                                                            Other = Colors.Gradients.BrightPurple
                                                                                        }),

                                                                                        [Children] = scope:New "UIScale" {
                                                                                            Scale = 0.9
                                                                                        }
                                                                                    })
                                                                                }
                                                                            }),
                                                                            scope:Block({
                                                                                Size = UDim2.fromScale(1, 0),
                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                                Padding = UDim.new(0, 16),

                                                                                [Children] = {
                                                                                    scope:ForPairs(rows, function(
                                                                                        use,
                                                                                        scope: typeof(scope),
                                                                                        rowIndex: number,
                                                                                        gamemodes: { string }
                                                                                    )
                                                                                        return rowIndex,
                                                                                            scope:Block({
                                                                                                Size = UDim2.fromScale(
                                                                                                    1,
                                                                                                    0
                                                                                                ),
                                                                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                                                                FillDirection = Enum.FillDirection.Horizontal,
                                                                                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                                                Padding = UDim.new(
                                                                                                    0,
                                                                                                    16
                                                                                                ),

                                                                                                [Children] = {
                                                                                                    scope:ForPairs(
                                                                                                        table.create(
                                                                                                            2,
                                                                                                            true
                                                                                                        ),
                                                                                                        function(
                                                                                                            use,
                                                                                                            scope: typeof(scope),
                                                                                                            index: number
                                                                                                        )
                                                                                                            local gamemode =
                                                                                                                gamemodes[index]

                                                                                                            -- Quick
                                                                                                            -- temp
                                                                                                            -- hide
                                                                                                            -- future
                                                                                                            -- update
                                                                                                            -- gamemodes
                                                                                                            local gamemodeInfo = Dependencies.Information.Gamemodes[gamemode]
                                                                                                                or {}
                                                                                                            local gamemodeUpdate = gamemodeInfo.Update
                                                                                                                or Dependencies.Information.Update
                                                                                                            if
                                                                                                                gamemodeUpdate
                                                                                                                > Dependencies.Information.Update
                                                                                                            then
                                                                                                                if
                                                                                                                    not Dependencies.Information:HasFutureAccess()
                                                                                                                then
                                                                                                                    return index
                                                                                                                end
                                                                                                            end

                                                                                                            if
                                                                                                                not gamemode
                                                                                                            then
                                                                                                                return index,
                                                                                                                    scope:New "Frame" {
                                                                                                                        LayoutOrder = index,

                                                                                                                        [Children] = {
                                                                                                                            scope:New "UIFlexItem" {
                                                                                                                                FlexMode = Enum.UIFlexMode.Custom,
                                                                                                                                GrowRatio = 1
                                                                                                                            },
                                                                                                                            scope:New "UISizeConstraint" {
                                                                                                                                MinSize = Vector2.new(
                                                                                                                                    400,
                                                                                                                                    0
                                                                                                                                )
                                                                                                                            }
                                                                                                                        }
                                                                                                                    }
                                                                                                            end

                                                                                                            local events = peek(
                                                                                                                Shared.Events
                                                                                                            ) or {}
                                                                                                            local isEvent = events[gamemode]
                                                                                                                ~= nil
                                                                                                            local eventId
                                                                                                            if
                                                                                                                isEvent
                                                                                                            then
                                                                                                                eventId, gamemode =
                                                                                                                    gamemode,
                                                                                                                    "Event"
                                                                                                            end

                                                                                                            return index,
                                                                                                                scope:GamemodeButton({
                                                                                                                    Size = UDim2.fromOffset(
                                                                                                                        0,
                                                                                                                        220
                                                                                                                    ),
                                                                                                                    Gamemode = gamemode,
                                                                                                                    EventId = eventId,
                                                                                                                    LayoutOrder = index,

                                                                                                                    [OnEvent(
                                                                                                                        "Activated"
                                                                                                                    )] = function()
                                                                                                                        if
                                                                                                                            gamemode
                                                                                                                            == "Trial"
                                                                                                                        then
                                                                                                                            Actions.ViewQuestCategory(
                                                                                                                                "Unit"
                                                                                                                            )
                                                                                                                        else
                                                                                                                            parameters.Gamemode:set(
                                                                                                                                gamemode
                                                                                                                            )
                                                                                                                        end
                                                                                                                    end,

                                                                                                                    [Children] = {
                                                                                                                        New = scope:Computed(
                                                                                                                            function(
                                                                                                                                use,
                                                                                                                                scope: typeof(scope)
                                                                                                                            )
                                                                                                                                if
                                                                                                                                    gamemode
                                                                                                                                        ~= "Trial"
                                                                                                                                    or not next(
                                                                                                                                        use(
                                                                                                                                            newTrials
                                                                                                                                        )
                                                                                                                                    )
                                                                                                                                then
                                                                                                                                    return
                                                                                                                                end
                                                                                                                                return scope:DarkTag({
                                                                                                                                    Text = "New",
                                                                                                                                    TextSize = 18,
                                                                                                                                    TextGradient = Colors.Gradients.BrightYellow,
                                                                                                                                    Position = UDim2.new(
                                                                                                                                        1,
                                                                                                                                        -16,
                                                                                                                                        0,
                                                                                                                                        12
                                                                                                                                    ),
                                                                                                                                    AnchorPoint = Vector2.new(
                                                                                                                                        1,
                                                                                                                                        0
                                                                                                                                    ),
                                                                                                                                    ZIndex = 100
                                                                                                                                })
                                                                                                                            end
                                                                                                                        ),
                                                                                                                        scope:New "UIFlexItem" {
                                                                                                                            FlexMode = Enum.UIFlexMode.Custom,
                                                                                                                            GrowRatio = scope:Switch(
                                                                                                                                gamemode
                                                                                                                            )({
                                                                                                                                Story = 5,
                                                                                                                                Raid = 5,
                                                                                                                                BossRush = 6,
                                                                                                                                Challenge = 4,
                                                                                                                                Expedition = 5,
                                                                                                                                Trial = 5,
                                                                                                                                TowerOfGod = 9,
                                                                                                                                Portal = 0.5,
                                                                                                                                Default = 1
                                                                                                                            })
                                                                                                                        },
                                                                                                                        scope:New "UISizeConstraint" {
                                                                                                                            MinSize = Vector2.new(
                                                                                                                                400,
                                                                                                                                0
                                                                                                                            )
                                                                                                                        }
                                                                                                                    }
                                                                                                                })
                                                                                                        end
                                                                                                    )
                                                                                                }
                                                                                            })
                                                                                    end)
                                                                                }
                                                                            })
                                                                        }
                                                                    })
                                                            end
                                                        )
                                                    }
                                                })
                                            end),
                                            Entry = scope:Computed(function(use, scope: typeof(scope))
                                                if not use(isGamemodeEntryVisible) or use(isChangingGamemode) then
                                                    return
                                                end

                                                local intro = scope:Intro(12)

                                                return scope:New "Frame" {
                                                    Size = UDim2.new(0, 1000, 1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    BackgroundTransparency = 1,

                                                    [Children] = {
                                                        scope:GamemodeEntry({
                                                            Size = UDim2.fromOffset(800, 0),
                                                            Position = scope:Lerp(
                                                                UDim2.fromScale(0.5, 0.6),
                                                                UDim2.fromScale(0.5, 0.5),
                                                                intro
                                                            ),
                                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                                            MapStates = mapStates,
                                                            PartyStates = partyStates,
                                                            QueueData = props.QueueData
                                                        })
                                                    }
                                                }
                                            end)
                                        }
                                    }),
                                    Footer = scope:ScreenFooter({
                                        ZIndex = 10,

                                        Actions = {
                                            Join = {
                                                Text = "Join Party",
                                                Gradient = Colors.Gradients.Purple,
                                                Visible = scope:Not(partyStates.IsInParty, Shared.IsInLocalParty),
                                                ContentType = "RightContent",

                                                [OnEvent("Activated")] = Actions.PromptJoinParty
                                            },
                                            Invite = {
                                                Text = "Invite Players",
                                                Gradient = Colors.Gradients.Grey,
                                                Visible = partyStates.IsLeader,
                                                ContentType = "RightContent",
                                                LayoutOrder = -10,

                                                [OnEvent("Activated")] = Actions.PromptInvitePlayer
                                            },
                                            Leave = {
                                                Text = "Leave Party",
                                                Gradient = Colors.Gradients.Red,
                                                Visible = scope:Computed(function(use, scope: typeof(scope))
                                                    return (use(Shared.IsInLocalParty) or use(partyStates.IsInParty))
                                                        and not use(Shared.IsInGame)
                                                end),
                                                ContentType = "RightContent",

                                                [OnEvent("Activated")] = function()
                                                    localQueueData:set(nil)
                                                    Actions.PartyLeave()
                                                    Actions.CancelMatchmaking()
                                                end
                                            },
                                            Lobby = {
                                                Text = "Back to Lobby",
                                                Gradient = Colors.Gradients.Red,
                                                Visible = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(partyStates.IsInParty) and use(Shared.IsInGame) then
                                                        return
                                                    end
                                                end),
                                                ContentType = "RightContent",

                                                [OnEvent("Activated")] = function()
                                                    local success = Actions.GameReturnLobby()
                                                    if success then
                                                        Actions.PartyLeave()
                                                    end
                                                end
                                            },
                                            Back = {
                                                Text = "Back",
                                                Gradient = Colors.Gradients.Grey,
                                                ContentType = "LeftContent",

                                                [OnEvent("Activated")] = function()
                                                    if peek(parameters.Gamemode) then
                                                        parameters.Gamemode:set(nil)
                                                    elseif peek(isChangingGamemode) then
                                                        isChangingGamemode:set(false)
                                                    else
                                                        Actions.ToggleMenu("Play", false)
                                                    end
                                                end
                                            }
                                        }
                                    })
                                }
                            end)
                        },
                        Styling = {
                            RightShadow = scope:Computed(function(use, scope: typeof(scope))
                                if use(isViewingGamemode) then
                                    return
                                end

                                return scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 0.25,
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new({
                                                NumberSequenceKeypoint.new(0, 1),
                                                NumberSequenceKeypoint.new(0.4, 1),
                                                NumberSequenceKeypoint.new(0.6, 0.5),
                                                NumberSequenceKeypoint.new(1, 0)
                                            })
                                        }
                                    }
                                }
                            end)
                        },
                        Overlay = {
                            scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = scope:Lerp(0, 1, intro)
                            }
                        },
                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                }))
            }
        }),
        PartyCharacters = scope:ScreenGui({
            Name = "PlayCharacters",
            ClipToDeviceSafeArea = false,
            DisplayOrder = 9,

            [Children] = {
                MemberPreview = scope:Computed(function(use, scope: typeof(scope))
                    if use(isViewingGamemode) then
                        return
                    end

                    return scope:MemberPreview({
                        Models = teleporterCharacters,
                        Players = partyStates.Players,
                        MemberTeams = scope:KeyOf(partyStates.Data, "MemberTeams")
                    })
                end),
                CharacterActions = scope:Computed(function(use, scope: typeof(scope))
                    if use(isViewingGamemode) then
                        return
                    end

                    return scope:ForPairs(
                        teleporterCharacters,
                        function(use, scope: typeof(scope), index: number, model: Model)
                            local player = scope:KeyOf(partyStates.Players, index)
                            local _hasPlayer = scope:IsValid(player, "Instance")

                            return index,
                                scope:CharacterBillboard({
                                    Leader = partyStates.IsLeader,
                                    Player = player,
                                    Model = model,

                                    OnInvite = Actions.PromptInvitePlayer,
                                    OnKick = function()
                                        Actions.PartyRemovePlayer(peek(player))
                                    end
                                })
                        end
                    )
                end)
            }
        })
    }
end
