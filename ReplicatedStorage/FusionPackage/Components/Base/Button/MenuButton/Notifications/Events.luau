local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    EventInfo = require(Package.Components.Processors.Event.EventInfo),
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

return function(scope: Fusion.Scope, button: Fusion.Value<GuiObject?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local serverTime = scope:ServerTime()
    local currentUpdate = Dependencies.Information.Update

    -- Beginner's Path Notification
    local hasBeginnerNotification = scope:Computed(function(use, scope: typeof(scope))
        local events = use(Shared.Events) or {}
        local eventInfo = use(events.NewPlayerEvent) or {}
        if not eventInfo.HasNotification then
            return
        end

        local playerData = use(Dependencies.PlayerData)
        return eventInfo:HasNotification(playerData)
    end)
    -- Navigation Highlight
    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not use(hasBeginnerNotification) then
                return
            end

            scope:HighlightInput({
                GuiObjects = { button }
            })
        end))
        :onChange(function() end)

    return scope:Computed(function(use, scope: typeof(scope))
        local events = use(Shared.Events) or {}
        local currentUpdate = use(currentUpdate) or 0
        local serverTime = use(serverTime) or os.time()

        for eventId, eventInfo in events do
            local eventInfo = use(eventInfo) or {}
            if not eventInfo.HasNotification then
                continue
            end
            if not eventInfo.IsActive then
                continue
            end
            if eventInfo.HideFromMenu then
                continue
            end
            if not eventInfo:IsActive(serverTime, currentUpdate) then
                continue
            end

            local playerData = use(Dependencies.PlayerData)
            if eventInfo:HasNotification(playerData) then
                return true
            end
        end
        return false
    end)
end
