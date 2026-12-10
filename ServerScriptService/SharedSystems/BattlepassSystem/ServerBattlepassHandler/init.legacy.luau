local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)

local BattlepassClass = require(script.Battlepasses.Base)
local BattlepassClasses = script.Battlepasses

local battlepasses = {} :: { [string]: BattlepassClass.Class }

local function getBattlepassClass(datakey: string): BattlepassClass.Class
    local module = BattlepassClasses:FindFirstChild(datakey) or BattlepassClasses.Base
    local success, result = pcall(require, module)
    if not success then
        warn(result)
        return
    end
    return result
end

local function addBattlepass(dataKey: string)
    local battlepassInfo = Information.Battlepass.Battlepasses[dataKey]
    if not battlepassInfo then
        return
    end

    local newClass = getBattlepassClass(dataKey)
    local battlepassClass = newClass.new({
        DataKey = dataKey,
        BattlepassInfo = battlepassInfo,
        Replicates = true
    })

    battlepassClass.Replica:Replicate()
    battlepasses[dataKey] = battlepassClass
    return battlepassClass
end

local function getBattlepass(dataKey: string)
    return battlepasses[dataKey]
end

local function getActiveBattlepasses()
    return battlepasses
end

local function claimReward(player: Player, dataKey: string, rewardIndex: number, rewardTier: BattlepassClass.RewardTier)
    assert(battlepasses[dataKey], `Calendar not found for {player} {dataKey}`)
    assert(rewardIndex, `rewardIndex needs to be set to be claimed`)
    return battlepasses[dataKey]:ClaimReward(player, rewardIndex, rewardTier)
end

local function claimAllRewards(player: Player, dataKey: string)
    assert(battlepasses[dataKey], `Calendar not found for {player} {dataKey}`)
    return battlepasses[dataKey]:ClaimAllRewards(player)
end

local function addBattlepassExp(player: Player, dataKey: string, amount: number)
    if battlepasses[dataKey] then
        battlepasses[dataKey]:AddExp(player, amount)
        return
    end

    for key, battlepassClass in battlepasses do
        if battlepassClass:IsActive() and battlepassClass:GetExpName() == dataKey then
            battlepassClass:AddExp(player, amount or 1)
        end
    end
end

local function setBattlepassLevel(player: Player, dataKey: string, level: number)
    battlepasses[dataKey]:SetLevel(player, level)
end
local function addBattlepassLevel(player: Player, dataKey: string, amount: number)
    battlepasses[dataKey]:AddLevel(player, amount)
end
local function resetBattlepassData(player: Player, dataKey: string)
    battlepasses[dataKey]:ResetToDefault(player)
end
local function setBattlepassPremium(player: Player, dataKey: string, isPremium: boolean)
    battlepasses[dataKey]:SetPremium(player, isPremium)
end
local function tryGiveBattlepassPremium(player: Player, dataKey: string): boolean
    return battlepasses[dataKey]:GivePremium(player)
end

-- Products
local function getBattlepassByProduct(productName: string): BattlepassClass.Class?
    for dataKey, battlepass in battlepasses do
        if battlepass.BattlepassInfo.PremiumProduct == productName then
            return battlepass
        end

        local skipProducts = battlepass.BattlepassInfo.SkipProducts or {}
        if table.find(skipProducts, productName) then
            return battlepass
        end
    end
end
local function setBattlepassPremiumByProduct(player: Player, productName: string): boolean
    local battlepass = getBattlepassByProduct(productName)
    if battlepass then
        battlepass:SetPremium(player, true)
        return true
    end
    return false
end
local function addBattlepassLevelByProduct(player: Player, productName: string): boolean
    local battlepass = getBattlepassByProduct(productName)
    if battlepass then
        local productInfo = Information:GetAsset(productName)
        battlepass:AddLevel(player, productInfo.RewardAmount)
        return true
    end
    return false
