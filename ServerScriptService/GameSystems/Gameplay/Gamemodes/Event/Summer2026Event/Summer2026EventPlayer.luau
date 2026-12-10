local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local GamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GamePlayerClass)
local Nodes = require(ReplicatedStorage.Nodes)

local SummerFishingPlayer = {}
SummerFishingPlayer.__index = SummerFishingPlayer

type SummerFishingPlayer = typeof(setmetatable({} :: {}, SummerFishingPlayer))
export type Class = SummerFishingPlayer & GamePlayerClass.Class
export type Parameters = GamePlayerClass.Parameters

function SummerFishingPlayer.new(player: Player, params: GamePlayerClass.Parameters?): Class
    local params: GamePlayerClass.Parameters = TableUtils.Merge(params or {}, {})
    local self = setmetatable(GamePlayerClass.new(player, params) :: any, SummerFishingPlayer) :: Class
    setmetatable(SummerFishingPlayer, GamePlayerClass)
    return self
end

function SummerFishingPlayer.RegisterHotbar(self: Class)
    -- local Summer2026EventHotbar = require(script.Parent.Summer2026EventHotbar)

    -- self.HotbarClass = Summer2026EventHotbar.new(self.Player, self.Parameters :: any)
    -- self.HotbarClass:Initialize() self.Maid:GiveTask(self.HotbarClass)

    local Summer2026EventHotbar = require(script.Parent.Summer2026EventHotbar)
    return GamePlayerClass.RegisterHotbar(self, Summer2026EventHotbar)

    -- self.HotbarClass.UnitRemoved:Connect(function(unitId: string) -- don't sell units
    -- that get trashed local unitsToDestroy = self:GetUnitsFromUnitID(unitId, true) for
    -- _, unit in unitsToDestroy do self:SellUnit(unit.ID) end end)
end

function SummerFishingPlayer.GetFishLootPool(
    self: Class,
    lootPool: { { string | Types.RewardEntry } },
    rodInfo: Types.AssetInfo,
    rarity: Types.Rarity
)
    local pool = table.clone(lootPool)

    for index = #pool, 1, -1 do
        local reward = pool[index]

        if typeof(reward) ~= "string" then
            continue
        end
        local assetInfo = Information:GetAsset(reward)
        if not assetInfo or assetInfo.Type ~= "Unit" then
            continue
        end

        if not self:IsPlacementLimitAllowed(reward) then
            table.remove(pool, index)
        end
    end

    if #pool <= 0 then -- Add random simple fish in replacement (?)
        return { "Fish1", "Fish3" }
    end

    return pool
end

function SummerFishingPlayer.GetVariantChance(self: Class)
    return Nodes.FISHING_GET_VARIANT_CHANCE:InvokeSelfForPlayer(self.Player) or 0.1
end

function SummerFishingPlayer.GetMockUnitData(
    self: Class,
    unitName: string,
    rewardEntry: Types.RewardEntry?,
    extraData: {}?
)
    local extraData = extraData or {}
    local unitInfo = Information:GetAsset(unitName)
    local unitRarity = unitInfo and unitInfo.Rarity or "Mythic"
    local random = Random.new()

    -- mythic+ units have a 10% chance to roll as a "variant" (shiny) with better min stat
    -- potential (SS vs B).
    local isVariant = rewardEntry and rewardEntry.IsVariant
        or table.find(Information.OrderedRarities, unitRarity)
                >= table.find(Information.OrderedRarities, "Mythic")
            and random:NextNumber() <= self:GetVariantChance()
    if extraData.IsStartingUnit then
        isVariant = false
    end

    local shiny = isVariant
    local skins = {
        ["GokuSS1EVO"] = "SummerGokuSkin",
        ["CrocodileEVO"] = "SummerCrocodileSkin",
        ["SinbadEVO"] = "SummerSinbadSkin",
        ["HarribelEVO"] = "SummerHarribelSkin"
    }
    local skin = isVariant == true and skins[unitName] or nil

    local minStat = Information.StatPotential:GetGradeOrder(isVariant and "SS" or "B")
    local statPotential = {
        Damage = Information.StatPotential:RollStatPotential(minStat, nil),
        Range = Information.StatPotential:RollStatPotential(minStat, nil),
        SPA = Information.StatPotential:RollStatPotential(minStat, nil)
    }

    local equipment = {}
    for slotIndex, equipmentData in Information.Equipment:GiveUnitGuaranteedEquipment(unitName) do
        equipment[tostring(slotIndex)] = equipmentData
    end
    return {
        Asset = unitName,
        Level = Information.UnitLevelInfo.MaxLevel,
        MaxPlacements = 1,
        Id = unitName,
        StatPotential = statPotential,
        EquipmentData = equipment,
        Shiny = shiny,
        Skin = skin,
        MockUnit = true,
        IsStartingUnit = extraData.IsStartingUnit,
        FusionStar = 1
    }
