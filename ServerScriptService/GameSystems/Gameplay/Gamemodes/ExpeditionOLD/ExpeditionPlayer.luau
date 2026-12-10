local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExpeditionHotbar = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionHotbar)
local ExpeditionPhantom = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionPhantom)
local ExpeditionUnit = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionUnit)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local Information = require(ReplicatedStorage.Shared.Information)
local PhantomClass = require(ServerScriptService.GameSystems.PhantomSystem.PhantomUnitClass)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitPlacementClass = require(ServerScriptService.GameSystems.UnitSystem.AbilityInputClass.UnitPlacement)

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)

local ExpeditionPlayer = {}
ExpeditionPlayer.__index = ExpeditionPlayer

type ExpeditionPlayer = typeof(setmetatable(
    {} :: {
        HotbarClass: ExpeditionHotbar.Class,
        GameUnits: { [Types.UnitID]: ExpeditionUnit.Class },
        SessionQuestCompleted: Signal.Signal<string>
    },
    ExpeditionPlayer
))
export type Class = ExpeditionPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

export type SessionQuestConditionCheckType = "Equals" | "NotEquals" | "AtLeast" | "AtMost" | "AnyOf"
export type SessionQuestCondition = {
    CheckType: SessionQuestConditionCheckType,
    Value: any,
    ValueName: string
}

export type SessionQuestObjective = {
    Type: string,
    Description: string,
    Goal: number,
    Conditions: { SessionQuestCondition }?,
    CountMode: "Unique"?,
    UniqueField: string?
}

export type SessionQuestInfo = {
    DisplayName: string,
    Gradient: ColorSequence,

    StartTime: number?,

    Objectives: { [string]: SessionQuestObjective },
    ObjectiveProgress: { [string]: number }?,
    SeenUniqueValues: { [string]: { [any]: boolean } }?,

    Completed: boolean?
}

export type SessionQuests = { [string]: SessionQuestInfo }

function ExpeditionPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, ExpeditionPlayer) :: Class
    setmetatable(ExpeditionPlayer, GamePlayerClass)

    self:UpdatePlacementLimit()
    self.Maid:GiveTask(self.GameClass.GamePlayerAdded:Connect(function()
        self:UpdatePlacementLimit()
    end))
    self.Maid:GiveTask(self.GameClass.GamePlayerRemoved:Connect(function()
        self:UpdatePlacementLimit()
    end))

    self.DefenseUnitLocations = {}
    self.PendingHelperPlacements = {}

    self.SessionQuestCompleted = Signal.new()
    self.Maid:GiveTask(self.SessionQuestCompleted)
    self.Replica:Set({ "SessionQuests" }, {})

    return self
end

-- Update total placement limit cap for the player.
function ExpeditionPlayer.UpdatePlacementLimit(self: Class)
    local base = ExpeditionsInfo.DefaultTotalPlacementCap
    local placementIncrease = self.GameClass.GameUpgrades:GetCalculatedStat("PayloadPlacementCap")
    local playerScaling = #self.GameClass:GetPlayers() * 2

    local hostPlayerClass = self.GameClass:GetHostPlayerClass()
    local treePlacementIncrease = self.GameClass:GetExpeditionUpgradeModifier(hostPlayerClass, {
        "PlacementCapIncrease"
    }, true) or 0

    self.GameClass:SetGlobalUnitPlacementCap(base + placementIncrease + treePlacementIncrease + playerScaling)
end

