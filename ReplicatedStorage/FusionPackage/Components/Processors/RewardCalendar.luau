local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

type Properties = {
    Calendar: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local calendarInfo = scope:Fallback(
        scope:KeyOf(Dependencies.CalendarData, props.Calendar, "Calendar"),
        scope:KeyOf(Dependencies.Information.Calendars, props.Calendar)
    )
    local description = scope:KeyOf(calendarInfo, "Description")
    local gradientName = scope:KeyOf(calendarInfo, "Gradient")

    local calendarData = scope:KeyOf(Dependencies.PlayerData, "CalendarData", props.Calendar)
    local rewardData = scope:KeyOf(calendarData, "Rewards")
    local hasClaimableReward = scope:Computed(function(use, scope: typeof(scope))
        local rewardData = use(rewardData) or {}

        for day, isClaimed in rewardData do
            if isClaimed == false then
                return true
            end
        end
        return false
    end)

    return {
        Calendar = props.Calendar,
        Name = scope:Fallback(scope:KeyOf(calendarInfo, "DisplayName"), props.Calendar),
        Description = description,
        HasDescription = scope:IsValid(description),
        Gradient = scope:Fallback(scope:KeyOf(Colors.Gradients, gradientName), Colors.Gradients.Blue),

        EndTime = scope:KeyOf(calendarInfo, "EndTime"),
        StartTime = scope:KeyOf(calendarInfo, "StartTime"),

        Rewards = scope:Fallback(scope:KeyOf(calendarInfo, "Rewards"), {}),
        RewardInterval = scope:Fallback(scope:KeyOf(calendarInfo, "RewardInterval"), 24 * 60 * 60),
        RewardData = rewardData,
        HasClaimableReward = hasClaimableReward,
        Data = calendarData
    }
end

export type State = typeof(processor())
return processor