end

-- function SummerFishingPlayer.CanPlaceUnit(self: Class, unitData: Types.UnitData,
-- unitId: Types.UnitID?, placementCFrame: CFrame, forcePlace: boolean?): (boolean,
-- string?) if unitId and not UnitUtils:IsUnitNameFarm(unitData.Asset) then -- Reject if
-- this exact catch is already a real unit or a queued phantom local existing =
-- self:GetUnitsFromUnitID(unitId, true) if #existing > 0 then return false,
-- "MaxPlacement" end end return GamePlayerClass.CanPlaceUnit(self, unitData, unitId,
-- placementCFrame, forcePlace) end

-- function SummerFishingPlayer.IsPlacementLimitAllowed(self: Class, unitName: string,
-- unitData: {}?): boolean if UnitUtils:IsUnitNameFarm(unitName) then return
-- GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData) end

--  return true end

function SummerFishingPlayer.IsPlacementLimitAllowed(self: Class, unitName: string, unitData: {}?): boolean
    local parameters = self.GameClass:GetParameters()
    if parameters.Gamemode ~= "Event" or parameters.EventId ~= "Summer2026Event" then
        self:WarnWrongPlacementGamemode("Summer2026Event")
        return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
    end
    local unitData = unitData or {}
    if unitData.MirrorCopy and not UnitUtils:IsUnitNameFarm(unitName) then
        return true
    end
    return GamePlayerClass.IsPlacementLimitAllowed(self, unitName, unitData)
end

function SummerFishingPlayer.PlaceUnit(self: Class, unitData, unitId, ...)
    local parameters = self.GameClass:GetParameters()
    if parameters.Gamemode ~= "Event" or parameters.EventId ~= "Summer2026Event" then
        self:WarnWrongPlacementGamemode("Summer2026Event")
        return GamePlayerClass.PlaceUnit(self, unitData, unitId, ...)
    end

    local unit, reason = GamePlayerClass.PlaceUnit(self, unitData, unitId, ...)
    if not unit then
        return unit, reason
    end

    -- If intended, use MockUnit if not unit.Replica.Data.UnitData.IsStartingUnit then
    -- self.PlayerClass:IncrementFishItemsUsed(1) end

    return unit, reason
end

function SummerFishingPlayer.AddGameUnit(self: Class, newUnit, params)
    local unit, consumedHotbarItem = GamePlayerClass.AddGameUnit(self, newUnit, params)
    local parameters = self.GameClass:GetParameters()
    local unitId = unit:GetUnitID()
    local unitData = unit:GetUnitData()

    -- Automatic placements must also free fully placed team slots.
    if
        parameters.Gamemode == "Event"
        and parameters.EventId == "Summer2026Event"
        and unitId
        and not unitData.MockUnit
        and not self:IsPlacementLimitAllowed(unitData.Asset, unitData)
    then
        self.HotbarClass:HideFullyPlacedSlot(unitId)
    end

    return unit, consumedHotbarItem
end

function SummerFishingPlayer.PlacePhantom(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
): (
    index<index<GamePlayerClass.Class, "GamePhantoms">, string>? | false,
    string?
)
    local unitName = unitData and unitData.Asset

    for _, unitClass in self.GamePhantoms do
        local unitId = unitClass.Replica.Data.UnitId

        if unitClass:GetUnitName() == unitName and unitData.MockUnit then
            return false, "MaxPlacement"
        end
    end

    return GamePlayerClass.PlacePhantom(self, unitData, unitId, placementCFrame)
end

-- !! Fusion/Merging is now just like sebby creator spotlight's merge.

-- function SummerFishingPlayer.ClearFusionStarBuffs(self: Class, unit) local
-- existingBuffs = unit:GetMetaValue("FusionStarBuffs") or {} for _, buff in existingBuffs
-- do if buff and buff.Destroy then buff:Destroy() end end
-- unit:SetMetaValue("FusionStarBuffs", {}) end

-- function SummerFishingPlayer.GetFusionStarFromUnitData(self: Class, unitData: {}?):
-- number local fusionStar = unitData and unitData.FusionStar if typeof(fusionStar) ~=
-- "number" then return 1 end return math.clamp(fusionStar, 1, FusionInfo.MaxStar) end

-- function SummerFishingPlayer.ApplyFusionStarBuffs(self: Class, unit, fusionStar:
-- number) self:ClearFusionStarBuffs(unit)

--  local starBonuses = FusionInfo.StarStatBonuses[fusionStar] if not starBonuses or
--  fusionStar <= 1 then return end