-- Register hotbar class for normal units
function ExpeditionPlayer.RegisterHotbar(self: Class)
    self.HotbarClass = ExpeditionHotbar.new(self.Player, nil, self.GameClass.GameID)
    self.HotbarClass:Initialize()

    if self.GameClass:IsActive() then
        self.HotbarClass:SetUnitManagement(self.GameClass.Settings.UnitManagement)
        self.HotbarClass:SetMaxSlots(10)
    end

    self.Maid:GiveTask(self.HotbarClass)

    self.Maid:GiveTask(self.GameClass.GameStarted:Connect(function()
        self.HotbarClass:SetMaxSlots(10)
    end))

    self.Maid:GiveTask(self.GameClass.GameCreated:Connect(function()
        self.HotbarClass:SetMaxSlots(Information.MaxHotbarSlots)
        self.HotbarClass:SetUnitManagement(true)
        self.HotbarClass:Reset()
        -- self.HotbarClass:Initialize()
    end))

    self.Maid:GiveTask(self.HotbarClass.UnitRemoved:Connect(function(unitId: string)
        local unitsToDestroy = self:GetUnitsFromUnitID(unitId, true)
        for _, unit in unitsToDestroy do
            self:SellUnit(unit.ID)
        end
    end))
end

function ExpeditionPlayer.StartSessionQuest(self: Class, questId: string, questInfo: SessionQuestInfo)
    local quest: SessionQuestInfo = self.Replica.Data.SessionQuests[questId]

    if quest then
        return warn("You are trying to start a quest that already exists.")
    end

    local formattedQuestInfo = ExpeditionsInfo:FormatTable(questInfo, nil, function(token)
        if not Information:GetAsset(token) then
            return nil
        end
        return Information:GetAssetDisplayName(token)
    end)

    local objectiveProgress = {}

    for objectiveName in questInfo.Objectives do
        objectiveProgress[objectiveName] = 0
    end

    local defaultSettings = {
        StartTime = os.time(),
        SeenUniqueValues = {},
        ObjectiveProgress = objectiveProgress,
        Completed = false
    }

    self.Replica:Set({ "SessionQuests", questId }, TableUtils.Merge(formattedQuestInfo, defaultSettings))
end

-- function ExpeditionPlayer.IncrementSessionQuestObjective(self: Class, questId: string,
-- objectiveName: string, amount: number) local quest: SessionQuestInfo =
-- self.Replica.Data.SessionQuests[questId] if not quest or quest.Completed then return
-- end

--  local objectiveInfo = quest.Objectives[objectiveName] if not objectiveInfo then return
--  end

--  local goal = objectiveInfo.Goal

--  local newProgress = (quest.ObjectiveProgress[objectiveName] or 0) + amount
--  self.Replica:Set({"SessionQuests", questId, "ObjectiveProgress"},
--  math.min(newProgress, goal))

--  if newProgress < goal then return end

--  self.Replica:Set({"SessionQuests", questId, "Completed"}, true)
--  self.SessionQuestCompleted:Fire(questId) end

local function compare(checkType: string, actualValue: any, expectedValue: any): boolean
    if checkType == "Equals" then
        return actualValue == expectedValue
    elseif checkType == "NotEquals" then
        return actualValue ~= expectedValue
    elseif checkType == "AtLeast" then
        return actualValue >= expectedValue
    elseif checkType == "AtMost" then
        return actualValue <= expectedValue
    elseif checkType == "AnyOf" then
        if typeof(actualValue) == "table" then
            return table.find(actualValue, expectedValue) ~= nil
        end
        if typeof(expectedValue) == "table" then
            return table.find(expectedValue, actualValue) ~= nil
        end
        return actualValue == expectedValue
    end
    return false
end

local function evaluateCondition(expectedConditions: {}?, contextData: {}?): boolean
    for _, expected in expectedConditions or {} do
        local value = (contextData or {})[expected.ValueName]
        if value == nil then
            return false
        end
        if not compare(expected.CheckType, value, expected.Value) then
            return false
        end
    end
    return true
end

