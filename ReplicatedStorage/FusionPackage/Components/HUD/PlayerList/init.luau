local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PlayerButton = require(Package.Components.HUD.PlayerList.PlayerButton),
    PlayerMenu = require(Package.Components.HUD.PlayerList.PlayerMenu),
    ListHeader = require(Package.Components.HUD.PlayerList.ListHeader),
    TrackedLeaderstats = require(Package.Components.HUD.PlayerList.TrackedLeaderstats),
    TopButton = require(Package.Components.HUD.TopBar.Button),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = StyledBlock.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(300, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    Position = UDim2.new(1, -8, 0, 8),
    AnchorPoint = Vector2.xAxis,
    BackgroundTransparency = 0.3,
    BackgroundColor3 = Colors.RobloxBlack,
    CornerRadius = UDim.new(0, 6),
    ButtonHeight = 32
}

local function SortedPlayers(scope: Fusion.Scope, trackedStats: Fusion.UsedAs<{ string }>): Fusion.UsedAs<{ Player }>
    local scope = innerScope(scope, Fusion, State, Components)
    local players, playerSet = scope:Value({}), scope:Value({})

    local function updatePlayers()
        local playerArray = Players:GetPlayers()
        local set = {}

        for _, player in playerArray do
            set[player] = true
        end
        players:set(playerArray)
        playerSet:set(set)
    end
    table.insert(scope, Players.PlayerAdded:Connect(updatePlayers))
    table.insert(scope, Players.PlayerRemoving:Connect(updatePlayers))
    updatePlayers()

    local overheadDataDict = scope:ForPairs(playerSet, function(use, scope: typeof(scope), player: Player)
        local data = scope:KeyOf(Dependencies.PlayerOverheadData, player)

        return player,
            {
                GuildName = scope:KeyOf(data, "GuildName"),
                Level = scope:KeyOf(data, "Level")
            }
    end)
    local leaderstatValues = scope:ForPairs(playerSet, function(use, scope: typeof(scope), player: Player)
        local playerLeaderstats = scope:ChildOf(player, "leaderstats")

        return player,
            scope:ForPairs(trackedStats, function(use, scope: typeof(scope), index: number, stat: string)
                local statObject = scope:ChildOf(playerLeaderstats, stat)
                return index, scope:PropertyOf(statObject, "Value")
            end)
    end)

    return scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
        local leaderstatValues = use(leaderstatValues)
        local overheadDataDict = use(overheadDataDict)
        local players = use(players) or {}

        table.sort(players, function(a: Player, b: Player)
            -- Leaderstats
            local leaderstatsA = use(leaderstatValues[a]) or {}
            local leaderstatsB = use(leaderstatValues[b]) or {}

            for index, valueA in leaderstatsA do
                local valueA = use(valueA) or 0
                local valueB = use(leaderstatsB[index]) or 0

                if valueA ~= valueB then
                    return valueA > valueB
                end
            end

            -- Guild
            local overheadDataA = use(overheadDataDict[a]) or {}
            local overheadDataB = use(overheadDataDict[b]) or {}

            local guildNameA = use(overheadDataA.GuildName)
            local guildNameB = use(overheadDataB.GuildName)

            if guildNameA ~= guildNameB then
                if not guildNameA or not guildNameB then
                    return guildNameA ~= nil
                end
                return guildNameA < guildNameB
            end

            -- Level
            local levelA = use(overheadDataA.Level) or 0
            local levelB = use(overheadDataB.Level) or 0

            if levelA ~= levelB then
                return levelA > levelB
            end

            local displayNameA, displayNameB = a.DisplayName, b.DisplayName
            if displayNameA ~= displayNameB then
                return displayNameA < displayNameB
            end
            return a.Name < b.Name
        end)
        return players
    end))
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isEnabled = scope:Value(false)

    -- Styling
    local intro = scope:Intro(45, nil, nil, isEnabled)
    local isVisible = scope:IsGreaterThan(intro, 0.025)
    local displaySize = scope:DisplaySize()
    local isSmallDisplay = scope:IsEqual(displaySize, Enum.DisplaySize.Small)
    local tutorialStep = scope:TutorialStep()

    -- Actions
    scope:BindInputBegan("TogglePlayerList", function()
        isEnabled:set(not peek(isEnabled))
    end)
    scope:BindAction("TogglePlayerList", function(value: boolean?)
        if value == nil then
            value = not peek(isEnabled)
        end
        isEnabled:set(value)
    end)

    -- Add TopBar button/dropdown
    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not TutorialHUD.IsRevealed(use(tutorialStep), "Leaderboard") then
                return
            end

            if use(isSmallDisplay) then
                table.insert(
                    scope,
                    Actions.AddTopBarDropdownAction("TogglePlayerList", function()
                        isEnabled:set(not peek(isEnabled))
                    end)
                )
            else
                table.insert(
                    scope,
                    Actions.AddTopBarButton(
                        "Right",
                        scope:TopButton({
                            Icon = "trophy",
                            Selected = isEnabled,

                            [Keys.Tooltip] = "Leaderboard",
                            [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                            [OnEvent("Activated")] = function()
                                isEnabled:set(not peek(isEnabled))
                            end
                        })
                    )
                )
            end
        end))
        :onChange(function() end)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(isVisible) then
            -- States
            local trackedLeaderstats = scope:TrackedLeaderstats()
            local players = SortedPlayers(scope, trackedLeaderstats)
            local playerCount = scope:Length(players)

            local selectedPlayer = scope:Value()
            local hasSelectedPlayer = scope:IsValid(selectedPlayer)

            local viewportSize = scope:ViewportSize()
            local size = scope:Computed(function(use, scope: typeof(scope))
                local viewportSize = use(viewportSize) or Vector2.one
                local playerCount = use(playerCount) or 0
                local buttonHeight = use(props.ButtonHeight) or DefaultProperties.ButtonHeight

                local maxHeight = math.round(viewportSize.Y / 2)
                local contentHeight = playerCount * (buttonHeight + 1)
                local clampedHeight = math.min(contentHeight, maxHeight)
                return UDim2.new(1, 0, 0, math.round(clampedHeight))
            end)

            scope:BindAction("PlayerList_UnselectPlayer", function()
                selectedPlayer:set(nil)
            end)

            -- Styling
            local guiInset = scope:GuiInset()
            local displaySize = scope:DisplaySize()
            local isSmallDisplay = scope:IsEqual(displaySize, Enum.DisplaySize.Small)

            return scope:StyledBlock(Utils.merge(props, {
                Position = scope:Computed(function(use, scope: typeof(scope))
                    local guiInset = not use(isSmallDisplay) and use(guiInset) or Vector2.zero
                    local position = UDim2.new(1, -8, 0, guiInset.Y + 8)
                    local initialPosition = UDim2.new(1, 0, 0, guiInset.Y + 8)
                    local intro = use(intro) or 1
                    return initialPosition:Lerp(position, intro)
                end),
                AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                    local anchorPoint = Vector2.xAxis
                    local initialAnchorPoint = Vector2.zero
                    local intro = use(intro) or 1
                    return initialAnchorPoint:Lerp(anchorPoint, intro)
                end),
                BackgroundTransparency = 1,

                Content = {
                    props.Content,

                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 6)
                    },
                    Header = scope:ListHeader({
                        Leaderstats = trackedLeaderstats,
                        CornerRadius = props.CornerRadius,

                        [OnEvent("Activated")] = function()
                            isEnabled:set(false)
                        end
                    }),
                    scope:DarkGrayScrollingFrame({
                        Size = size,
                        BackgroundTransparency = 1,
                        StrokeTransparency = 1,
                        ScrollBarBackgroundColor3 = Colors.Black,
                        ScrollBarBackgroundTransparency = 1,
                        ScrollBarImageColor3 = Colors.Gray,
                        ScrollBarThickness = 4,
                        Padding = UDim.new(),
                        PaddingLeft = UDim.new(),
                        PaddingRight = UDim.new(),
                        PaddingTop = UDim.new(),
                        PaddingBottom = UDim.new(),
                        CornerRadius = UDim.new(),
                        Intro = 1,
                        LayoutOrder = 10,

                        Content = {
                            scope:ForPairs(
                                scope:StableKeys(players),
                                function(use, scope: typeof(scope), index: number)
                                    local player = scope:KeyOf(players, index)
                                    local hasDivider = scope:IsLessThan(index, playerCount)
                                    local layoutOrder = index * 10

                                    return index,
                                        {
                                            scope:PlayerButton({
                                                Player = player,
                                                Leaderstats = trackedLeaderstats,
                                                LayoutOrder = layoutOrder,

                                                [OnEvent("Activated")] = function()
                                                    local player = peek(player)

                                                    if peek(selectedPlayer) == player then
                                                        selectedPlayer:set(nil)
                                                    else
                                                        selectedPlayer:set(player)
                                                    end
                                                end
                                            }),
                                            scope:New "Frame" {
                                                Size = UDim2.new(1, 0, 0, 1),
                                                BackgroundColor3 = Colors.White,
                                                BackgroundTransparency = 0.9,
                                                LayoutOrder = layoutOrder + 1,
                                                Visible = hasDivider
                                            }
                                        }
                                end
                            )
                        }
                    })
                },
                Styling = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = props.BackgroundColor3,
                    BackgroundTransparency = props.BackgroundTransparency,

                    [Children] = scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    }
                },
                Overlay = {
                    PlayerMenu = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSelectedPlayer) then
                            local intro = scope:Intro(12)

                            -- Restart animation when different player is selected
                            scope:Observer(selectedPlayer):onChange(function()
                                intro:setPosition(0)
                            end)
                            -- Close selected player menu when clicking off
                            scope:BindInputBegan("ClickInstance", function()
                                selectedPlayer:set(nil)
                            end)
                            -- If player list is toggled off, close selected player menu
                            scope:Observer(isEnabled):onChange(function()
                                selectedPlayer:set(nil)
                            end)

                            return scope:PlayerMenu({
                                Position = scope:Lerp(UDim2.fromOffset(-8, 32), UDim2.fromOffset(-8, 0), intro),
                                AnchorPoint = Vector2.xAxis,
                                Player = selectedPlayer
                            })
                        end
                    end)
                }
            }))
        end
    end)
end
