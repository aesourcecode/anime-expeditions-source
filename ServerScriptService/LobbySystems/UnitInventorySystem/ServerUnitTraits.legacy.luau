local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Traits = Information.Traits
local cachedTraitPities = {}
local rollingLocks = {}

local function getTraitPities()
    if next(cachedTraitPities) then
        return cachedTraitPities
    end

    for trait, data in Information.Traits.TraitData do
        if not data.Pity then
            continue
        end
        cachedTraitPities[trait] = data.Pity
    end
    return cachedTraitPities
end

local function getTraitOnUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]
    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    return unitData.Trait or nil
end

local function isTraitFiltered(player: Player, trait: string): boolean
    local playerClass = PlayerClasses[player]
    local isFiltered = playerClass:Get({ "Settings", "TraitFiltering", trait })
    if isFiltered == nil then
        isFiltered = Information.Settings.Default.TraitFiltering[trait]
    end
    return isFiltered
end

local function getTraitLootPlan(): LootPlan.SingleLootPlan
    local lootPlan = LootPlan.newSingle()

    for trait, traitData in Traits.TraitData do
        lootPlan:AddLoot(trait, traitData.Chance)
    end
    return lootPlan
end

local function rollTrait(): string
    local lootPlan = getTraitLootPlan()
    local rolledTrait = lootPlan:GetRandomLoot()
    return rolledTrait
end

local function rollTraitWithChance(chance: number?): string?
    if math.random() > chance then
        return nil
    end
    return rollTrait()
end

-- Return's a trait name at or above `minRarity` `luck` distributes extra chance towards
-- rarer traits, giving more based off rarity order.
local function rollTraitMinRarity(minRarity: string, excludedTraits: { string }, luck: number?): string?
    local minOrder = table.find(Information.OrderedRarities, minRarity) or 1
    local luckMultiplier = 1
    local lootPlan = LootPlan.newSingle()

    for trait, traitData in Traits.TraitData do
        if excludedTraits and table.find(excludedTraits, trait) then
            continue
        end
        local traitOrder = table.find(Information.OrderedRarities, traitData.Rarity) or 0
        if traitOrder >= minOrder then
            local adjustedChance = traitData.Chance * math.pow(luckMultiplier, traitOrder)
            lootPlan:AddLoot(trait, adjustedChance)
        end
    end

    return lootPlan:GetRandomLoot()
end

local function addTraitHistory(playerClass: PlayerClasses.Class, unitId: string, traitName: string)
    local traitHistory = playerClass:Get({ "UnitData", unitId, "TraitHistory" }) or {}

    table.insert(traitHistory, 1, { traitName, os.time() })
    if #traitHistory > 50 then
        table.remove(traitHistory)
    end

    playerClass:ReconcilePath({ "UnitData", unitId, "TraitHistory" })
    playerClass:SetDeferred({ "UnitData", unitId, "TraitHistory" }, traitHistory, 1)
end

