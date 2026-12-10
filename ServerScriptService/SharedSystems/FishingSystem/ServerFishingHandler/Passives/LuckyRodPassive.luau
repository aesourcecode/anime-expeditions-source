local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)

return function(player: Player, maid: Maid.Class)
    local parameters = Information.Passives:GetParameterValues(script.Name)
    local nth = parameters[1]

    local _random = Random.new()
    local catchCount = 0

    maid:GiveTask(Nodes.FISHING_RESULT_SET:Connect(function(
        receivedPlayer: Player,
        success: boolean,
        rewardEntry: Types.RewardEntry
    )
        if player ~= receivedPlayer then
            return
        end
        if success then
            catchCount += 1
        end
    end))

    maid:GiveTask(Nodes.FISHING_LOOTPOOL_RARITY_GET:Connect(function(receivedPlayer: Player)
        if player ~= receivedPlayer then
            return
        end
        if (catchCount + 1) % nth == 0 then
            local _currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
            -- if not currentGame then return end
            return "Mythic"
        end
    end))

    -- maid:GiveTask(Nodes.FISHING_REWARD_GET:Connect(function(receivedPlayer: Player,
    -- rodInfo: Types.AssetInfo, rewardEntry: Types.RewardEntry) if player ~=
    -- receivedPlayer then return end if (catchCount + 1) % nth == 0 then local
    -- currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player) if not currentGame
    -- then return end

    --      local assetInfo = Information:GetAsset(rewardEntry.Asset)
    --      if assetInfo.Type ~= "Unit" then return end
    --      rewardEntry.IsVariant = true
    --      return rewardEntry
    --  end end))
end
