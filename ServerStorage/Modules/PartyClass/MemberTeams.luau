local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local PartyTeamPreview = require(ReplicatedStorage.Shared.PartyTeamPreview)

return function(party, player: Player, maid)
    local playerClass = party.PlayerClasses[player]
    if not playerClass then
        return
    end

    local key = tostring(player.UserId)
    local alive = true
    local pending: thread? = nil

    -- Coalesce loadout swaps and publish only the fields displayed by the preview.
    local function update()
        pending = nil
        if not alive then
            return
        end

        local team = PartyTeamPreview.Build(playerClass.Replica.Data, Information.MaxHotbarSlots)
        if not PartyTeamPreview.Equals(party.Replica.Data.MemberTeams[key], team) then
            party.Replica:Set({ "MemberTeams", key }, team)
        end
    end

    maid:GiveTask(playerClass.OnDataChanged:Connect(function(_, path)
        if not alive or pending then
            return
        end
        if not PartyTeamPreview.IsAffected(path, playerClass.Replica.Data, Information.MaxHotbarSlots) then
            return
        end
        pending = task.defer(update)
    end))
    maid:GiveTask(function()
        alive = false
        if pending then
            task.cancel(pending)
            pending = nil
        end
        party.Replica:Set({ "MemberTeams", key }, nil)
    end)

    update()
end
