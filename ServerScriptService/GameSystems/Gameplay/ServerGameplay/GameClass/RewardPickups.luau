--[[

RewardPickups

Owns a match's reward pickup lifecycle through its existing boundaries. Pickups replicate
through the owner's Replica, timed pickups expire through its TimeManager, and their
expiry tasks belong to its GameMaid, so removal also cancels a pending expiry.

--]]

const t = require("@packages/t")

export type Owner = {
    GameMaid: any?,
    Replica: {
        Data: { RewardPickups: { [string]: any } },
        Set: (any, { string }, any) -> ()
    },
    TimeManager: any?
}

const OWNER_CHECK = t.interface({ Replica = t.interface({ Set = t.callback }) })

const RewardPickups = {}

function RewardPickups.getAll(owner: Owner): { [string]: any }
    assert(OWNER_CHECK(owner))

    return owner.Replica.Data.RewardPickups
end

function RewardPickups.get(owner: Owner, pickupId: string): any
    assert(OWNER_CHECK(owner))
    assert(t.string(pickupId))

    return owner.Replica.Data.RewardPickups[pickupId]
end

function RewardPickups.add(owner: Owner, data: { Duration: number? }, generateId: () -> string)
    assert(OWNER_CHECK(owner))
    assert(t.table(data))
    assert(t.callback(generateId))

    const pickupId = generateId()
    owner.Replica:Set({ "RewardPickups", pickupId }, data)
    if data.Duration then
        owner.GameMaid[`Pickup{pickupId}`] = owner.TimeManager:Delay(data.Duration, function()
            owner.Replica:Set({ "RewardPickups", pickupId }, nil)
        end)
    end
end

function RewardPickups.remove(owner: Owner, pickupId: string)
    assert(OWNER_CHECK(owner))
    assert(t.string(pickupId))

    owner.Replica:Set({ "RewardPickups", pickupId }, nil)
    if owner.GameMaid then
        owner.GameMaid[`Pickup{pickupId}`] = nil
    end
end

function RewardPickups.clear(owner: Owner)
    assert(OWNER_CHECK(owner))

    owner.Replica:Set({ "RewardPickups" }, {})
end

return RewardPickups
