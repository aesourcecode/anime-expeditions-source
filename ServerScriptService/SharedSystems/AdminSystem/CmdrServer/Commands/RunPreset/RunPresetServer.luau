local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local TutorialRewards = require(ServerScriptService.SharedSystems.TutorialSystem.TutorialRewards)
local PlaytestPresets = require("@game/ReplicatedStorage/Shared/PlaytestPresets")

local function skipTutorial(player: Player, playerClass)
    local tutorial = playerClass:Get({ "Tutorial" })
    if not tutorial then
        playerClass:Set({ "Tutorial" }, {
            Status = "Skipped",
            Step = 0
        })
    elseif tutorial.Status == "Active" then
        playerClass:Set({ "Tutorial", "Status" }, "Skipped")
    end

    TutorialRewards.Grant(playerClass, true)
    playerClass:Set({ "NewPlayer" }, false)
    playerClass:Set({ "Tutorial", "ForcedQuest" }, nil)

    local completed = {}
    for tutorialName in Information.Tutorials do
        completed[tutorialName] = true
    end
    playerClass:Set({ "CompletedTutorials" }, completed)

    local questCategory = TutorialSteps.QuestCategory
    for questName, questData in playerClass:Get({ "QuestData", questCategory, "Quests" }) or {} do
        if not questData.Claimed and questData.Pinned then
            playerClass:Set({ "QuestData", questCategory, "Quests", questName, "Pinned" }, nil)
        end
    end

    Nodes.TUTORIAL_LOBBY_STATE:FireClient(player, { Ended = true })

    local match = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    if match and match.GetGamemode and match:GetGamemode() == TutorialSteps.Match.Gamemode then
        match:Lobby(player)
    end
end

local function readHotbarUnit(hotbar, slot: number)
    return hotbar[slot] or hotbar[tostring(slot)]
end

local function quoteCommandArg(value: string | number | boolean): string
    local text = tostring(value)
    if text == "" or string.find(text, "%s") or string.find(text, '"') then
        return `"{string.gsub(text, '"', '\\"')}"`
    end
    return text
end

local function buildCommandText(call: { string | number | boolean }): string?
    if type(call) ~= "table" or type(call[1]) ~= "string" or call[1] == "" then
        return nil
    end

    local parts = {}
    for index = 1, #call do
        table.insert(parts, quoteCommandArg(call[index]))
    end
    return table.concat(parts, " ")
end

local function runPresetCommands(context, player: Player, commands): number
    local ran = 0
    for _, call in commands do
        local text = buildCommandText(call)
        if not text then
            warn("[RunPreset] Skipping invalid Commands entry")
            continue
        end

        local commandName = string.lower(tostring(call[1]))
        if commandName == "runpreset" or commandName == "preset" then
            warn(`[RunPreset] Refusing nested {call[1]}`)
            continue
        end

        local result = context.Dispatcher:EvaluateAndRun(text, player)
        ran += 1
        if type(result) == "string" and result ~= "" then
            print(`[RunPreset] {text} -> {result}`)
        end
    end
    return ran
end

local function applyHotbar(playerClass, hotbar, clearHotbar: boolean?): { string }
    if clearHotbar ~= false then
        playerClass:UnequipAllUnits()
    end

    local maxSlots = Information.PlayerLevelInfo:GetMaxSlots(playerClass:GetPlayerLevel())
    local equippedNames = {}

    for slot = 1, Information.MaxHotbarSlots do
        local unitInfo = readHotbarUnit(hotbar, slot)
        if not unitInfo or not unitInfo.Asset then
            continue
        end

        local level = unitInfo.Level or Information.UnitLevelInfo.MaxLevel
        local extraData = {
            Level = level,
            EXP = Information.UnitLevelInfo:GetTotalLevelEXP(level),
            Trait = unitInfo.Trait,
            Shiny = unitInfo.Shiny,
            Source = "Command"
        }

        if unitInfo.Ascension and Information.Ascensions:IsAscensionAllowed(unitInfo.Asset) then
            extraData.Ascension = unitInfo.Ascension
        end

        if unitInfo.StatPotential then
            extraData.StatPotential = unitInfo.StatPotential
        elseif unitInfo.MinStatPotential ~= nil then
            extraData.StatPotential = Information.StatPotential:RollAllPotentials(unitInfo.MinStatPotential)
        end

        local unitId = playerClass:AddUnit(unitInfo.Asset, extraData)

        for equipmentSlot, equipmentInfo in unitInfo.EquipmentData or {} do
            if type(equipmentInfo) ~= "table" or not equipmentInfo.Asset then
                continue
            end

            local equipmentExtra = {}
            if equipmentInfo.Stats then
                equipmentExtra.Stats = equipmentInfo.Stats
            end
            if equipmentInfo.Passives then
                equipmentExtra.Passives = equipmentInfo.Passives
            end
            if equipmentInfo.Abilities then
                equipmentExtra.Abilities = equipmentInfo.Abilities
            end

            local equipmentId = playerClass:AddEquipment(
                equipmentInfo.Asset,
                equipmentInfo.Quality,
                if next(equipmentExtra) then equipmentExtra else nil,
                true
            )
            if equipmentId then
                playerClass:EquipEquipment(equipmentId, unitId, tonumber(equipmentSlot))
            end
        end

        if slot <= maxSlots then
            playerClass:EquipUnit(unitId, tostring(slot))
            table.insert(equippedNames, unitInfo.Asset)
        end
    end

    playerClass:RefreshQuestStateObjective("OwnAsset")
    return equippedNames
end

return function(context, player: Player, presetName: string)
    local preset = PlaytestPresets.Presets[presetName]
    if not preset then
        return `Unknown preset {presetName}`
    end

    local target = player
    local playerClass = PlayerClasses[target]
    if not playerClass then
        return `No player class for {target.Name}`
    end

    local summary = { `preset {presetName}` }

    if preset.PreCommands and #preset.PreCommands > 0 then
        local ran = runPresetCommands(context, target, preset.PreCommands)
        table.insert(summary, `pre {ran} commands`)
    end

    if preset.SkipTutorial then
        skipTutorial(target, playerClass)
        table.insert(summary, "tutorial skipped")
    end

    if preset.Hotbar then
        local equippedNames = applyHotbar(playerClass, preset.Hotbar, preset.ClearHotbar)
        table.insert(summary, `hotbar {table.concat(equippedNames, ", ")}`)
    end

    if preset.PostCommands and #preset.PostCommands > 0 then
        local ran = runPresetCommands(context, target, preset.PostCommands)
        table.insert(summary, `post {ran} commands`)
    end

    return `Ran preset on {target.Name}: {table.concat(summary, "; ")}`
end