function ExpeditionPlayer.IncrementSessionObjective(
    self: Class,
    objectiveType: string,
    amount: number,
    contextData: {}?
)
    for questId, quest in self.Replica.Data.SessionQuests do
        if quest.Completed then
            continue
        end

        for objectiveName, objectiveInfo in quest.Objectives do
            if objectiveInfo.Type ~= objectiveType then
                continue
            end
            if not evaluateCondition(objectiveInfo.Conditions, contextData) then
                continue
            end

            local newProgress
            if objectiveInfo.CountMode == "Unique" then
                local uniqueValue = contextData and contextData[objectiveInfo.UniqueField]
                local seen = (quest.SeenUniqueValues and quest.SeenUniqueValues[objectiveName]) or {}
                if uniqueValue == nil or seen[uniqueValue] then
                    continue
                end

                seen[uniqueValue] = true
                self.Replica:Set({ "SessionQuests", questId, "SeenUniqueValues", objectiveName }, seen)
                newProgress = (quest.ObjectiveProgress[objectiveName] or 0) + 1
            else
                newProgress = (quest.ObjectiveProgress[objectiveName] or 0) + amount
            end

            self.Replica:Set(
                { "SessionQuests", questId, "ObjectiveProgress", objectiveName },
                math.min(newProgress, objectiveInfo.Goal)
            )

            if newProgress >= objectiveInfo.Goal then
                self.Replica:Set({ "SessionQuests", questId, "Completed" }, true)
                self.SessionQuestCompleted:Fire(questId)
            end
        end
    end
end

function ExpeditionPlayer.RefreshSessionStateObjective(self: Class, objectiveType: string)
    for questId, quest in self.Replica.Data.SessionQuests do
        if quest.Completed then
            continue
        end

        for objectiveName, objectiveInfo in quest.Objectives do
            if objectiveInfo.Type ~= objectiveType then
                continue
            end

            local progress = 0
            if objectiveType == "AllUnitsHaveBuff" then
                local units = TableUtils.Values(self.GameUnits)
                local allPass = #units > 0

                for _, unit in units do
                    local unitHasMatch = false
                    for _, buff in unit.ReceivedBuffs do
                        if evaluateCondition(objectiveInfo.Conditions, { BuffSource = buff.Replica.Data.Source }) then
                            unitHasMatch = true
                            break
                        end
                    end
                    if not unitHasMatch then
                        allPass = false
                        break
                    end
                end

                progress = allPass and 1 or 0
            end

            self.Replica:Set({ "SessionQuests", questId, "ObjectiveProgress", objectiveName }, progress)

            if progress >= objectiveInfo.Goal then
                self.Replica:Set({ "SessionQuests", questId, "Completed" }, true)
                self.SessionQuestCompleted:Fire(questId)
            end
        end
    end
end

function ExpeditionPlayer.TryPlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
)
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return
    end

    if not self.GameClass:IsActive() then
        self:TryPlacePhantom(unitData, unitId, placementCFrame)
        return
    end

    local result, reason = self:PlaceUnit(unitData, unitId, placementCFrame)
    if result then
        return
    end

    if reason == "InsufficientYen" and self.PlayerClass:GetSettingValue("AutoPlacePhantoms") then
        if unitData.IsHelper and self.PendingHelperPlacements[unitId] then
            self.PlayerClass:SendWarning("Max placement limit reached!")
            return
        end

        self:TryPlacePhantom(unitData, unitId, placementCFrame)
        return
    end

    local reasonWarnings = {
        InsufficientYen = "You don't have enough Yen for that!",
        InvalidPosition = "You cannot place a unit there!",
        MaxPlacement = "Max placement limit reached!"
    }

    self.PlayerClass:SendWarning(reasonWarnings[reason] or reason)
end

