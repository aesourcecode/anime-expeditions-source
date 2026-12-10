local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local MapProcessor = require(Package.Components.Processors.Map)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

type Properties = PrimaryButton.Properties & {
    MapStates: MapProcessor.State,
    Disabled: Fusion.UsedAs<boolean>?,
    OnSelect: ((queueData: Types.QueueData) -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 72),
    Text = "Select Stage",
    TextSize = 24,
    Gradient = Colors.Gradients.Green
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local mapStates: MapProcessor.State = props.MapStates

    local text = scope:Fallback(props.Text, DefaultProperties.Text)
    local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")
    local isMatchmakingFound = scope:KeyOf(Dependencies.SessionData, "MatchmakingFound")

    return scope:PrimaryButton(Utils.merge(props, {
        Text = scope:Switch(mapStates.Unlocked)({
            Default = text,
            [false] = scope:Computed(function(use)
                local requirement = mapStates.EntryRequirement
                if requirement and use(requirement.HasRequirement) and not use(requirement.HasSufficient) then
                    return `Requires {use(mapStates.EntryItemName)}`
                end
                return "Not Unlocked Yet"
            end)
        }),
        Disabled = scope:Or(props.Disabled, scope:Not(mapStates.EntryAllowed), isMatchmaking, isMatchmakingFound),

        [OnEvent("Activated")] = function()
            if peek(props.Disabled) or not peek(mapStates.EntryAllowed) then
                return
            end
            local queueData = Utils.deepPeek(mapStates.QueueData) or {}
            queueData.Gamemode = queueData.Gamemode or peek(mapStates.Gamemode)
            queueData.MapName = queueData.MapName or peek(mapStates.MapName)
            queueData.ActName = queueData.ActName or peek(mapStates.ActName)
            queueData.Difficulty = queueData.Difficulty or peek(mapStates.Difficulty)
            queueData.ChallengeType = queueData.ChallengeType or peek(mapStates.Type)
            queueData.ChallengeIndex = queueData.ChallengeIndex or peek(mapStates.Index)
            props.OnSelect(queueData)
        end
    }))
end
