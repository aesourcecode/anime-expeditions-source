local Tree = require(script.Tree)

-- TODO: move to skill tree module

local SkillTree = {}

SkillTree.ButtonLayout = Tree.ButtonLayout
SkillTree.UpgradeLayout = Tree.UpgradeLayout
SkillTree.UpgradeInfo = Tree.UpgradeInfo

local function oddrToAxial(columnIndex: number, rowIndex: number): (number, number)
    return columnIndex - math.floor(rowIndex / 2), rowIndex
end

local function getKey(q: number, r: number): string
    return `{q},{r}`
end

local function parseButtonLayout()
    local upgradeToKeys = {}
    local layout = {}

    for rowIndex, line in SkillTree.ButtonLayout do
        local previousRow = rowIndex - 1
        local columnIndex = 0

        for token in string.gmatch(line, "%S+") do
            local nodeId = token
            local upgrade = SkillTree.UpgradeLayout[nodeId]
            if upgrade ~= nil then
                local q, r = oddrToAxial(columnIndex, previousRow)
                local key = getKey(q, r)
                layout[key] = { ID = nodeId, Q = q, R = r, Upgrade = upgrade }
                upgradeToKeys[upgrade] = upgradeToKeys[upgrade] or {}
                table.insert(upgradeToKeys[upgrade], key)
            end
            columnIndex += 1
        end
    end
    return layout, upgradeToKeys
end

type UpgradeLevel = {
    Info: index<typeof(Tree.UpgradeInfo), keyof<typeof(Tree.UpgradeInfo)>>,
    Key: string,
    Level: number
}

local function buildUpgradeLevels()
    local levelsByBase: { [string]: { UpgradeLevel } } = {}
    local baseNameMap = {} -- { "Economy1.1" = "Economy1", "Power1.2" = "Power1", ... }
    local maxLevelMap = {} -- { Economy1 = 2, Power1 = 3, ... }

    for upgradeKey, upgradeInfo in pairs(SkillTree.UpgradeInfo) do
        local keyBase = upgradeKey:match("^(.+)%.%d+$")

        if keyBase then
            -- Multi-level upgrade (e.g., "Economy1.1")
            local levelStr = upgradeKey:match("%.(%d+)$")
            local level = tonumber(levelStr) or 1

            levelsByBase[keyBase] = levelsByBase[keyBase] or {}
            table.insert(levelsByBase[keyBase], {
                Key = upgradeKey,
                Level = level,
                Info = upgradeInfo
            })

            baseNameMap[upgradeKey] = keyBase
        else
            -- Single-level upgrade (e.g., "Economy3") - always level 1
            levelsByBase[upgradeKey] = levelsByBase[upgradeKey] or {}
            table.insert(levelsByBase[upgradeKey], {
                Key = upgradeKey,
                Level = 1, -- Base upgrades are always level 1
                Info = upgradeInfo
            })

            baseNameMap[upgradeKey] = upgradeKey
        end
    end

    -- Sort levels and calculate max levels
    for baseName, levels in pairs(levelsByBase) do
        table.sort(levels, function(a, b)
            return a.Level < b.Level
        end)

        maxLevelMap[baseName] = #levels
    end

    return levelsByBase, baseNameMap, maxLevelMap
end

SkillTree.ParsedLayout, SkillTree.UpgradeToKeys = parseButtonLayout()
SkillTree.LevelsByBase, SkillTree.BaseNameMap, SkillTree.MaxLevelMap = buildUpgradeLevels()

local function buildPurchasedByKey(layout: { [string]: any }, purchasedByUpgrade: { [string]: boolean })
    local purchasedByKey = {}

    for key, nodeInfo in layout do
        local upgrade = nodeInfo.Upgrade

        -- Check if ANY level of this upgrade is purchased
        for purchasedKey, _ in pairs(purchasedByUpgrade) do
            local purchasedBase = SkillTree.BaseNameMap[purchasedKey] or purchasedKey
            if purchasedBase == upgrade then
                purchasedByKey[key] = true
                break
            end
        end

        if not purchasedByKey[key] then
            local upgradeInfo = SkillTree.UpgradeInfo[upgrade]
            if upgradeInfo and upgradeInfo.Root == true then
                purchasedByKey[key] = true
            end
        end
    end

    return purchasedByKey
end

local function isRootKey(layout: { [string]: any }, key: string): boolean
    local nodeInfo = layout[key]
    if not nodeInfo then
        return false
    end

    local baseName = SkillTree.BaseNameMap[nodeInfo.Upgrade] or nodeInfo.Upgrade
    local levels = SkillTree.LevelsByBase[baseName]

    if levels and #levels > 0 then
        return levels[1].Info.Root == true
    end

    return false
end

local function hasPurchasedNeighbor(
    layout: { [string]: any },
    purchasedByKey: { [string]: boolean },
    key: string
): boolean
    local nodeInfo = layout[key]
    if not nodeInfo then
        return false
    end

    local neighbors = {
        { 1, 0 },
        { 1, -1 },
        { 0, -1 },
        { -1, 0 },
        { -1, 1 },
        { 0, 1 }
    }
    for _, offset in neighbors do
        local nextKey = getKey(nodeInfo.Q + offset[1], nodeInfo.R + offset[2])
        local neighbor = layout[nextKey]
        if neighbor then
            if purchasedByKey[nextKey] then
                return true
            end

            local baseName = SkillTree.BaseNameMap[neighbor.Upgrade] or neighbor.Upgrade
            local levels = SkillTree.LevelsByBase[baseName]
            if levels and #levels > 0 and levels[1].Info.Root == true then
                return true
            end
        end
    end
    return false
