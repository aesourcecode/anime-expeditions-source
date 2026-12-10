local Expedition = {}

Expedition.CategoryInfo = {
    DisplayName = "Expedition Quests",

    Repeatable = false,
    DataRequired = true,
    Claimable = false
}

Expedition.Quests = {}

local function toRoman(number: number): string
    local numerals = {
        { 1000, "M" },
        { 900, "CM" },
        { 500, "D" },
        { 400, "CD" },
        { 100, "C" },
        { 90, "XC" },
        { 50, "L" },
        { 40, "XL" },
        { 10, "X" },
        { 9, "IX" },
        { 5, "V" },
        { 4, "IV" },
        { 1, "I" }
    }

    local result = ""
    local remaining = number

    for _, pair in numerals do
        local value = pair[1]
        local symbol = pair[2]

        while remaining >= value do
            result = result .. symbol
            remaining = remaining - value
        end

        if remaining == 0 then
            break
        end
    end
    return result
end

-- for mapIndex, mapName in Maps:GetOrderedMaps("Expedition") do local mapData =
-- Maps:GetMapData("Expedition", mapName) local romanNumeral = toRoman(mapIndex + 1)

--  local bossTypes = Maps:GetMapEnemyTypes("Expedition", mapName, "Boss") local bossType =
--  bossTypes[#bossTypes] local bossInfo = mapData.EnemyTypes[bossType] or {} local
--  bossDisplayName = bossInfo.DisplayName or bossType

--  Expedition.Quests[`MapUnlock{mapIndex}`] = { DisplayName =
--  `Unlock Expedition Tier {romanNumeral}`, Description =
--  `Complete this quest to unlock the Expedition Tier {romanNumeral} upgrade in your Expedition Upgrade tree!`,

--      Objectives = {
--          Takedowns = {
--              Type = "Takedowns",
--              Description = `Defeat {bossDisplayName}`,

--              Goal = 1,
--              Conditions = {
--                  {CheckType = "Equals", Value = bossType, ValueName = "EnemyType"},
--                  {CheckType = "Equals", Value = "Expedition", ValueName = "Gamemode"},
--              },
--          },
--      },
--      Rewards = {},
--  } end

return Expedition
