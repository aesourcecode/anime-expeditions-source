local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Rules = require(ReplicatedStorage.Shared.WinterRules)

-- Snowflakes dropped by wave enemies. Unlike Cinders they're saved: each drop goes
-- straight to the player's inventory.

local Snowflakes = {}

local random = Random.new()
local hasWarned = false

function Snowflakes.DropFrom(gameClass, enemy)
    local currency = Rules.Snowflakes.Currency
    -- A reward with an unknown asset errors, e.g. if the sheet fell back to an old cache
    if not Information:GetAsset(currency) then
        if not hasWarned then
            hasWarned = true
            warn(`[WinterGamemode]: {currency} is not an asset, so no snowflakes drop`)
        end
        return
    end

    local drops = Rules.Snowflakes.Drops
    local drop = drops[enemy:GetTypeKey()] or drops.Default
    if not drop or drop.Chance <= 0 or drop.Max < 1 then
        return
    end

    local source = gameClass:GetRewardSource()
    for _, gamePlayer in gameClass.GamePlayers do
        if random:NextNumber() * 100 < drop.Chance then
            local amount = random:NextInteger(math.max(drop.Min, 1), math.max(drop.Min, drop.Max))
            gamePlayer:AddRewardDrop({ Asset = currency, Amount = amount }, source)
        end
    end
end

return Snowflakes