function ExpeditionPlayer.StartHelperUnitPlacement(self: Class, helperData: {}, helperId: string)
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return
    end
    local price = helperData.Price
    if not price then
        return
    end

    local totalPlacementCount = self:GetGameUnitCount(true)
    if self:GetTotalUnitPlacementCap() and totalPlacementCount >= self:GetTotalUnitPlacementCap() then
        self.PlayerClass:SendWarning(`You have the maximum amount of unit's placed!`)
        return
    end

    local globalPlacementCap = self.GameClass:GetGlobalUnitPlacementCap()
    if globalPlacementCap and self.GameClass:GetTotalPlacedUnits() >= globalPlacementCap then
        self.PlayerClass:SendWarning(`Maximum amount of unit's placed globally!`)
        return
    end

    local unitData = self:GetMockUnitData(helperData)
    local placementInput = UnitPlacementClass.new({
        Player = self.Player,
        GameClass = self.GameClass,
        UnitData = unitData
    } :: UnitPlacementClass.Parameters)
    self.Maid.UnitPlacement = placementInput :: any

    local inputValue: CFrame? = placementInput:WaitForResponse()
    if not inputValue then
        return
    end

    if not self:HasSufficientYen(price) then
        self.PlayerClass:SendWarning(`You don't have enough Yen!`)
        return
    end

    self.GameClass:FireNodeHook("DestroyNPC", "Checkpoint", helperId)

    self:RemoveYen(price)
    self:PlaceUnit(unitData, nil, inputValue, nil, true)
end

function ExpeditionPlayer.GetMockUnitData(self: Class, helperInfo: ExpeditionsInfo.HelperInfo)
    local trait = if Information.Traits:GetTraitInfo(helperInfo.Trait) then helperInfo.Trait else nil

    -- Validate Stat Potential values
    local statPotentialInfo = helperInfo.StatPotential or {}

    for _, stat in { "Damage", "Range", "SPA" } do
        local potentialInfo = statPotentialInfo[stat] or {}
        local success, result = pcall(
            Information.StatPotential.GetStatValue,
            Information.StatPotential,
            stat,
            potentialInfo.Potential,
            potentialInfo.Range
        )
        if not success or not result then
            statPotentialInfo[stat] = Information.StatPotential:GetPotentialFromValue(stat, 0)
        end
    end

    -- Equipment
    local unitRarity = Information:GetAssetRarity(helperInfo.Asset)
    local isEvolved = Information.Evolutions:IsEvolvedUnit(helperInfo.Asset)
    local slotCount = Information.Equipment:GetTotalSlots(unitRarity, isEvolved)
    local equipmentData = {}

    if slotCount > 0 then
        for index = 1, slotCount do
            equipmentData[tostring(index)] = helperInfo[`Equipment{index}`]
        end
    end

    return {
        Asset = helperInfo.Asset,
        Equipped = true,

        Level = helperInfo.Level or 1,
        MaxPlacements = helperInfo.MaxPlacements,
        Shiny = helperInfo.Shiny == true,
        Trait = trait,
        Ascension = helperInfo.Ascension,
        EquipmentData = equipmentData,

        IsHelper = true,

        StatPotential = {
            Damage = {
                Potential = statPotentialInfo.Damage.Potential,
                Range = statPotentialInfo.Damage.Range
            },
            Range = {
                Potential = statPotentialInfo.Range.Potential,
                Range = statPotentialInfo.Range.Range
            },
            SPA = {
                Potential = statPotentialInfo.SPA.Potential,
                Range = statPotentialInfo.SPA.Range
            }
        }
    }
end

