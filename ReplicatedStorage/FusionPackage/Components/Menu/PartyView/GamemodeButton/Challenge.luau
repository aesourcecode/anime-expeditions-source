local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    ChallengeProcessor = require(Package.Components.Processors.Map.Challenge),
    ChallengeTypeProcessor = require(Package.Components.Processors.Map.ChallengeType)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local challengeTypes = {
        Regular = scope:ChallengeTypeProcessor({
            Type = "Regular"
        }),
        Daily = scope:ChallengeTypeProcessor({
            Type = "Daily"
        }),
        Weekly = scope:ChallengeTypeProcessor({
            Type = "Weekly"
        })
    }
    local previewStates = scope:ChallengeProcessor({
        ChallengeType = "Regular",
        ChallengeIndex = 1
    })

    local availableTypes = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        for _, challengeType in { "Regular", "Daily", "Weekly" } do
            local challengeStates = challengeTypes[challengeType]
            if not challengeStates then
                continue
            end

            local isAvailable = use(challengeStates.Available)
            if isAvailable then
                table.insert(output, challengeType)
            end
        end
        return output
    end)
    local availableCount = scope:Length(availableTypes)
    local isAllCleared = scope:IsEqual(availableCount, 0)

    return {
        Header = "Available Challenges",
        Title = scope:Computed(function(use, scope: typeof(scope))
            local availableTypes = use(availableTypes)
            if #availableTypes > 0 then
                return table.concat(availableTypes, ", ")
            end
            return "All Cleared!"
        end),
        Subtitle = scope:Computed(function(use, scope: typeof(scope))
            if use(isAllCleared) then
                local lowestTime = math.huge

                for _, challengeType in { "Regular", "Daily", "Weekly" } do
                    local challengeStates = challengeTypes[challengeType]
                    if not challengeStates then
                        continue
                    end

                    local isAvailable = use(challengeStates.Available)
                    if not isAvailable then
                        local timeLeft = use(challengeStates.TimeUntilReset) or math.huge
                        lowestTime = math.min(lowestTime, timeLeft)
                    end
                end
                if lowestTime ~= math.huge then
                    return `New challenges in {Utils.formatTime(lowestTime, 2, "Short")}!`
                end
            end
            return "Available to Enter!"
        end),
        PreviewImage = previewStates.PreviewImage,

        Labels = {
            [1] = scope:Computed(function(use, scope: typeof(scope))
                local timeLeft = use(challengeTypes.Daily.TimeUntilReset)
                return `Daily Reset: {Utils.formatTime(timeLeft, 2, "Short")}`
            end),
            [2] = scope:Computed(function(use, scope: typeof(scope))
                local timeLeft = use(challengeTypes.Weekly.TimeUntilReset)
                return `Weekly Reset: {Utils.formatTime(timeLeft, 2, "Short")}`
            end)
        }
    }
end
