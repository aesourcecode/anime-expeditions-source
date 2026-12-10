local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    RewardCalendarPrompt = require(FusionPackage.Components.Prompts.RewardCalendar)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("Calendar", isEnabled)

local promptScope

scope:Observer(isEnabled):onChange(function()
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    if peek(isEnabled) then
        promptScope = scope:RewardCalendarPrompt({})

        table.insert(promptScope, function()
            promptScope = nil
            isEnabled:set(false)
        end)
    end
end)

Nodes.PROMPT_REWARD_CALENDAR:Connect(function(calendarKey: string)
    if promptScope then
        promptScope:doCleanup()
        promptScope = nil
    end

    promptScope = scope:RewardCalendarPrompt({
        Calendar = calendarKey
    })
end)

scope:BindAction("ClaimCalendarReward", function(calendarKey: string, rewardIndex: number)
    Nodes.CLAIM_CALENDAR:FireServer(calendarKey, rewardIndex)
end)