-- Extend AddGameUnit to save placed cframe
function ExpeditionPlayer.AddGameUnit(self: Class, newUnit: ExpeditionUnit.Class, params: GamePlayerClass.AddUnitParams)
    local params = params or {}

    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return GamePlayerClass.AddGameUnit(self, newUnit, params)
    end

    if newUnit:GetUnitData().IsHelper then
        params.IgnorePlacementCount = true
    end

    local addedUnit, consumedHotbarItem = GamePlayerClass.AddGameUnit(self, newUnit, params)

    if newUnit:IsFarm() then
        for slotIndex = 1, self.HotbarClass:GetMaxSlots() do
            local unitId = self.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)
            local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
            if not unitId or not unitData or not unitData.Asset or unitData.IsHelper then
                continue
            end
            if Information:GetAssetType(unitData.Asset) ~= "Unit" then
                continue
            end

            local unitInfo = Information:GetAsset(unitData.Asset)
            local upgrade0Stats = unitInfo and unitInfo.UpgradeInfo and unitInfo.UpgradeInfo[0]
            local isFarm = upgrade0Stats and ((upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0))

            if not isFarm then
                continue
            end

            self.HotbarClass:SetSlot(slotIndex, unitId)
        end
    end

    local status = self.GameClass:GetStatus()
    local isWaveNode = self.GameClass:IsWaveNode(status)
    local sectionCF = self.GameClass.CurrentSectionCF

    self.DefenseUnitLocations[newUnit.ID] = (isWaveNode and sectionCF) and sectionCF:ToObjectSpace(newUnit:GetCFrame())
        or newUnit:GetCFrame()

    newUnit.Maid:GiveTask(newUnit.CFrameChanged:Connect(function(
        newCFrame: CFrame,
        forcePlace: boolean,
        speed: number,
        doNotSave: boolean
    )
        local status = self.GameClass:GetStatus()
        local isWaveNode = self.GameClass:IsWaveNode(status)
        if self.DefenseUnitLocations[newUnit.ID] and isWaveNode and not doNotSave then
            local sectionCF = self.GameClass.CurrentSectionCF
            self.DefenseUnitLocations[newUnit.ID] = sectionCF and sectionCF:ToObjectSpace(newCFrame) or newCFrame
        end
    end))

    newUnit.Maid:GiveTask(function()
        self.DefenseUnitLocations[newUnit.ID] = nil
    end)

    return addedUnit, consumedHotbarItem
end

function ExpeditionPlayer.CalculateFarmCost(self: Class, baseCost: number): number
    local cost = baseCost

    local farmPriceReduction = self.GameClass:GetExpeditionUpgradeModifier(self.PlayerClass, { "FarmPriceReduction" })
        or 0
    cost = math.floor(cost * (1 - (farmPriceReduction / 100)))

    local hasFreeFirstFarm = self.GameClass:GetExpeditionUpgradeModifier(self.PlayerClass, { "FirstFarmFree" }) or 0

    if hasFreeFirstFarm > 0 then
        local placedFarmCount = 0

        for _, gameUnit in self.GameUnits do
            -- if gameUnit:GetUnitData().IsHelper then --helper is a hired npc usually,
            -- not part of ur team, they are not counted towards placement limits continue
            -- end

            if gameUnit:IsFarm() then
                placedFarmCount += 1
            end
        end

        if placedFarmCount == 0 then
            cost = 0
        end
    end

    return cost
end

-- Extend GamePlayerClass.GetPlacementCost
function ExpeditionPlayer.GetPlacementCost(self: Class, unitData: Types.UnitData): number
    local unitInfo = Information:GetAsset(unitData.Asset)
    assert(unitInfo, `Unit info not found for unit: {unitData.Asset}`)

    local placementStats = unitInfo.UpgradeInfo[0]
    local isFarm = (placementStats.HitboxType == "Farm") or ((placementStats.Farm or 0) > 0)
    local cost = GamePlayerClass.GetPlacementCost(self, unitData)

    if isFarm then
        return self:CalculateFarmCost(cost)
    end
    return cost
end

function ExpeditionPlayer.GetUnitNonHelperCount(self: Class, unitName: string)
    local total = self:GetUnitPlacementCount(unitName)
    local helperCount = 0
    for _, gameUnit in self.GameUnits do
        if gameUnit:GetUnitName() == unitName and gameUnit:GetUnitData().IsHelper then
            helperCount += 1
        end
    end
    return total - helperCount
end

