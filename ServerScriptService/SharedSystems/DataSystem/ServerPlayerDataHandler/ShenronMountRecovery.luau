local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

local ShenronMountRecovery = {}
local REPAIR_KEY = "ShenronWishMountRecoveryV1"
local MOUNT_ASSET = "ShenronDragon"
local MOUNT_ID_PREFIX = MOUNT_ASSET .. "#"

-- Called only on a session-locked profile, before its replica or player class is exposed.
function ShenronMountRecovery.Apply(data: { [string]: any }, now: number?): (string, string?)
    local repairs = data.DataRepairs
    assert(repairs == nil or type(repairs) == "table", "Invalid DataRepairs")
    if repairs and repairs[REPAIR_KEY] ~= nil then
        return "AlreadyChecked"
    end

    local function markChecked(result: string): string
        repairs = repairs or {}
        repairs[REPAIR_KEY] = 1
        data.DataRepairs = repairs
        return result
    end

    local eventData = data.EventData
    assert(eventData == nil or type(eventData) == "table", "Invalid EventData")
    local shenronData = eventData and eventData.ShenronEvent
    assert(shenronData == nil or type(shenronData) == "table", "Invalid ShenronEvent data")

    -- Request_Wish wrote this server-side only after validating every required quest.
    -- Progress, a unit's trait, or an empty current quest list cannot prove a past claim.
    local claimedWish = shenronData and shenronData.ClaimedWish
    local recoveredAt = now or os.time()
    if
        type(claimedWish) ~= "number" or not (claimedWish > 0 and claimedWish <= recoveredAt and claimedWish % 1 == 0)
    then
        return markChecked("NotEligible")
    end

    local mounts = data.MountData
    assert(type(mounts) == "table", "Invalid MountData")
    local malformedEntry = false
    for mountId, mountData in mounts do
        -- Recognize legacy IDs too, so incomplete inventory entries never cause a
        -- duplicate.
        if
            (type(mountData) == "table" and mountData.Asset == MOUNT_ASSET)
            or (
                type(mountId) == "string"
                and (mountId == MOUNT_ASSET or mountId:sub(1, #MOUNT_ID_PREFIX) == MOUNT_ID_PREFIX)
            )
        then
            return markChecked("AlreadyOwned")
        end
        if type(mountData) ~= "table" or type(mountData.Asset) ~= "string" then
            malformedEntry = true
        end
    end
    assert(not malformedEntry, "Cannot verify ownership with malformed MountData")

    local mountId = Information:GenerateAssetId(MOUNT_ASSET)
    assert(
        type(mountId) == "string"
            and mountId:sub(1, #MOUNT_ID_PREFIX) == MOUNT_ID_PREFIX
            and #mountId > #MOUNT_ID_PREFIX,
        "Invalid recovery mount ID"
    )
    assert(mounts[mountId] == nil, "Recovery mount ID already exists")

    local mountData = {
        Asset = MOUNT_ASSET,
        ObtainedAt = recoveredAt
    }
    local receipt = {
        Version = 1,
        ClaimedWish = claimedWish,
        RecoveredAt = recoveredAt,
        MountId = mountId
    }

    -- No yields or reward callbacks between these writes. The normal profile save
    -- persists the inventory entry and receipt together; retries also check ownership.
    repairs = repairs or {}
    mounts[mountId] = mountData
    repairs[REPAIR_KEY] = receipt
    data.DataRepairs = repairs
    return "Recovered", mountId
end

return ShenronMountRecovery
