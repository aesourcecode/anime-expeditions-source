local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Information = require(ReplicatedStorage.Shared.Information)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Config = require(script.Parent.Config)

local Effects = {}

function Effects.GetEquipmentAsset(recipeId)
    return Config.EquipmentAssets[recipeId]
end

function Effects.GetRecipeAsset(recipeId, recipe)
    if recipe and recipe.Trait then
        return "ExpeditionTome"
    end
    return Config.EquipmentAssets[recipeId] or Config.RecipeAssets[recipeId] or recipeId
end

function Effects.GetRecipeIcon(recipeId, recipe)
    local info = Information:GetAsset(Effects.GetRecipeAsset(recipeId, recipe))
    return info and info.Icon
end

function Effects.GetUnitPool()
    local units = {}
    for name, info in Information.Units do
        local stats = type(info) == "table" and info.UpgradeInfo and info.UpgradeInfo[0]
        local update = type(info) == "table" and info.Update
        if
            stats
            and not stats.Unplaceable
            and not info.Unobtainable
            and not info.Hidden
            and info.Rarity ~= "Godly"
            and not (Information.Evolutions and Information.Evolutions:GetFirstEvolvedUnit(name))
            and type(update) == "number"
            and update >= Config.TemporaryUnitMinimumUpdate
            and update <= Information.Update
        then
            table.insert(units, name)
        end
    end
    table.sort(units)
    return units
end

function Effects.GetFinalBossType(mode)
    local configured = mode.MapData and mode.MapData.FinalBossType
    if configured then
        return mode:GetEnemyInfoFromType(configured) and configured or nil
    end
    local best, highest = nil, -1
    for enemyType in mode:GetEnemyTypes() do
        local index = tonumber(enemyType:match("^Boss%s+(%d+)$"))
        if index and index > highest then
            best, highest = enemyType, index
        end
    end
    return best or (mode:GetEnemyInfoFromType("Boss") and "Boss")
end

local function getRecipeTrait(mode, recipeId)
    local state = mode.SoulFurnaceState
    local recipe = state and state.Config.Recipes[recipeId]
    return recipe and recipe.Trait
end

local function isMythicTraitAvailable(trait)
    local info = Information.Traits:GetTraitInfo(trait)
    return info ~= nil and info.Rarity == "Mythic" and not info.Hidden and not info.Unobtainable
end

-- Hotbar slots holding the equipment's own unit that can still take it, with the
-- equipment the slot's copy starts from.
local function getHotbarTargets(gamePlayer, asset)
    local info = Information.Equipment:GetInfo(asset)
    local equipmentType = Information.Equipment:GetEquipmentType(asset)
    local hotbar = gamePlayer.HotbarClass
    local targets = {}
    for index = 1, hotbar:GetMaxSlots() do
        local unitData = hotbar:GetSlotData(index) and hotbar:GetAssetDataFromSlotIndex(index)
        if
            not unitData
            or Information:GetAssetType(unitData.Asset) ~= "Unit"
            or not Information:IsUnitAllowed(info.Unit, unitData.Asset)
        then
            continue
        end
        -- EquipmentData replaces the saved equipment ids, so carry those over too.
        local equipmentData = {}
        for slot, data in unitData.EquipmentData or gamePlayer.PlayerClass:GetUnitEquipmentData(unitData) do
            if data.Asset == asset then
                equipmentData = nil
                break
            end
            equipmentData[tostring(slot)] = data
        end
        local slot = equipmentData and UnitUtils:GetFreeEquipmentSlotIndex(unitData.Asset, equipmentData, equipmentType)
        if slot then
            table.insert(targets, { Index = index, UnitData = unitData, EquipmentData = equipmentData, Slot = slot })
        end
    end
    return targets
end

-- Placed copies of the equipment's own unit that can still take it.
local function getEquipmentTargets(gamePlayer, asset)
    local info = Information.Equipment:GetInfo(asset)
    local equipmentType = Information.Equipment:GetEquipmentType(asset)
    local targets = {}
    for _, unit in gamePlayer:GetUnits() do
        if unit:IsClone() or not Information:IsUnitAllowed(info.Unit, unit:GetUnitName()) then
            continue
        end
        local equipped = false
        for _, data in unit:GetEquipmentData() or {} do
            if data.Asset == asset then
                equipped = true
                break
            end
        end
        if not equipped and unit:GetFreeEquipmentSlotIndex(equipmentType) then
            table.insert(targets, unit)
        end
    end
    return targets
