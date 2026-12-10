local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local Signal = require("@packages/Signal")
local StatUtils = require(ReplicatedStorage.Shared.UnitUtils.StatUtils)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local GameUpgradeClass = {}
GameUpgradeClass.__index = GameUpgradeClass

export type Parameters = {
    GameClass: GameClass.Class
}

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: GameClass.Class,

        AllowedCards: { string? }?,
        AllowedBonuses: { string? }?,
        BuffData: { StatUtils.BuffData },

        CardApplied: Signal.Signal<string, {}>,
        BonusApplied: Signal.Signal<string>,

        CardMaid: Maid.Class,
        Maid: Maid.Class
    },
    GameUpgradeClass
))

function GameUpgradeClass.new(params: Parameters): Class
    local self: Class = setmetatable({
        GameClass = params.GameClass,

        AllowedCards = params.AllowedCards,
        AllowedBonuses = params.AllowedBonuses,
        BuffData = {},

        CardApplied = Signal.new(),
        BonusApplied = Signal.new(),

        CardMaid = Maid.new(),
        Maid = Maid.new()
    }, GameUpgradeClass)

    self.GameClass.Replica:SetValues({}, {
        Cards = {},
        Bonuses = {},
        Buffs = {}
    })

    -- Add Signals to maid
    for key, value in self do
        if Signal.Is(value) then
            self.Maid:GiveTask(value)
        end
    end

    self:Initialize()

    return self
end

function GameUpgradeClass.Initialize(self: Class)
    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            self:OnUnitAdded(unit)
        end
    end

    self.GameClass.Maid:GiveTask(self.GameClass.UnitAdded:Connect(function(unit)
        self:OnUnitAdded(unit)
    end))
    self.GameClass.Maid:GiveTask(self.GameClass.EnemyAdded:Connect(function(enemy)
        self:OnEnemyAdded(enemy)
    end))
end

function GameUpgradeClass.OnUnitAdded(self: Class, unit: UnitClass.Class)
    self:ApplyBuffsToUnit(unit)
end

function GameUpgradeClass.OnEnemyAdded(self: Class, enemy: EnemyClass.Class) end

function GameUpgradeClass.GetCards(self: Class)
    return self.GameClass.Replica.Data.Cards or {}
end

-- Return's all buffs or buffs specific to a player.
function GameUpgradeClass.GetBuffs(self: Class, player: Player?): {}
    local allBuffs = self.GameClass.Replica.Data.Buffs or {}
    if not player then
        return allBuffs
    end

    local filtered = {}
    for _, buffData in allBuffs do
        if not buffData.Player or buffData.Player == player then
            table.insert(filtered, buffData)
        end
    end
    return filtered
end

function GameUpgradeClass.GetBonuses(self: Class)
    return self.GameClass.Replica.Data.Bonuses or {}
end

function GameUpgradeClass.GetModule(self: Class, category: string, key: string): ModuleScript?
    if not category or not key then
        return
    end

    local categoryFolder = script:FindFirstChild(category)
    if categoryFolder and categoryFolder:FindFirstChild(key) then
        return categoryFolder[key]
    end
end

-- Return's if a set bonus has been applied this game
function GameUpgradeClass.HasBonus(self: Class, key: string): boolean
    local bonuses = self:GetBonuses()
    return bonuses[key] ~= nil
end

function GameUpgradeClass.HasCard(self: Class, key: string): boolean
    return self:GetCards()[key] ~= nil
end

function GameUpgradeClass.GetCalculatedStat(self: Class, statName: string, baseValue: number?, player: Player?): number
    local buffs = self:GetBuffs(player)
    -- local buffDatas = self.BuffData

    local result = StatUtils:GetCalculatedStat(statName, baseValue, {
        -- Buffs = TableUtils.Extend(buffDatas, buffs),
        Buffs = buffs
    })

    return result
end

-- Applies a card to the game replica
function GameUpgradeClass.ApplyCard(self: Class, cardKey: string, cardData: {}?): {}
    local cardInfo = GameUpgradesInfo:GetCard(cardKey)
    assert(cardInfo, `Card info not found for {cardKey}`)

    local previousCards = TableUtils.Keys(self:GetCards())
    local cardData = TableUtils.Merge(cardInfo, cardData or {})

    local existing = self.GameClass.Replica.Data.Cards[cardKey]
    local newStack = existing and (existing.Stack or 1) + 1 or 1
    cardData.Stack = newStack

    self.GameClass.Replica:Set({ "Cards", cardKey }, cardData)

    if cardData.Stat then
        local buffData = self:GetBuffData(cardData)
        self.GameClass.Replica:TableInsert({ "Buffs" }, buffData)

        local buffModule = self:GetModule("Buffs", buffData.Stat)
        if buffModule then
            task.spawn(require(buffModule), self, buffData)
        end

        if not cardData.IgnoreUnitBuff then
            table.insert(self.BuffData, buffData)
            self:ApplyBuffToUnits(buffData)
        end
    end

    local cardModule = self:GetModule("Cards", cardData.Module or cardKey)
    if cardModule then
        task.spawn(require(cardModule), self, cardData)
    end

    local newBonuses = GameUpgradesInfo:GetNewBonuses(previousCards, cardKey, self.AllowedBonuses)
    for _, bonusKey in newBonuses do
        if not self:HasBonus(bonusKey) then
            self:ApplyBonus(bonusKey)
        end
    end

    self.CardApplied:Fire(cardKey, cardData)

    return cardData
end