local function rollTraitOnUnit(player: Player, unitId: string)
    local playerClass = PlayerClasses[player]

    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local lootPlan = getTraitLootPlan()
    local rolledTrait = lootPlan:GetRandomLoot()
    assert(rolledTrait, `Problem rolling trait for {player.Name}`)

    local rolledInfo = Traits.TraitData[rolledTrait]
    local pity = unitData.TraitPity or {}
    assert(pity, `Trait pity not found in player replica for {player.Name}`)

    local previousTrait = unitData.Trait
    local traitPities = getTraitPities()

    for trait, traitPity in traitPities do
        local current = pity[trait] or 0

        if current + 1 < traitPity then
            pity[trait] = current + 1
            continue
        end

        if current + 1 >= traitPity then
            -- Only change if rolled trait is more common than the pitied (also so if you
            -- hit 2 pities it picks higher one)
            local traitInfo = Traits.TraitData[trait]
            if rolledInfo.Chance > traitInfo.Chance then
                rolledTrait, rolledInfo = trait, traitInfo
            end
        end
    end

    -- Only reset pity for rolled trait
    for trait, traitPity in traitPities do
        if rolledTrait == trait then
            pity[trait] = 0
            break
        end
    end

    if rolledTrait == "Unbound" and not playerClass:HasTitle("Divinity") then
        playerClass:AddTitle("DivinityTitle")
    end

    local traitRollAmount = unitData.TraitRollAmount or 0
    playerClass:SetValues({ "UnitData", unitId }, {
        Trait = rolledTrait,
        TraitRollAmount = traitRollAmount + 1
    })

    local context = {
        AssetName = unitData.Asset,
        Trait = rolledTrait,
        Rarity = rolledInfo.Rarity,
        RarityOrder = table.find(Information.OrderedRarities, rolledInfo.Rarity),
        TraitRollAmount = traitRollAmount + 1
    }
    playerClass:IncrementQuestObjective("RollTrait", 1, context)
    playerClass:TryAddBadges(context)

    addTraitHistory(playerClass, unitId, rolledTrait)

    -- Defer pity updates for mythic traits (so players don't know what trait they got
    -- until after animation)
    if rolledInfo.Rarity == "Mythic" then
        playerClass:SetDeferred({ "UnitData", unitId, "TraitPity" }, pity, 0.5)
    else
        playerClass:Set({ "UnitData", unitId, "TraitPity" }, pity)
    end

    -- Since we allow client to spam queue reroll events, make sure queued events don't
    -- accidentally roll past mythic traits during their ui animation
    if rolledInfo.Rarity == "Mythic" then
        playerClass:SetDebounce("RollTrait", 1.5)
    elseif isTraitFiltered(player, rolledTrait) then
        playerClass:SetDebounce("RollTrait", 0.5)
    end

    local previousTraitAura = previousTrait and ReplicatedStorage.Assets.TraitAuras:FindFirstChild(previousTrait)
    local traitAura = ReplicatedStorage.Assets.TraitAuras:FindFirstChild(rolledTrait)
    if traitAura ~= previousTraitAura then
        playerClass:UpdateUnitModel(unitId)
    end

    return rolledTrait
end

local function getSource(): {}
    return {
        SourceType = "RerollStation"
    }
end

local function rollUnitTrait(player: Player, unitId: string, isSkipping: boolean?)
    local playerClass = PlayerClasses[player]
    if rollingLocks[player] then
        return
    end
    rollingLocks[player] = true

    local source = getSource()

    local ok, result = pcall(function()
        if not playerClass:Debounce("RollTrait", Information.Traits.RerollDebounce) then
            return
        end
        if playerClass:IsInGamePlace() then
            warn(`Player {player.Name} is in game place!`)
            return
        end
        local unitData = playerClass:GetUnitData(unitId)
        if not unitData then
            return
        end

        local unitInfo = Information:GetAsset(unitData.Asset)
        if not unitInfo then
            return
        end
        if unitInfo.BlockRerolls == true then
            playerClass:SendWarning("This unit cannot reroll traits or stats!")
            return
        end

        -- Since we allow client to spam queue reroll events, make sure queued events
        -- don't accidentally roll past filtered traits
        local currentTrait = unitData.Trait
        if currentTrait then
            if isTraitFiltered(player, currentTrait) and not isSkipping then
                return
            end
        end

        if not playerClass:TryRemoveItem(Traits.RerollItem, Traits.ItemsPerRoll, source) then
            playerClass:SendWarning("You don't have enough to roll!")
            return
        end

        local result = rollTraitOnUnit(player, unitId)
        if result then
            playerClass:IncrementStat("TraitsRerolled", 1)
        end
        return result
    end)

    rollingLocks[player] = nil

    if not ok then
        return
    end

    return result
end

Players.PlayerRemoving:Connect(function(player: Player)
    rollingLocks[player] = nil
end)

-- Server
Nodes.ROLL_TRAIT:IgnoreClient()
Nodes.ROLL_TRAIT:Connect(rollTrait)

Nodes.ROLL_TRAIT_CHANCE:IgnoreClient()
Nodes.ROLL_TRAIT_CHANCE:Connect(rollTraitWithChance)

Nodes.ROLL_TRAIT_MIN_RARITY:IgnoreClient()
Nodes.ROLL_TRAIT_MIN_RARITY:Connect(rollTraitMinRarity)

-- Client & Server
Nodes.ROLL_UNIT_TRAIT:Connect(rollUnitTrait)