-- Override GamePlayerClass.IsPlacementLimitAllowed
function ExpeditionPlayer.IsPlacementLimitAllowed(self: Class, unitName: string, unitData: {}?): boolean
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
    end

    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local gameClass = self.GameClass
    local isTraitless = gameClass.GameModifiers:Get("Traitless")

    local unitData = unitData or {}
    local trait = isTraitless and "" or unitData.Trait
    local traitInfo = Information.Traits:GetTraitInfo(trait) or {}

    -- local placementCount = self:GetUnitPlacementCount(unitName)
    local limit = 1 --traitInfo.PlacementLimit or unitInfo.PlacementLimit

    -- local upgrade0Stats = unitInfo.UpgradeInfo[0] if upgrade0Stats then local isFarm =
    -- (upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0) if isFarm
    -- then local farmPlacementIncrease =
    -- self.PlayerClass:GetExpeditionBuildingData({"AdditionalFarms"}, true) or 0 limit +=
    -- farmPlacementIncrease end end

    -- Helper's have no limit.
    if unitData.IsHelper then
        return true
    end

    local placementCount = self:GetUnitNonHelperCount(unitName)
    return placementCount < limit
end

-- Override GamePlayerClass.CreateUnit to create an ExpeditionUnit
function ExpeditionPlayer.CreateUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: string,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    params: {}?
): ExpeditionUnit.Class?
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return GamePlayerClass.CreateUnit(self, unitData, unitId, placementCFrame, forcePlace, params)
    end
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local params = params or {}
    local dataCopy = table.clone(unitData)
    local skinName = self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    -- Unit's placed from hotbar have no traits.
    if not unitData.IsHelper then
        dataCopy.Trait = nil
        -- unitId = nil
    end

    return ExpeditionUnit.new({
        Owner = self.Player,
        GamePlayerID = tostring(self.Replica.Id),
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,
        CanRelocate = false,
        IsClone = params.IsClone,
        IsSubUnit = params.IsSubUnit,

        EquipmentData = dataCopy.EquipmentData,

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,
        GamePlayerClass = self,

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = params.SelectedOnPlacement
    } :: ExpeditionUnit.Parameters)
end

-- Override default GamePlayerClass.PlaceUnit behavior
function ExpeditionPlayer.PlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    selectedOnPlacement: boolean?,
    params: {}?
)
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return GamePlayerClass.PlaceUnit(
            self,
            unitData,
            unitId,
            placementCFrame,
            forcePlace,
            selectedOnPlacement,
            params
        )
    end
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end
    local params = params or {}

    local playerUnitData = self.PlayerClass:GetUnitData(unitId)
    if not playerUnitData and not unitData.IsHelper then
        return
    end

    if
        unitData.IsHelper
        and unitId
        and not self.HotbarClass:GetItem(unitId)
        and not self.HotbarClass:GetIndexFromAssetID(unitId)
    then
        return nil, "MaxPlacement"
    end

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local canPlace, reason = self:CanPlaceUnit(unitData, unitId, placementCFrame, forcePlace)
    if not canPlace then
        return nil, reason
    end

    if unitId then
        local placementCost = self:GetPlacementCost(unitData)
        if not placementCost or not self:HasSufficientYen(placementCost) then
            return nil, "InsufficientYen"
        end
        self:RemoveYen(placementCost)
    end

    local newUnit = self:CreateUnit(unitData, unitId, placementCFrame, forcePlace, {
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = selectedOnPlacement
    })
    if params.AutoAbilities ~= nil then
        self.AutoAbilityOverrides[newUnit.ID] = params.AutoAbilities == true
    end

    self:AddGameUnit(newUnit, {
        Init = true,
        AutoUpgradeDisabled = params.AutoUpgradeDisabled
    })

    self:ConsumeHotbarItem(unitId, unitData)

    self.PlayerClass:IncrementQuestObjective("PlaceUnit", 1, {
        AssetName = unitName,
        Gamemode = self.GameClass:GetGamemode()
    })

    return newUnit
end

