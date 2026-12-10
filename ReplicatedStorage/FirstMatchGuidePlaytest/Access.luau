-- Disposable profiles and demo controls are opt-in Studio tools only. Production guide
-- eligibility belongs to FirstMatchGuideSystem.Policy.
local RunService = game:GetService("RunService")

local Access = {}

function Access.IsEnabled(): boolean
    return RunService:IsStudio() and workspace:GetAttribute("FirstMatchGuidePlaytest") == true
end

function Access.IsAllowed(player): boolean
    return Access.IsEnabled() and player ~= nil
end

function Access.SelectProfileStore(store, player)
    return if Access.IsAllowed(player) then store.Mock else store
end

return table.freeze(Access)