function GameUpgradeClass.ApplyBonus(self: Class, key: string)
    self.GameClass.Replica:Set({ "Bonuses", key }, true)

    for _, player in self.GameClass:GetPlayers() do
        Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(
            player,
            "SetObtained",
            1,
            TableUtils.Merge(self.GameClass:GetParameters(), {
                Set = key
            })
        )
    end

    local bonusModule = self:GetModule("CardSetBonuses", key)
    if bonusModule then
        task.spawn(require(bonusModule), self)
    end

    self.BonusApplied:Fire(key)
end

function GameUpgradeClass.GetBuffData(self: Class, buffData: StatUtils.BuffData): {}
    if not buffData or not next(buffData) then
        return {}
    end

    local stat = buffData.Stat
    local buffType = buffData.Type or buffData.StatInfo and buffData.StatInfo.Type
    local dataValue = buffData.Value or 0
    local buffValue = buffType == "Add" and dataValue or dataValue / 100

    return {
        Stat = stat,
        Value = buffValue,
        Type = buffType,
        SourceText = buffData.SourceText,
        Player = buffData.Player,
        Rarity = buffData.Rarity,
        IsGameBuff = buffData.IsGameBuff or buffData.StatInfo and buffData.StatInfo.IsGameBuff,
        IgnoreUnitBuff = buffData.IgnoreUnitBuff or buffData.StatInfo and buffData.StatInfo.IgnoreUnitBuff
    }
end

function GameUpgradeClass.ApplyBuff(self: Class, buffData: StatUtils.BuffData)
    local buffData = self:GetBuffData(buffData)

    self.GameClass.Replica:TableInsert({ "Buffs" }, buffData)

    local buffModule = self:GetModule("Buffs", buffData.Stat)
    if buffModule then
        task.spawn(require(buffModule), self, buffData)
    end

    if not buffData.IsGameBuff and not buffData.IgnoreUnitBuff then
        self:ApplyBuffToUnits(buffData)
    end
end

function GameUpgradeClass.ApplyUnitBuff(self: Class, unit: UnitClass.Class, buffParams: BuffClass.Parameters)
    local buff = BuffClass.new(TableUtils.Merge({
        TimeManager = self.GameClass.TimeManager,
        SourceText = `Card Buff`,
        HideIndicator = true
    }, buffParams))
    buff:Apply(unit)
    return buff
end

function GameUpgradeClass.ApplyBuffToUnits(self: Class, buffParams: BuffClass.Parameters)
    for _, gamePlayer in self.GameClass.GamePlayers do
        if buffParams.Player and buffParams.Player ~= gamePlayer.Player then
            continue
        end

        for _, unit in gamePlayer.GameUnits do
            local buff = BuffClass.new(TableUtils.Merge({
                TimeManager = self.GameClass.TimeManager,
                SourceText = `Card Buff`
            }, buffParams))
            buff:Apply(unit)
        end
    end
end

function GameUpgradeClass.ApplyBuffsToUnit(self: Class, unit: UnitClass.Class)
    local owner = unit:GetOwner()
    local buffs = self:GetBuffs(owner)
    local buffData = self.BuffData

    for _, data in buffs do -- { buffData, buffs }
        if data.IgnoreUnitBuff then
            continue
        end
        self:ApplyUnitBuff(unit, data)
    end
end

function GameUpgradeClass.ConnectUnits(self: Class, callback: (unit: UnitClass.Class) -> ())
    for _, gamePlayer in self.GameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            callback(unit)
        end
    end
    self.CardMaid:GiveTask(self.GameClass.UnitAdded:Connect(callback))
end

function GameUpgradeClass.ConnectEnemies(self: Class, callback: (enemy: EnemyClass.Class) -> ())
    for _, enemy in self.GameClass.Enemies do
        callback(enemy)
    end
    self.CardMaid:GiveTask(self.GameClass.EnemyAdded:Connect(callback))
end

--

function GameUpgradeClass.RollFromPool(
    self: Class,
    pool: { string },
    amount: number,
    excludeKeys: { [string]: boolean }?,
    filter: ((string) -> boolean)?
): { string }
    local excludeKeys = excludeKeys or {}
    local candidates = {}

    for _, key in pool do
        if excludeKeys[key] then
            continue
        end
        if filter and not filter(key) then
            continue
        end
        table.insert(candidates, key)
    end

    local result = {}
    for _ = 1, amount do
        if #candidates <= 0 then
            break
        end
        local index = math.random(1, #candidates)
        table.insert(result, table.remove(candidates, index))
    end

    return result
end

function GameUpgradeClass.GetExcludedCardKeys(self: Class, extra: { [string]: boolean }?): { [string]: boolean }
    local excludeKeys = table.clone(extra or {})
    for key, data in self:GetCards() do
        local cardInfo = GameUpgradesInfo:GetCard(key)
        if not cardInfo or not cardInfo.IsStackable then
            excludeKeys[key] = true
        elseif cardInfo.StackCap and (data.Stack or 1) >= cardInfo.StackCap then
            excludeKeys[key] = true
        end
    end
    return excludeKeys
end

--

function GameUpgradeClass.Reset(self: Class)
    self.CardMaid:DoCleaning()
    self.GameClass.Replica:SetValues({}, {
        Cards = {},
        Bonuses = {},
        Buffs = {}
    })
    self.BuffData = {}
end

function GameUpgradeClass.Destroy(self: Class)
    self:Reset()
    self.Maid:Destroy()
    self.CardMaid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return GameUpgradeClass