end

function Effects.CanApply(mode, player, recipeId)
    local gamePlayer = mode:GetGamePlayer(player)
    if not gamePlayer then
        return false, "NotParticipant"
    end
    local equipment = Config.EquipmentAssets[recipeId]
    local trait = getRecipeTrait(mode, recipeId)
    if equipment then
        local info = Information.Equipment:GetInfo(equipment)
        if not info or not info.Unit then
            return false, "MissingEquipment"
        end
        if not next(info.Stats or {}) and not next(info.Passives or {}) and not next(info.Abilities or {}) then
            return false, "EquipmentNotConfigured"
        end
        -- Permanent unlock always goes to saved inventory, even when a match copy also
        -- gets it.
        if not gamePlayer.PlayerClass:CanReceiveAsset(equipment, 1) then
            return false, "EquipmentInventoryFull"
        end
        return true
    elseif recipeId == "RandomUnit" or trait then
        if gamePlayer.HotbarClass:IsFull() then
            return false, "HotbarFull"
        end
        if trait then
            if not isMythicTraitAvailable(trait) or not Information:GetAsset("ExpeditionTome") then
                return false, "MissingTrait"
            end
        elseif #Effects.GetUnitPool() == 0 then
            return false, "NoUnitsAvailable"
        end
        return true
    elseif recipeId == "PumpkinArmor" then
        for _, unit in gamePlayer:GetUnits() do
            if not unit:GetAttribute("SoulFurnacePumpkinArmor") then
                return true
            end
        end
        return false, "NoUnprotectedUnits"
    elseif recipeId == "Concert" then
        for _, enemy in mode.Enemies or {} do
            if enemy.Alive and enemy.Replica and not enemy.Replica.Destroyed then
                return true
            end
        end
        return false, "NoEnemies"
    elseif recipeId == "MonsterMash" then
        -- The shared random-unit pool does not depend on the player's inventory.
        return true
    elseif recipeId == "FinalBoss" then
        if mode.SoulFurnaceState.FinalBossDefeated then
            return false, "FinalBossDefeated"
        end
        if mode.SoulFurnaceFinalBoss then
            return false, "FinalBossActive"
        end
        return Effects.GetFinalBossType(mode) ~= nil, "MissingBoss"
    end
    return false, "UnknownRecipe"
end

local function protectUnit(mode, unit)
    local armed = true
    local cleaned = false
    local disconnectors = {}
    local function consume()
        if not armed then
            return false
        end
        armed = false
        unit:SetAttribute("SoulFurnacePumpkinArmor", false)
        mode:ReplicateSoulFurnace()
        return true
    end
    unit.Maid.SoulFurnacePumpkinArmor = nil
    local function cleanup()
        if cleaned then
            return
        end
        cleaned = true
        armed = false
        for _, disconnect in disconnectors do
            disconnect()
        end
        table.clear(disconnectors)
        if unit.Replica and not unit.Replica.Destroyed then
            unit:SetAttribute("SoulFurnacePumpkinArmor", false)
        end
    end
    unit.Maid.SoulFurnacePumpkinArmor = cleanup
    table.insert(
        disconnectors,
        unit:BeforeBuffReceived(function(data)
            if data.IsDebuff and not data.Canceled and consume() then
                data.Canceled = true
                data.CancelReason = "PumpkinArmor"
            end
        end)
    )
    table.insert(
        disconnectors,
        unit:BeforeStunApplied(function(data)
            if data.Duration and data.Duration > 0 and consume() then
                data.Duration = 0
            end
        end)
    )
    unit:SetAttribute("SoulFurnacePumpkinArmor", true)
    return cleanup
end

local function addTemporaryItem(mode, gamePlayer, data)
    local hotbar = gamePlayer.HotbarClass
    -- Unique items cannot merge into a pre-existing permanent hotbar stack.
    data.SoulFurnaceItemId = HttpService:GenerateGUID(false)
    local itemId = hotbar:AddItem(data)
    if itemId then
        mode.GameMaid:GiveTask(function()
            if hotbar.Replica and not hotbar.Replica.Destroyed then
                hotbar:RemoveItem(itemId)
            end
        end)
    end
    return itemId