end
local function isPremiumProductAllowed(player: Player, productName: string): boolean
    local battlepass = getBattlepassByProduct(productName)
    if not battlepass then
        return false, `Could not find battlepass!`
    end
    if battlepass:HasPremium(player) then
        return false, `You already have premium unlocked!`
    end
    return true
end
local function isLevelSkipProductAllowed(player: Player, productName: string): boolean
    local battlepass = getBattlepassByProduct(productName)
    if not battlepass then
        return false, `Could not find battlepass!`
    end
    if battlepass:IsMaxLevel(player) then
        return false, `Your battlepass is already maxed!`
    end
    return true
end

-- Initialize current season's battlepass
task.spawn(addBattlepass, Information.Battlepass.CurrentSeason)

-- If current season data is loaded after initialization, create
Nodes.BATTLEPASS_CHANGED:Connect(function(dataKey: string)
    if dataKey == Information.Battlepass.CurrentSeason and not battlepasses[dataKey] then
        addBattlepass(dataKey)
    end
end)

-- Server
Nodes.ADD_BATTLEPASS_EXP:IgnoreClient()
Nodes.ADD_BATTLEPASS_EXP:Connect(addBattlepassExp)

Nodes.ADD_BATTLEPASS_LEVEL:IgnoreClient()
Nodes.ADD_BATTLEPASS_LEVEL:Connect(addBattlepassLevel)

Nodes.SET_BATTLEPASS_LEVEL:IgnoreClient()
Nodes.SET_BATTLEPASS_LEVEL:Connect(setBattlepassLevel)

Nodes.RESET_BATTLEPASS_DATA:IgnoreClient()
Nodes.RESET_BATTLEPASS_DATA:Connect(resetBattlepassData)

Nodes.SET_BATTLEPASS_PREMIUM:IgnoreClient()
Nodes.SET_BATTLEPASS_PREMIUM:Connect(setBattlepassPremium)

Nodes.SET_BATTLEPASS_PREMIUM_BY_PRODUCT:IgnoreClient()
Nodes.SET_BATTLEPASS_PREMIUM_BY_PRODUCT:Connect(setBattlepassPremiumByProduct)

Nodes.ADD_BATTLEPASS_LEVEL_BY_PRODUCT:IgnoreClient()
Nodes.ADD_BATTLEPASS_LEVEL_BY_PRODUCT:Connect(addBattlepassLevelByProduct)

Nodes.IS_PREMIUM_PRODUCT_ALLOWED:IgnoreClient()
Nodes.IS_PREMIUM_PRODUCT_ALLOWED:Connect(isPremiumProductAllowed)

Nodes.IS_LEVEL_SKIP_PRODUCT_ALLOWED:IgnoreClient()
Nodes.IS_LEVEL_SKIP_PRODUCT_ALLOWED:Connect(isLevelSkipProductAllowed)

Nodes.GET_BATTLEPASS_BY_PRODUCT:IgnoreClient()
Nodes.GET_BATTLEPASS_BY_PRODUCT:Connect(getBattlepassByProduct)

Nodes.TRY_GIVE_BATTLEPASS_PREMIUM:IgnoreClient()
Nodes.TRY_GIVE_BATTLEPASS_PREMIUM:Connect(tryGiveBattlepassPremium)

Nodes.ADD_BATTLEPASS:IgnoreClient()
Nodes.ADD_BATTLEPASS:Connect(addBattlepass)

Nodes.GET_BATTLEPASS:IgnoreClient()
Nodes.GET_BATTLEPASS:Connect(getBattlepass)

Nodes.GET_ACTIVE_BATTLEPASSES:IgnoreClient()
Nodes.GET_ACTIVE_BATTLEPASSES:Connect(getActiveBattlepasses)

-- Server/Client
Nodes.CLAIM_BATTLEPASS_REWARD:Connect(claimReward)
Nodes.CLAIM_ALL_BATTLEPASS_REWARDS:Connect(claimAllRewards)
