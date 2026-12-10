local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    RewardCalendarPrompt = require(Package.Components.Prompts.RewardCalendar)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.CalendarData = {
        DailyRewards = {}
    }

    local playerData = peek(Dependencies.PlayerData)
    playerData.CalendarData = {
        DailyRewards = {
            Rewards = {
                ["1"] = true,
                ["2"] = true,
                ["3"] = false,
                ["4"] = true
            }
        }
    }

    scope:RewardCalendarPrompt({})
    scope:TooltipController({})

    scope:BindAction("ClaimCalendarReward", function(calendarKey: string, rewardIndex: number)
        playerData.CalendarData.DailyRewards.Rewards[tostring(rewardIndex)] = true
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