end

local function isNodeVisible(purchasedByUpgrade, targetUpgrade)
    local layout, upgradeToKeys = SkillTree.ParsedLayout, SkillTree.UpgradeToKeys
    local purchasedByKey = buildPurchasedByKey(layout, purchasedByUpgrade)

    local baseName = SkillTree.BaseNameMap[targetUpgrade] or targetUpgrade
    local targetKeys = upgradeToKeys[baseName]
    if not targetKeys or #targetKeys == 0 then
        return false
    end

    for _, key in targetKeys do
        local isPurchased = purchasedByKey[key] == true
        if isPurchased then
            return true
        end

        local isRoot = isRootKey(layout, key)
        if isRoot then
            return true
        end

        local isUnlockable = hasPurchasedNeighbor(layout, purchasedByKey, key)
        if isUnlockable then
            return true
        end
    end
    return false
end

function SkillTree:IsUpgradeUnlockable(upgrade: string, unlockedUpgrades: { [string]: true })
    return isNodeVisible(unlockedUpgrades, upgrade)
end

function SkillTree:GetLayout()
    return SkillTree.ParsedLayout
end

function SkillTree:GetUpgradeInfo(upgrade: string)
    return SkillTree.UpgradeInfo[upgrade]
end

function SkillTree:GetUpgradeLevels(upgrade: string)
    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    return SkillTree.LevelsByBase[baseName] or {}
end

function SkillTree:GetMaxLevel(upgrade: string)
    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    return SkillTree.MaxLevelMap[baseName] or 1
end

function SkillTree:GetCurrentLevel(unlockedUpgrades: { [string]: boolean }, upgrade: string)
    local upgradeInfo = SkillTree.UpgradeInfo[upgrade] or {}
    if upgradeInfo.Root then
        return 1
    end

    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    local currentLevel = 0

    for upgradeKey, _ in pairs(unlockedUpgrades) do
        local keyBase = SkillTree.BaseNameMap[upgradeKey] or upgradeKey

        if keyBase == baseName then
            local levelStr = upgradeKey:match("%.(%d+)$")
            local level = tonumber(levelStr) or 1

            if level > currentLevel then
                currentLevel = level
            end
        end
    end

    return currentLevel
end

function SkillTree:GetUpgradeKey(unlockedUpgrades: { [string]: boolean }, upgrade: string, offset: number?)
    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    local currentLevel = self:GetCurrentLevel(unlockedUpgrades, baseName)
    local levels = SkillTree.LevelsByBase[baseName]

    if not levels or #levels == 0 then
        return nil
    end

    local offset = offset or 0
    local nextLevel = currentLevel + offset
    if nextLevel > #levels then
        return nil
    end

    -- Return next level key
    for _, levelData in ipairs(levels) do
        if levelData.Level == nextLevel then
            return levelData.Key
        end
    end

    return nil
end

function SkillTree:GetNextUpgradeKey(unlockedUpgrades: { [string]: boolean }, upgrade: string)
    return SkillTree:GetUpgradeKey(unlockedUpgrades, upgrade, 1)
end

function SkillTree:CanUnlock(
    unlockedUpgrades: { [string]: boolean },
    upgrade: string,
    buildingUpgrade: number
): (boolean, string?)
    local upgradeInfo = SkillTree.UpgradeInfo[upgrade]
    if not upgradeInfo then
        return false
    end

    -- Check if already unlocked
    if unlockedUpgrades[upgrade] then
        return false, "Unlocked"
    end

    -- Check requirements
    if upgradeInfo.Requires then
        for _, requiredKey in ipairs(upgradeInfo.Requires) do
            if not unlockedUpgrades[requiredKey] then
                return false, "Requirement"
            end
        end
    end

    -- Check tree position unlockability
    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    if not self:IsUpgradeUnlockable(baseName, unlockedUpgrades) then
        return false, "Locked"
    end

    if upgradeInfo.RequiredBuildingUpgrade then
        local buildingUpgrade = buildingUpgrade or 0
        if buildingUpgrade < upgradeInfo.RequiredBuildingUpgrade then
            return false, "BuildingUpgrade"
        end
    end
    return true
end

function SkillTree:GetDisplayInfo(unlockedUpgrades: { [string]: boolean }, upgrade: string)
    local baseName = SkillTree.BaseNameMap[upgrade] or upgrade
    local maxLevel = SkillTree.MaxLevelMap[baseName] or 1
    local upgradeInfo = SkillTree.UpgradeInfo[upgrade]

    local currentLevel = self:GetCurrentLevel(unlockedUpgrades, baseName)

    local displayName = baseName
    local levels = SkillTree.LevelsByBase[baseName]
    if levels and #levels > 0 then
        displayName = levels[1].Info.Name or baseName
    end

    return {
        Name = displayName,
        CurrentLevel = currentLevel,
        MaxLevel = maxLevel,
        UpgradeKey = upgrade,
        IsMaxed = currentLevel >= maxLevel
    }
end

return SkillTree
