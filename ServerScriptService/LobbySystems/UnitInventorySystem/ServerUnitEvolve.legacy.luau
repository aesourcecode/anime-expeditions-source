local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local EvolutionSelection = require(ReplicatedStorage.Shared.EvolutionSelection)

local evolvingPlayers = {}

local function promptEvolutionCutscene(player: Player, initialData: Types.UnitData, resultData: Types.UnitData)
    if player.Parent ~= Players then
        return
    end

    local queueId
    local success, err = xpcall(function()
        local asset = resultData.Asset
        local sceneIds = { `{asset}ObtainmentCutscene` }
        if resultData.Shiny then
            table.insert(sceneIds, 1, `{asset}ShinyObtainmentCutscene`)
        end

        for _, sceneId in sceneIds do
            if not Nodes.HAS_CUTSCENE:TryInvokeSelf(sceneId) then
                continue
            end
            local cutscene = ReplicatedStorage.Assets.Cutscenes:FindFirstChild(sceneId)
            if not cutscene or not cutscene:IsA("ModuleScript") then
                continue
            end
            if player.Parent ~= Players then
                return
            end

            queueId = Nodes.QUEUE_CUTSCENE:TryInvokeSelf(player, sceneId, {
                Asset = asset,
                Data = resultData
            })
            if queueId then
                return
            end
        end
    end, debug.traceback)

    if not success then
        warn(`Unable to queue evolution cutscene for {resultData.Asset}: {err}`)
    end
    if player.Parent ~= Players then
        return
    end

    if queueId then
        Nodes.CLOSE_ALL_MENUS:FireClient(player)
    else
        Nodes.PROMPT_EVOLVE_UNIT_CUTSCENE:FireClient(player, initialData, resultData)
    end
end

local function getUpgradedStatPotential(statPotential: Types.StatPotentialData?): Types.StatPotentialData?
    if not statPotential then
        return
    end

    local maxEvolveGrade = Information.StatPotential.MaxEvolveGrade
    local orderedGrades = Information.StatPotential:GetOrderedGrades()
    local upgradedPotential = TableUtils.Copy(statPotential, true)

    local isForgeFeverActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf("ForgeFever")
    local bonusIncrease = if isForgeFeverActive then 1 else 0

    for stat, potentialData in upgradedPotential do
        local grade = potentialData.Potential
        local index = Information.StatPotential:GetGradeOrder(grade)
        local maxIndex = Information.StatPotential:GetGradeOrder(maxEvolveGrade)
        local increaseAmount = 1 + bonusIncrease

        if index <= maxIndex then
            continue
        end

        -- Do not exceed evolve stat upgrade limit
        local nextGradeIndex = math.clamp(index - increaseAmount, maxIndex, index)
        local nextGrade = orderedGrades[nextGradeIndex]
        potentialData.Potential = nextGrade
    end
    return upgradedPotential
end

local function tryEvolvingUnit(
    player: Player,
    unitId: Types.UnitID,
    evoUnit: Types.UnitName,
    selectedUnitIds: { Types.UnitID }?
)
    if type(unitId) ~= "string" or type(evoUnit) ~= "string" then
        return
    end

    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    if not playerClass:IsUnitManagementAllowed() then
        return
    end

    local unitData = playerClass:GetUnitData(unitId)
    assert(unitData, `Unit {unitId} not found in player's data!`)

    local unevoUnit = unitData.Asset
    local unevoInfo = Information:GetAsset(unevoUnit)
    local evoInfo = Information:GetAsset(evoUnit)
    assert(evoInfo, `Info not found for evoUnit {evoUnit}`)
    assert(unevoInfo, `Info not found for unevoUnit {unevoUnit}`)

    local recipe = Information.Evolutions:GetRecipe(evoUnit)
    assert(recipe, `Unit does not have an evolved recipe {evoUnit}`)

    local slots, materialRequirements = EvolutionSelection.GetRequirements(recipe.Requirements, function(asset)
        return Information:GetAssetType(asset)
    end)
    if selectedUnitIds == nil and #slots == 1 then
        selectedUnitIds = { unitId }
    end

    local valid, isShiny = EvolutionSelection.Validate(playerClass:GetPlayerUnitData(), slots, selectedUnitIds, 1)
    if not valid or selectedUnitIds[1] ~= unitId then
        playerClass:SendWarning("Choose a valid unit for every required slot!")
        return
    end

    for index, selectedId in selectedUnitIds do
        if
            playerClass:IsUnitInTrainingGrounds(selectedId) or (index > 1 and playerClass:FindHotbarIndex(selectedId))
        then
            playerClass:SendWarning("A selected unit is no longer available!")
            return
        end
    end

    local initialData = TableUtils.Copy(unitData, true)
    local equipmentData = playerClass:GetUnitEquipmentData(unitData)
    local newEquipment = Information.Equipment:GetEvolvedEquipmentData(equipmentData, unitData, evoUnit)
    local statPotential = getUpgradedStatPotential(unitData.StatPotential)

    local source: Types.RewardSource = { SourceType = "Evolution" }
    local success = playerClass:TryRemoveRequirements(materialRequirements, nil, source)
    if not success then
        playerClass:SendWarning("You don't have all of the required items!")
        return
    end

    -- The base copy is evolved in place; only the selected additional copies are
    -- consumed.
    for index = 2, #selectedUnitIds do
        playerClass:RemoveUnit(selectedUnitIds[index])
    end

    playerClass:SetValues({ "UnitData", unitId }, {
        Asset = evoUnit,
        Shiny = if isShiny then true else unitData.Shiny,
        StatPotential = statPotential,
        Equipment = newEquipment
    })

    -- e.g. every Reaper (Frenzied) is max ascension, whether or not the Reaper (Released)
    -- was ascended
    local fixedAscension = Information.Ascensions:GetFixedLevel(evoUnit)
    if fixedAscension then
        playerClass:Set({ "UnitData", unitId, "Ascension" }, fixedAscension)
    end

    -- This exact copy has completed the pinned evolution recipe.
    for key, pin in playerClass:Get({ "PinnedRecipes" }) or {} do
        if pin.Kind == "Evolution" and pin.UnitID == unitId and pin.Asset == evoUnit then
            playerClass:Set({ "PinnedRecipes", key }, nil)
        end
    end

    playerClass:Set({ "UnitData", unitId, "ForceLocked" }, nil)
    playerClass:AddToIndex("Unit", evoUnit, { Shiny = isShiny })
    playerClass:SetUnitExp(unitId, unitData.EXP)
    playerClass:UpdateUnitModel(unitId)

    playerClass:SendSuccess(`Successfully evolved {unevoInfo.DisplayName} into {evoInfo.DisplayName}!`)
    playerClass:IncrementQuestObjective("EvolveUnit", 1, {
        AssetRarity = unevoInfo.Rarity,
        AssetName = evoUnit,
        AssetType = "Unit",
        Shiny = isShiny
    })
    playerClass:RefreshQuestStateObjective("OwnAsset")

    -- Presentation must not delay or change the result of a completed evolution.
    local resultData = TableUtils.Copy(playerClass:GetUnitData(unitId), true)
    task.defer(promptEvolutionCutscene, player, initialData, resultData)
    return true
end

Nodes.TRY_EVOLVING_UNIT:HandleRequest(function(player: Player, ...)
    if evolvingPlayers[player] then
        return false
    end
    evolvingPlayers[player] = true

    local success, result = xpcall(tryEvolvingUnit, debug.traceback, player, ...)
    evolvingPlayers[player] = nil
    if not success then
        warn(result)
        return false
    end
    return result
end)
