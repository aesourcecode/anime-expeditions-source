local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MapProcessor = require(Package.Components.Processors.Map)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = PrimaryButton.Properties & {
    MapStates: MapProcessor.State,
    Disabled: Fusion.UsedAs<boolean>?,
    OnMatchmake: ((queueData: Types.QueueData) -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 72),
    Text = "Enter Matchmaking",
    TextSize = 24
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local mapStates: MapProcessor.State = props.MapStates

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(Shared.IsInGame) then
            local partyStates = scope:PartyDataProcessor({})
            local gamemodeStates = scope:GamemodeProcessor(mapStates)

            local maxPlayers = scope:Fallback(mapStates.MaxPlayers, gamemodeStates.MaxPlayers)
            local isVisible = scope:IsGreaterThan(maxPlayers, 1)

            local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
            local isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")

            local function promptLeaveConfirmation()
                local thread = coroutine.running()

                scope:ConfirmationPrompt({
                    Icon = Images.Icons_26px.Exit,
                    Title = "Leave Party",
                    Text = "Would you like to leave your party to begin matchmaking?",
                    SubText = "You cannot matchmake as a party!",

                    DeclineText = "Leave Party",
                    OnDecline = function()
                        coroutine.resume(thread, true)
                    end,
                    OnCancel = function()
                        coroutine.resume(thread, false)
                    end
                })
                return coroutine.yield(thread)
            end
            local function onMatchmake()
                if not peek(isMatchmaking) and peek(partyStates.IsInParty) then
                    local result = promptLeaveConfirmation()
                    if not result then
                        return
                    end
                end

                local queueData = Utils.deepPeek(mapStates.QueueData) or {}
                queueData.Gamemode = queueData.Gamemode or peek(mapStates.Gamemode)
                queueData.MapName = queueData.MapName or peek(mapStates.MapName)
                queueData.ActName = queueData.ActName or peek(mapStates.ActName)
                queueData.Difficulty = queueData.Difficulty or peek(mapStates.Difficulty)
                queueData.ChallengeType = queueData.ChallengeType or peek(mapStates.Type)
                queueData.ChallengeIndex = queueData.ChallengeIndex or peek(mapStates.Index)
                props.OnMatchmake(queueData)
            end

            return scope:PrimaryButton(Utils.merge(props, {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(isMatchmakingFound) then
                        return "Match Found!"
                    end
                    if use(isMatchmaking) then
                        return "Cancel Matchmaking"
                    end
                    local text = use(props.Text) or DefaultProperties.Text
                    return text
                end),
                Gradient = scope:Computed(function(use, scope: typeof(scope))
                    if use(isMatchmakingFound) then
                        return Colors.Gradients.Green
                    end
                    if use(isMatchmaking) then
                        return Colors.Gradients.Red
                    end
                    return Colors.Gradients.Purple
                end),
                Disabled = scope:Or(
                    props.Disabled,
                    partyStates.IsInParty,
                    Shared.IsInLocalParty,
                    scope:Not(mapStates.EntryAllowed)
                ),
                -- idk why its being disabled wtf
                Visible = isVisible,

                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                [Keys.Tooltip] = scope:Switch(scope:Or(partyStates.IsInParty, Shared.IsInLocalParty))({
                    [true] = "Unable to matchmake in a party!"
                }),

                [OnEvent("Activated")] = onMatchmake
            }))
        end
    end)
end
