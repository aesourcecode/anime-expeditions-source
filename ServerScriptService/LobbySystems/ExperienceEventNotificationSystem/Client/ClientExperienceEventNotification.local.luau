local ExperienceNotificationService = game:GetService("ExperienceNotificationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Fusion = require("@packages/Fusion")
local Information = require(Shared:WaitForChild("Information"))
local State = require(FusionPackage.State)
local scoped = Fusion.scoped
local scope = scoped(Fusion, State)
local attemptThread

local function promptToggleNotifications()
    local success, canPrompt = pcall(function()
        return ExperienceNotificationService:CanPromptOptInAsync()
    end)

    if not success then
        return
    end

    if not canPrompt then
        return
    end

    local success, result = pcall(function()
        return ExperienceNotificationService:PromptOptIn()
    end)
end

scope:BindAction("PromptEventNotification", function()
    local eventToPrompt = Information:GetUpcomingExperienceEvent()
    if not eventToPrompt then
        promptToggleNotifications()
        return
    end
    SocialService:PromptRsvpToEventAsync(eventToPrompt.Id)
end)

scope:BindAction("AttemptPromptEventNotification", function()
    if attemptThread then
        task.cancel(attemptThread)
        attemptThread = nil
    end

    attemptThread = task.spawn(function()
        local eventToPrompt = Information:GetUpcomingExperienceEvent()
        if not eventToPrompt then
            return
        end

        local rsvpStatus = SocialService:GetEventRsvpStatusAsync(eventToPrompt.Id)
        if rsvpStatus ~= Enum.RsvpStatus.Going then
            SocialService:PromptRsvpToEventAsync(eventToPrompt.Id)
        end
        attemptThread = nil
    end)
end)
