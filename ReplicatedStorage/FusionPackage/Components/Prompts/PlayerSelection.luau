local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    TextBox = require(Package.Components.Base.TextBox),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    PlayerLabel = require(Package.Components.Labels.PlayerLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PlayerSorter = require(Package.Components.Processors.Sorters.Players),
    PlayerSearcher = require(Package.Components.Processors.Searchers.Players),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

export type Properties = {
    Title: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    Blacklist: Fusion.UsedAs<{ Player }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    MaxSelections: Fusion.UsedAs<number>?,

    OnSelect: Fusion.UsedAs<(result: Player | { [Player]: true }) -> ()>?,
    OnCancel: Fusion.UsedAs<() -> ()>?,
    OnAccept: Fusion.UsedAs<(player: Player) -> ()>?,
    OnInvite: Fusion.UsedAs<(player: Player) -> ()>?,
    OnKick: Fusion.UsedAs<(player: Player) -> ()>?,
    AcceptText: Fusion.UsedAs<string>?,
    InviteText: Fusion.UsedAs<string>?,
    KickText: Fusion.UsedAs<string>?,

    StackOrder: Fusion.UsedAs<number>?,
    [any]: any
}
local DefaultProperties: Properties = {
    MaxSelections = 1
}

local localPlayer = Players.LocalPlayer

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope
    local answered = false
    local function cancel()
        if answered then
            return
        end
        answered = true
        local onCancel = peek(props.OnCancel)
        if onCancel then
            onCancel()
        end
    end
    table.insert(scope, cancel)

    -- States
    local selections = scope:Value({})
    local selectionCount = scope:Length(selections)

    local isSelection = scope:IsValid(props.OnSelect)
    local hasSelection = scope:IsFilled(selections)

    local isCountAllowed = scope:Computed(function(use, scope: typeof(scope))
        local maxSelections = use(props.MaxSelections) or DefaultProperties.SelectionCount
        local selectionCount = use(selectionCount) or 0
        return selectionCount == math.min(selectionCount, maxSelections)
    end)

    -- Players
    local players = scope:Value({})
    local searchText = scope:Value("")
    local searchedPlayers = scope:PlayerSearcher({
        Players = players,
        Text = searchText
    })
    local sortedPlayers = scope:PlayerSorter(searchedPlayers)
    local playerCount = scope:Length(searchedPlayers)
    local hasPlayers = scope:IsGreaterThan(playerCount)

    local function updatePlayers()
        local currentPlayers = Players:GetPlayers()
        local blacklist = peek(props.Blacklist) or {}

        if not RunService:IsStudio() then
            table.remove(currentPlayers, table.find(currentPlayers, localPlayer))
        end

        for _, player in blacklist do
            local toRemove = table.find(currentPlayers, player)
            if toRemove then
                table.remove(currentPlayers, toRemove)
            end
        end
        players:set(currentPlayers)

        local currentSelections = peek(selections)
        for player in currentSelections do
            if not table.find(currentPlayers, player) then
                currentSelections[player] = nil
            end
        end
        selections:set(currentSelections)
    end
    table.insert(scope, Players.PlayerAdded:Connect(updatePlayers))
    table.insert(scope, Players.PlayerRemoving:Connect(updatePlayers))
    table.insert(scope, scope:Observer(props.Blacklist):onChange(updatePlayers))
    updatePlayers()

    local function selectPlayer(player: Player)
        local playerCount = peek(playerCount)
        local maxSelections = peek(props.MaxSelections)
        local currentSelections = peek(selections)

        if maxSelections == 1 then
            if currentSelections[player] then
                currentSelections = {}
            else
                currentSelections = { [player] = true }
            end
        elseif playerCount < maxSelections then
            if currentSelections[player] then
                currentSelections[player] = nil
            else
                currentSelections[player] = true
            end
        end
        selections:set(currentSelections)
    end

    -- Styling
    local _intro = scope:Intro(12)
    local canScroll = scope:Value(false)
    local isInfiniteSelection = scope:Output(math.isinf, props.MaxSelections)

    scope:PromptWindow({
        Size = UDim2.fromOffset(560, 0),
        Gradient = props.Gradient,
        Padding = UDim.new(0, 12),
        HideCloseButton = true,
        OnClose = cancel,
        StackOrder = props.StackOrder,

        [Children] = {
            Header = scope:PromptHeader({
                Text = scope:Fallback(props.Title, "Player Selection"),
                Icon = props.Icon
            }),
            Content = scope:Block({
                Size = UDim2.new(1, 0, 0, 560),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,

                        [Children] = {
                            scope:TextBox({
                                Size = UDim2.new(1, 0, 0, 44),
                                Text = searchText,
                                TextSize = 20,
                                Icon = Images.Icons_26px.Search
                            })
                        }
                    }),
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ItemCount = playerCount,
                        ItemHeight = 96,
                        ItemPadding = 8,
                        CanScroll = canScroll,
                        LayoutOrder = 10,

                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),

                        RenderItem = function(scope: typeof(scope), index: number)
                            local player = scope:KeyOf(sortedPlayers, index)

                            return scope:PlayerLabel({
                                Player = player,
                                Selected = scope:KeyOf(selections, player),
                                Interactable = isSelection,

                                OnAccept = props.OnAccept,
                                OnInvite = props.OnInvite,
                                OnKick = props.OnKick,
                                AcceptText = props.AcceptText,
                                KickText = props.KickText,
                                InviteText = props.InviteText,

                                [OnEvent("Activated")] = function()
                                    selectPlayer(peek(player))
                                end
                            })
                        end,

                        Content = {
                            Empty = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasPlayers) then
                                    return
                                end

                                return scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    BackgroundColor3 = Colors.DarkerGray,
                                    BackgroundTransparency = 0,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(0, 6)
                                        },
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "No Players Found",
                                            TextSize = 20,
                                            TextTransparency = 0.25,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        })
                                    }
                                })
                            end)
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Select = scope:Computed(function(use, scope: typeof(scope))
                        if use(isSelection) then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 56),
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local isInfiniteSelection = use(isInfiniteSelection)
                                    local selectionCount: number = use(selectionCount)
                                    local suffix = if selectionCount == 1 then "" else "s"

                                    if not isInfiniteSelection then
                                        local maxSelections = use(props.MaxSelections)
                                        return string.format(`%i/%i Selection{suffix}`, selectionCount, maxSelections)
                                    end
                                    return string.format(`%i Selection{suffix}`, selectionCount)
                                end),
                                Gradient = Colors.Gradients.Green,
                                Disabled = scope:Or(scope:Not(hasSelection), scope:Not(isCountAllowed)),
                                TextSize = 22,

                                [OnEvent("Activated")] = function()
                                    local onSelect = peek(props.OnSelect)
                                    if answered then
                                        return
                                    end
                                    answered = true
                                    if onSelect then
                                        local maxSelections = peek(props.MaxSelections)
                                        local selections = peek(selections)

                                        if maxSelections == 1 then
                                            onSelect(next(selections))
                                        else
                                            onSelect(selections)
                                        end
                                    end
                                    promptScope:doCleanup()
                                end
                            })
                        end
                    end),
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 56),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 22,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            promptScope:doCleanup()
                        end
                    })
                }
            })
        }
    })
    return scope
end