--  local appliedBuffs = {}

--  local damageBuff = unit:ApplyBuff(unit, { Stat = "Damage", Type = "Multiply", Value =
--  starBonuses.Damage, SourceText = FusionBuffSourceText, }) table.insert(appliedBuffs,
--  damageBuff)

--  local rangeBuff = unit:ApplyBuff(unit, { Stat = "Range", Type = "Multiply", Value =
--  starBonuses.Range, SourceText = FusionBuffSourceText, }) table.insert(appliedBuffs,
--  rangeBuff)

--  local spaBuff = unit:ApplyBuff(unit, { Stat = "SPA", Type = "Multiply", Value =
--  -starBonuses.SPAReduction, SourceText = FusionBuffSourceText, })
--  table.insert(appliedBuffs, spaBuff)

--  unit:SetMetaValue("FusionStarBuffs", appliedBuffs) end

-- function SummerFishingPlayer.SetFusionStar(self: Class, unit, fusionStar: number)
-- fusionStar = math.clamp(fusionStar, 1, FusionInfo.MaxStar)

--  local unitData = table.clone(unit:GetUnitData()) unitData.FusionStar = fusionStar
--  unit.Replica:Set({ "UnitData" }, unitData)

--  -- Grant Lucky Rod if fusionStar >= 3 and not
--  self.PlayerClass:HasFishingRod("LuckyRod") then
--  self.PlayerClass:AddFishingRod("LuckyRod")
--  self.PlayerClass:PromptObtainedRewardSlots({{ Asset = "LuckyRod", Amount = 1 }}) end

--  unit:SetAttribute("FusionStar", fusionStar) self:ApplyFusionStarBuffs(unit,
--  fusionStar) end

-- function SummerFishingPlayer.ApplyFusionStarToUnit(self: Class, unit) local unitData =
-- unit:GetUnitData() local fusionStar = self:GetFusionStarFromUnitData(unitData)
-- unit:SetAttribute("FusionStar", fusionStar) end

-- function SummerFishingPlayer.AddGameUnit(self: Class, newUnit, params)
-- GamePlayerClass.AddGameUnit(self, newUnit, params) self:ApplyFusionStarToUnit(newUnit)
-- end

-- function SummerFishingPlayer.Request_SetFusionStarDev(self: Class, gameUnitId: string,
-- fusionStar: number) if not RunService:IsStudio() then return end

--  local unit = self.GameUnits[gameUnitId] if not unit then return end

--  self:SetFusionStar(unit, fusionStar) end

-- function SummerFishingPlayer.GetMergeState(self: Class, hostGameUnitId: string) local
-- hostUnit = self.GameUnits[hostGameUnitId] if not hostUnit then return { CanMerge =
-- false, Reason = "Unit not found.", FusionStar = 1, } end

--  local candidateResult = FusionUtils.GetMergeCandidates(self.GameUnits, hostUnit)
--  return { CanMerge = candidateResult.CanMerge, Reason = candidateResult.Reason,
--  FusionStar = hostUnit:GetAttribute("FusionStar") or 1, PartnerIds =
--  candidateResult.PartnerIds, } end

-- function SummerFishingPlayer.MergeGameUnit(self: Class, hostGameUnitId: string):
-- boolean local hostUnit = self.GameUnits[hostGameUnitId] if not hostUnit then
-- self.PlayerClass:SendWarning("Unit not found.") return false end

--  local mergeState = self:GetMergeState(hostGameUnitId) if not mergeState.CanMerge then
--  if mergeState.Reason then self.PlayerClass:SendWarning(mergeState.Reason) end return
--  false end

--  local partnerIds = mergeState.PartnerIds or {} for _, partnerId in partnerIds do local
--  partnerUnit = self.GameUnits[partnerId] if partnerUnit then partnerUnit:Destroy() end
--  end

--  local newFusionStar = (hostUnit:GetAttribute("FusionStar") or 1) + 1
--  hostUnit:SetUpgrade(0) self:SetFusionStar(hostUnit, newFusionStar)

--  return true end

-- function SummerFishingPlayer.Request_MergeGameUnit(self: Class, hostGameUnitId: string)
-- local playerClass = self.self.PlayerClass local isAllowed =
-- playerClass:Debounce("Request_MergeSummerFishingGameUnit", .25) if not isAllowed then
-- return end

--  self:MergeGameUnit(hostGameUnitId) end

function SummerFishingPlayer.Reset(self: Class, newParameters: Parameters?)
    GamePlayerClass.Reset(self, newParameters)
    self.HotbarClass.Maid.UnitPlacement = nil
end

return SummerFishingPlayer
