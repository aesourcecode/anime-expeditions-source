local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Information = require(ReplicatedStorage.Shared.Information)

-- Builds a CategoryHandler that gives each player MaxQuests random quests from the
-- category. The roll is seeded by the reset period and player, so it returns the same
-- quests until the category resets. (Event quest categories re-run their handler on every
-- join to reconcile, an unseeded roll would stack new quests each time.)
return function(category: string)
    return function(playerClass: PlayerClass.Class, categoryData: Types.CategoryData)
        local categoryInfo = Information.Quests:GetCategoryInfo(category)
        local resetKey = Information.Quests:GetCategoryResetKey(category) or 0
        local pool = TableUtils.Keys(Information.Quests.Quests[category] or {})
        table.sort(pool)
        Random.new(resetKey + playerClass.Player.UserId):Shuffle(pool)

        for index = 1, math.min(categoryInfo.MaxQuests or #pool, #pool) do
            categoryData.Quests[pool[index]] = Nodes.QUEST_GET_DEFAULT_DATA:InvokeSelf()
        end
        return categoryData
    end
end
