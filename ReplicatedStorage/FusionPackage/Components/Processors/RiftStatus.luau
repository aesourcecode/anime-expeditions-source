local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Rules = require(ReplicatedStorage.Shared.RiftRules)
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Rewards: Fusion.UsedAs<{}>?,
    Now: Fusion.UsedAs<number>?,
    Fixture: {
        Ready: Fusion.UsedAs<boolean>,
        HourStart: Fusion.UsedAs<number>,
        Count: Fusion.UsedAs<number>,
        InProgress: Fusion.UsedAs<number?>,
        StoneAmount: Fusion.UsedAs<number>,
        StoneName: Fusion.UsedAs<string>,
        RewardName: Fusion.UsedAs<string>
    }?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)
    local fixture = props.Fixture
    local view = if not fixture then ClientData.Player:View(scope) else nil
    local ready = if fixture then fixture.Ready else view:Exists()
    local hourStart = if fixture then fixture.HourStart else view:Value("RiftClears.HourStart")
    local count = if fixture then fixture.Count else view:Value("RiftClears.Count")
    local inProgress = if fixture then fixture.InProgress else view:Value("RiftClears.InProgress")
    local now = props.Now or scope:ServerTime()
    local status = scope:Computed(function(use)
        return Rules.GetStatus(use(now), use(hourStart), use(count), use(inProgress))
    end)

    -- Each candidate tracks only its owned amount, not the whole item inventory.
    local candidates = scope:Computed(function(use)
        if fixture then
            return {}
        end
        local assets = use(Dependencies.Assets) or {}
        local result = {}
        for index, reward in use(props.Rewards) or {} do
            local asset = reward.Asset
            if type(asset) ~= "string" then
                continue
            end
            local stone = "PrayerStone" .. asset
            local info = assets[stone]
            if info and info.Type == "Item" then
                result[index] = { Stone = stone, Reward = asset }
            end
        end
        return result
    end)
    local ownedCandidates = scope:ForPairs(candidates, function(use, rowScope, index, candidate)
        return index,
            {
                Stone = candidate.Stone,
                Reward = candidate.Reward,
                Amount = ClientData.Player:At(rowScope, { "ItemData" }, candidate.Stone):Value("Amount")
            }
    end)
    local selected = scope:Computed(function(use)
        local first
        for _, candidate in use(ownedCandidates) or {} do
            first = first or candidate
            if (use(candidate.Amount) or 0) > 0 then
                return candidate
            end
        end
        return first
    end)
    local stoneAmount = if fixture
        then fixture.StoneAmount
        else scope:Computed(function(use)
            local candidate = use(selected)
            return if candidate then use(candidate.Amount) or 0 else 0
        end)
    local stoneName = if fixture
        then fixture.StoneName
        else scope:Computed(function(use)
            local candidate = use(selected)
            local assets = use(Dependencies.Assets) or {}
            local info = candidate and assets[candidate.Stone]
            return info and info.DisplayName or nil
        end)
    local rewardName = if fixture
        then fixture.RewardName
        else scope:Computed(function(use)
            local candidate = use(selected)
            local assets = use(Dependencies.Assets) or {}
            local info = candidate and assets[candidate.Reward]
            return info and info.DisplayName or "the featured unit"
        end)

    return {
        Ready = ready,
        Remaining = scope:KeyOf(status, "Remaining"),
        ResetSeconds = scope:KeyOf(status, "ResetSeconds"),
        InProgress = scope:KeyOf(status, "InProgress"),
        StoneAmount = stoneAmount,
        StoneName = stoneName,
        RewardName = rewardName
    }
end

export type State = typeof(processor())
return processor
