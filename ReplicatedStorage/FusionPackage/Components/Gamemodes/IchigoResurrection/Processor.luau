local Package = script:FindFirstAncestor("FusionPackage")
local ClientData = require(Package.ClientData)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope)
    local view = ClientData.Game:View(scope, { "Resurrection" })
    return view:Select(
        { "Phase", "AttemptID", "StartedAt", "Duration", "SlotIndex", "OwnerUserId" },
        function(phase, attemptID, startedAt, duration, slotIndex, ownerUserId)
            if phase == nil then
                return nil
            end
            return table.freeze({
                Phase = phase,
                AttemptID = attemptID,
                StartedAt = startedAt,
                Duration = duration,
                SlotIndex = slotIndex,
                OwnerUserId = ownerUserId
            })
        end
    )
end