end

local function applyConcert(mode)
    local held = mode.SoulFurnaceConcertEnemies
    if not held then
        held = {}
        mode.SoulFurnaceConcertEnemies = held
        mode.GameMaid.SoulFurnaceConcert = function()
            for enemy in held do
                enemy.Maid.SoulFurnaceConcertTimer = nil
                enemy.Maid.SoulFurnaceConcertSpeed = nil
                if enemy.Replica and not enemy.Replica.Destroyed then
                    enemy.Replica:Set({ "SoulFurnaceConcert" }, nil)
                    enemy:UpdateSpeed()
                end
                enemy.Maid.SoulFurnaceConcertCleanup = nil
            end
            mode.SoulFurnaceConcertEnemies = nil
        end
    end
    local count = 0
    for _, enemy in mode.Enemies or {} do
        if not enemy.Alive or not enemy.Replica or enemy.Replica.Destroyed then
            continue
        end
        -- A second concert refreshes only its own timer, never another freeze.
        enemy.Maid.SoulFurnaceConcertCleanup = function()
            held[enemy] = nil
        end
        held[enemy] = true
        local function replicate()
            enemy.Replica:Set({ "SoulFurnaceConcert" }, {
                AnimationId = Config.ConcertAnimationId,
                Speed = enemy.TimeManager.Speed
            })
        end
        replicate()
        enemy:UpdateSpeed()
        enemy.Maid.SoulFurnaceConcertSpeed = enemy.TimeManager.Changed:Connect(replicate)
        enemy.Maid.SoulFurnaceConcertTimer = enemy.TimeManager:Delay(Config.ConcertDuration, function()
            enemy.Maid.SoulFurnaceConcertSpeed = nil
            enemy.Replica:Set({ "SoulFurnaceConcert" }, nil)
            enemy:UpdateSpeed()
            enemy.Maid.SoulFurnaceConcertCleanup = nil
        end)
        count += 1
    end
    return count > 0, if count == 0 then "NoEnemies" else nil
end

-- Equipment that exists and has something to roll, from the given names, with a free slot
-- on the unit.
local function getEquipmentCandidates(unitName, names, output)
    local equipment = Information.Equipment
    table.sort(names)
    local candidates = {}
    for _, name in names do
        local info = equipment:GetInfo(name)
        if not info or info.Hidden or info.Unobtainable then
            continue
        end
        if not next(info.Stats or {}) and not next(info.Passives or {}) and not next(info.Abilities or {}) then
            continue
        end
        local slot = UnitUtils:GetFreeEquipmentSlotIndex(unitName, output, equipment:GetEquipmentType(name))
        if slot then
            table.insert(candidates, { Name = name, Slot = slot })
        end
    end
    return candidates
end

local function addMaxRolledEquipment(output, candidate)
    local data = Information.Equipment:RollRandomEquipment(candidate.Name)
    -- Keep the normal random stat/ability choices, but maximize their roll quality.
    for _, stat in data.Stats or {} do
        stat.Value = 1
    end
    for _, category in { "Passives", "Abilities" } do
        for _, entry in data[category] or {} do
            for parameter in entry.Values or {} do
                entry.Values[parameter] = 1
            end
        end
    end
    output[tostring(candidate.Slot)] = data
end