function ExpeditionPlayer.PlacePhantom(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
): (PhantomClass.Class?, string?)
    if self.GameClass:GetGamemode() ~= "Expedition" then
        self:WarnWrongPlacementGamemode("Expedition")
        return GamePlayerClass.PlacePhantom(self, unitData, unitId, placementCFrame)
    end
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local playerUnitData = self.PlayerClass:GetUnitData(unitId)
    if not playerUnitData and not unitData.IsHelper then
        return
    end

    if unitData.IsHelper then
        if not unitId or not self.PendingHelperPlacements or self.PendingHelperPlacements[unitId] then
            return nil, "MaxPlacement"
        end
        if not self.HotbarClass:GetItem(unitId) and not self.HotbarClass:GetIndexFromAssetID(unitId) then
            return nil, "MaxPlacement"
        end
    end

    local canPlace, reason = self:CanPlaceUnit(unitData, unitId, placementCFrame)
    if not canPlace then
        return nil, reason
    end

    local dataCopy = table.clone(unitData)
    if not unitData.IsHelper then
        dataCopy.Trait = nil
    end
    local skinName = self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    local parameters = {
        Owner = self.Player,
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,

        GamePlayerClass = self,
        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        SelectedOnPlacement = false
    } :: PhantomClass.Params

    local newUnit = ExpeditionPhantom.new(parameters)
    newUnit:Initialize()

    self.NextPhantomPlaceOrder += 1
    newUnit:SetPlaceOrder(self.NextPhantomPlaceOrder)

    self.Maid:GiveTask(newUnit)
    self.GamePhantoms[newUnit.ID] = newUnit
    if unitData.IsHelper and unitId and self.PendingHelperPlacements then
        self.PendingHelperPlacements[unitId] = true
    end
    self.PhantomPlaced:Fire(newUnit)
    self:IncrementUnitPlacementCount(unitName)

    newUnit.Maid:GiveTask(function()
        self.GamePhantoms[newUnit.ID] = nil
        if unitId and self.PendingHelperPlacements then
            self.PendingHelperPlacements[unitId] = nil
        end
        self:DecrementUnitPlacementCount(unitName)
        self.PhantomRemoved:Fire(newUnit)
    end)

    if self.PlayerClass:GetSettingValue("AutoUpgradeOnPlacement") and newUnit:IsUpgradeable() then
        local priority = newUnit:IsFarm() and 1 or 2
        self:ChangeUnitAutoUpgradePriority(newUnit.ID, priority)
    end

    return newUnit
end

-- Extend GamePlayerClass.Reset to cleanup expedition stuff too
function ExpeditionPlayer.Reset(self: Class, newParameters: Parameters?)
    GamePlayerClass.Reset(self, newParameters)

    -- GameCreated reloads the hotbar before the previous run's farms are removed.
    for slotIndex = 1, self.HotbarClass:GetMaxSlots() do
        local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
        if not unitData or not unitData.Asset or unitData.IsHelper then
            continue
        end
        if Information:GetAssetType(unitData.Asset) ~= "Unit" then
            continue
        end

        local unitInfo = Information:GetAsset(unitData.Asset)
        local upgrade0Stats = unitInfo and unitInfo.UpgradeInfo and unitInfo.UpgradeInfo[0]
        local isFarm = upgrade0Stats and ((upgrade0Stats.HitboxType == "Farm") or ((upgrade0Stats.Farm or 0) > 0))
        if isFarm then
            self.HotbarClass.Replica:Set(
                { "Slots", tostring(slotIndex), "PlacementCost" },
                self:CalculateFarmCost(upgrade0Stats.Cost)
            )
        end
    end

    self.Maid.UnitPlacement = nil
    self.Replica:Set({ "SessionQuests" }, {})
    self.NextRollBonus = nil
    self.FreeNextHire = nil
    self.Replica:Set({ "FreeNextHire" }, nil)
end

return ExpeditionPlayer
