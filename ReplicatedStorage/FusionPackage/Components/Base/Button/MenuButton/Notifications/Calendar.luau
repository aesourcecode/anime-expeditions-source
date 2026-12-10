local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local calendarData = scope:KeyOf(Dependencies.PlayerData, "CalendarData", "DailyRewards")

    return scope:Computed(function(use, scope: typeof(scope))
        local calendarData = use(calendarData) or {}
        local rewards = calendarData.Rewards or {}

        for _, isClaimed in rewards do
            if not isClaimed then
                return true
            end
        end
        return false
    end)
end
