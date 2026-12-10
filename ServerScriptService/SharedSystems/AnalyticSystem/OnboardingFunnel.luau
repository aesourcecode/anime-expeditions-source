-- Onboarding funnel steps. Single source of truth for the Roblox onboarding funnel.
--
-- Step number = position in ORDER. To add a step, insert its name where it belongs in
-- ORDER and add a matching constant to Steps; every caller picks up the new numbering
-- automatically. Never hardcode a step number anywhere else.
--
-- "Joined Game" (step 1) is fired by a script outside this repo. Keep it first.
-- FirstMatchGuideSystem/Policy.luau is a dependency-free pure module and mirrors "Joined
-- Game" / "Game Ended" by literal string; keep those names in sync.

local ORDER = {
    "Joined Game",
    "Loading Complete",
    "Summoned First Unit",
    "Joined First Game",
    "Placed First Unit",
    "Game Ended",
    "Second Game Ended"
}

local Steps = {
    JOINED_GAME = "Joined Game",
    LOADING_COMPLETE = "Loading Complete",
    SUMMONED_FIRST_UNIT = "Summoned First Unit",
    JOINED_FIRST_GAME = "Joined First Game",
    PLACED_FIRST_UNIT = "Placed First Unit",
    GAME_ENDED = "Game Ended",
    SECOND_GAME_ENDED = "Second Game Ended"
}

-- Build the name -> number lookup and validate both tables agree.
local stepNumbers: { [string]: number } = {}
for index, stepName in ORDER do
    assert(typeof(stepName) == "string", `OnboardingFunnel.ORDER[{index}] must be a string`)
    assert(stepNumbers[stepName] == nil, `OnboardingFunnel.ORDER has a duplicate step "{stepName}"`)
    stepNumbers[stepName] = index
end

local orderedNames: { [string]: boolean } = {}
for key, stepName in Steps do
    assert(stepNumbers[stepName] ~= nil, `OnboardingFunnel.Steps.{key} = "{stepName}" is missing from ORDER`)
    assert(orderedNames[stepName] == nil, `OnboardingFunnel.Steps has two keys for "{stepName}"`)
    orderedNames[stepName] = true
end
for _, stepName in ORDER do
    assert(orderedNames[stepName], `OnboardingFunnel.ORDER entry "{stepName}" has no Steps constant`)
end

local OnboardingFunnel = {
    Steps = table.freeze(Steps),
    Order = table.freeze(table.clone(ORDER))
}

function OnboardingFunnel.GetStepNumber(stepName: string): number?
    return stepNumbers[stepName]
end

function OnboardingFunnel.IsStep(stepName: any): boolean
    return typeof(stepName) == "string" and stepNumbers[stepName] ~= nil
end

return table.freeze(OnboardingFunnel)