-- The unit's own equipment always goes in its unit slot; a random standard piece is
-- rolled on top.
local function getRandomUnitEquipment(mode, unitName)
    local output = {}
    local equipment = Information.Equipment

    local unitEquipment = {}
    for _, name in equipment:GetUnitEquipment(unitName) do
        if equipment:IsUnitEquipment(name) then
            table.insert(unitEquipment, name)
        end
    end
    local unitCandidates = getEquipmentCandidates(unitName, unitEquipment, output)
    if #unitCandidates > 0 then
        addMaxRolledEquipment(output, unitCandidates[mode.SoulFurnaceRandom:NextInteger(1, #unitCandidates)])
    end

    if mode.SoulFurnaceRandom:NextNumber() < Config.TemporaryUnitEquipmentChance then
        local standardCandidates = getEquipmentCandidates(unitName, equipment:GetEquipments(), output)
        if #standardCandidates > 0 then
            addMaxRolledEquipment(
                output,
                standardCandidates[mode.SoulFurnaceRandom:NextInteger(1, #standardCandidates)]
            )
        end
    end
    return output
end

local function applyRandomUnit(mode, gamePlayer)
    local pool = Effects.GetUnitPool()
    if #pool == 0 then
        return false, "NoUnitsAvailable"
    end
    local asset = pool[mode.SoulFurnaceRandom:NextInteger(1, #pool)]
    local ascensions = Information.Ascensions
    local data = {
        Asset = asset,
        Level = Config.TemporaryUnitLevel,
        -- Only Mythics can ascend; everything else stays unascended.
        Ascension = if ascensions:IsAscensionAllowed(asset)
            then ascensions:GetFixedLevel(asset) or ascensions.MaxLevel
            else nil,
        Equipped = true,
        EquipmentData = getRandomUnitEquipment(mode, asset),
        MockUnit = true,
        HireId = HttpService:GenerateGUID(false),
        StatPotential = {},
        -- Trashing this slot refunds Config.TrashUnitSouls.
        SoulFurnaceRandomUnit = true
    }
    for _, stat in { "Damage", "Range", "SPA" } do
        data.StatPotential[stat] = {
            Potential = Config.TemporaryUnitPotentialGrade,
            Range = Config.TemporaryUnitPotentialRange
        }
    end
    local itemId = addTemporaryItem(mode, gamePlayer, data)
    return itemId ~= nil, if itemId then asset else "HotbarFull"
end

local function applyTraitTome(mode, gamePlayer, trait)
    if not isMythicTraitAvailable(trait) or not Information:GetAsset("ExpeditionTome") then
        return false, "MissingTrait"
    end
    local itemId = addTemporaryItem(mode, gamePlayer, {
        Asset = "ExpeditionTome",
        Trait = trait,
        Rarity = "Mythic"
    })
    return itemId ~= nil, if itemId then trait else "HotbarFull"
end

local function rollEquipment(asset)
    local equipment = Information.Equipment:RollAll(asset)
    equipment.Asset = asset
    return equipment
end

-- Always grants a permanent copy to saved inventory. Eligible placed and hotbar copies
-- also get a match-only roll so the gear is usable this run; HotbarClass:Reset drops
-- those.
local function applyEquipment(mode, gamePlayer, recipeId)
    local asset = Effects.GetEquipmentAsset(recipeId)
    local equipmentId = gamePlayer.PlayerClass:AddEquipment(asset)
    if not equipmentId then
        return false, "EquipmentInventoryFull"
    end

    local equipmentType = Information.Equipment:GetEquipmentType(asset)
    local targets = getEquipmentTargets(gamePlayer, asset)
    local hotbarTargets = getHotbarTargets(gamePlayer, asset)
    for _, unit in targets do
        local equipmentData = table.clone(unit:GetEquipmentData() or {})
        equipmentData[tostring(unit:GetFreeEquipmentSlotIndex(equipmentType))] = rollEquipment(asset)
        unit:SetEquipmentData(equipmentData)
        unit:UpdateBaseStats()
        unit:UpdateStats()
        unit:UpdatePassives()
        unit:UpdateAbilities()
    end
    for _, target in hotbarTargets do
        target.EquipmentData[tostring(target.Slot)] = rollEquipment(asset)
        local slotData = table.clone(target.UnitData)
        slotData.EquipmentData = target.EquipmentData
        gamePlayer.HotbarClass:SetSlotValue(target.Index, "Data", slotData)
    end
    return true, asset
end

local function applyPumpkinArmor(mode, gamePlayer)
    local cleanups = {}
    local ok, err = pcall(function()
        for _, unit in gamePlayer:GetUnits() do
            if not unit:GetAttribute("SoulFurnacePumpkinArmor") then
                table.insert(cleanups, protectUnit(mode, unit))
            end
        end
    end)
    if not ok then
        for _, cleanup in cleanups do
            cleanup()
        end
        error(err)
    end
    for _, cleanup in cleanups do
        mode.GameMaid:GiveTask(cleanup)
    end
    return #cleanups > 0
end

local function applyMonsterMash(mode, player)
    -- Resolve the entire batch before spawning so an empty rarity pool cannot produce a
    -- partial purchase. The forge refunds an unsuccessful effect.
    local wave = mode:GetWave()
    local healthScaling = mode:GetHealthScaling(wave)
    local selected = {}
    for index = 1, Config.MonsterMashCount do
        local asset = UnitUtils:GetRandomUnit({
            Update = Information.Update,
            RarityChances = Config.MonsterMashRarityChances,
            ForceEvolution = true
        })
        local info = asset and Information:GetAsset(asset)
        local health = info and Config.MonsterMashHealthByRarity[info.Rarity]
        if not asset or not health or health <= 0 or health >= math.huge then
            return false, "NoUnitsAvailable"
        end
        -- Use the current enemy scaling, including heat and its safety ceiling. Only take
        -- Health so enemy reward metadata is not copied to summons.
        health = mode:ModifyEnemySpawnInfo({ Health = health * healthScaling }).Health
        if type(health) ~= "number" or health ~= health or health <= 0 or health >= math.huge then
            return false, "InvalidSummonHealth"
        end
        health = math.max(1, math.round(health))
        selected[index] = { Asset = asset, Health = health }
    end
    local created = {}
    local ok, err = pcall(function()
        for index, entry in selected do
            local unitData = { Asset = entry.Asset }
            local path = ((index - 1) % (Config.BasePathCount + mode.SoulFurnaceState.AdditionalPaths)) + 1
            local summon = mode:SpawnSummon({
                Name = Information:GetAssetDisplayName(unitData.Asset),
                ModelName = unitData.Asset,
                SoulFurnaceUnitData = unitData,
                SoulFurnaceMonsterMash = true,
                Owner = player,
                Health = entry.Health,
                Damage = entry.Health,
                Speed = Config.MonsterMashSpeed,
                PathIndex = path,
                WaypointIndex = 1,
                PathProgress = 0,
                BypassPause = true
            })
            assert(summon, "SummonLimit")
            table.insert(created, summon)
        end
    end)
    if not ok then
        for _, summon in created do
            if summon.Destroy then
                summon:Destroy()
            end
        end
        error(err)
    end
    return true
end

local function applyFinalBoss(mode)
    local enemyType = Effects.GetFinalBossType(mode)
    local wave = mode:GetWave()
    local parameters = mode:ModifyEnemySpawnInfo({
        Type = enemyType,
        Health = mode:GetEnemyHealth({ Type = enemyType }, wave) * mode:GetHealthScaling(wave),
        PathIndex = 1,
        SoulFurnaceFinalBoss = true,
        BypassPause = true
    })
    -- Reserve the shared boss slot before spawning can trigger callbacks.
    mode.SoulFurnaceFinalBoss = true
    local ok, boss = pcall(mode.SpawnEnemy, mode, parameters)
    if not ok or not boss then
        mode.SoulFurnaceFinalBoss = nil
        if not ok then
            error(boss)
        end
        return false, "SpawnFailed"
    end
    mode.SoulFurnaceFinalBoss = boss
    mode.GameMaid:GiveTask(boss.Destroyed:Once(function()
        if mode.SoulFurnaceFinalBoss == boss then
            mode.SoulFurnaceFinalBoss = nil
        end
        mode:ReplicateSoulFurnace()
    end))
    return true, enemyType
end

function Effects.Apply(mode, player, recipeId)
    local gamePlayer = mode:GetGamePlayer(player)
    local trait = getRecipeTrait(mode, recipeId)
    if trait then
        return applyTraitTome(mode, gamePlayer, trait)
    elseif recipeId == "RandomUnit" then
        return applyRandomUnit(mode, gamePlayer)
    elseif Config.EquipmentAssets[recipeId] then
        return applyEquipment(mode, gamePlayer, recipeId)
    elseif recipeId == "PumpkinArmor" then
        return applyPumpkinArmor(mode, gamePlayer)
    elseif recipeId == "Concert" then
        return applyConcert(mode)
    elseif recipeId == "MonsterMash" then
        return applyMonsterMash(mode, player)
    elseif recipeId == "FinalBoss" then
        return applyFinalBoss(mode)
    end
    return false, "UnknownRecipe"
end

return Effects
