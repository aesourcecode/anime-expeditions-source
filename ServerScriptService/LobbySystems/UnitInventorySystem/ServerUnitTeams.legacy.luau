local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Utils = require(ReplicatedStorage.Shared.Utils)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)

local Loadout = require(ReplicatedStorage.Shared.UnitTeamLoadout)

local UnitTeams = {}

function UnitTeams.GetDefaultTeamData(teamName: string)
    return {
        Name = teamName,
        Units = {},
        Equipment = {}

        --[[
        Units = { ["1"] = UnitID, ["2"] = UnitID, }, Equipment = { ["1"] = UnitID, ["2"] =
        UnitID, },
        ]]
    }
end

function UnitTeams.SaveTeam(player: Player, teamIndex: number, includeEquipment: boolean?)
    assert(Utils:VerifyNumber(teamIndex, 1, Information.UnitTeamLimit, true))

    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:IsUnitManagementAllowed() then
        return
    end
    local key = tostring(teamIndex)
    local previous = playerClass:Get({ "TeamData", key }) or UnitTeams.GetDefaultTeamData(`Team #{teamIndex}`)
    local team = table.clone(previous)
    team.Units = {}
    team.Equipment = {}
    team.EmptyEquipment = {}
    local hotbar = playerClass:Get({ "HotbarData" })
    local maximumSlots = Information.PlayerLevelInfo:GetMaxSlots(playerClass:GetPlayerLevel())

    for slot = 1, maximumSlots do
        local unitId = hotbar[tostring(slot)]
        local unit = unitId and playerClass:GetUnitData(unitId)
        if unit then
            team.Units[tostring(slot)] = unitId
            if includeEquipment then
                Loadout.StoreEquipment(team, slot, unit.Equipment or {}, unit, Information)
            end
        end
    end
    playerClass:Set({ "TeamData", key }, team)
    playerClass:SendSuccess(`{team.Name} Saved!`)
end

function UnitTeams.LoadTeam(player: Player, teamIndex: number, includeEquipment: boolean?)
    if not Utils:VerifyNumber(teamIndex, 1, Information.UnitTeamLimit, true) then
        return
    end
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:IsUnitManagementAllowed() then
        return
    end
    local key = tostring(teamIndex)
    local team = playerClass:Get({ "TeamData", key }) or UnitTeams.GetDefaultTeamData(`Team #{teamIndex}`)
    local maximumSlots = Information.PlayerLevelInfo:GetMaxSlots(playerClass:GetPlayerLevel())

    Nodes.UNIT_UNEQUIP_ALL:FireSelf(player)
    for slot = 1, maximumSlots do
        local unitId = Loadout.ReadSlot(team.Units, slot)
        if unitId and playerClass:GetUnitData(unitId) then
            Nodes.HOTBAR_SLOT_EQUIP:FireSelf(player, unitId, tostring(slot))
        end
    end

    if includeEquipment then
        -- Empty saved slots are intentional removals; legacy presets still keep
        -- unspecified equipment.
        for slot = 1, maximumSlots do
            local unitId = Loadout.ReadSlot(team.Units, slot)
            local unit = unitId and playerClass:GetUnitData(unitId)
            if not unit then
                continue
            end
            local slotTypes = Information.Equipment:GetSlotTypesFromName(unit.Asset)
            for equipmentSlot, empty in Loadout.ReadSlot(team.EmptyEquipment, slot) or {} do
                local index = tonumber(equipmentSlot)
                if empty == true and index and slotTypes[index] then
                    playerClass:UnequipEquipmentFromSlotIndex(unitId, index)
                end
            end
            for equipmentSlot, equipmentId in Loadout.ReadSlot(team.Equipment, slot) or {} do
                local index = tonumber(equipmentSlot)
                local equipment = playerClass:GetEquipmentData(equipmentId)
                if index and Loadout.EquipmentFits(unit, equipment, index, Information) then
                    Nodes.EQUIPMENT_EQUIP:FireSelf(player, equipmentId, unitId, index)
                end
            end
        end
    end
    playerClass:SendSuccess(`{team.Name} Loaded!`)
end

function UnitTeams.EditSlot(player: Player, teamIndex: number, edit: {})
    if not Utils:VerifyNumber(teamIndex, 1, Information.UnitTeamLimit, true) then
        return false, "That saved team is not available."
    end
    local playerClass = PlayerClasses[player]
    if not playerClass or not playerClass:IsUnitManagementAllowed() then
        return false, "You cannot edit your team right now."
    end
    local key = tostring(teamIndex)
    local team = playerClass:Get({ "TeamData", key }) or UnitTeams.GetDefaultTeamData(`Team #{teamIndex}`)
    local maximumSlots = Information.PlayerLevelInfo:GetMaxSlots(playerClass:GetPlayerLevel())
    local updated, reason = Loadout.ApplyEdit(
        team,
        playerClass:Get({ "UnitData" }) or {},
        playerClass:Get({ "EquipmentData" }) or {},
        edit,
        maximumSlots,
        Information,
        playerClass:Get({ "ExpeditionData", "Buildings", "TrainingGrounds", "Units" })
    )
    if not updated then
        return false, reason
    end
    playerClass:Set({ "TeamData", key }, updated)
    playerClass:SendSuccess(`Slot {edit.Slot} saved!`)
    return true
end

function UnitTeams.RenameTeam(player: Player, teamIndex: number, name: string)
    assert(Utils:VerifyNumber(teamIndex, 1, Information.UnitTeamLimit, true))

    local playerClass = PlayerClasses[player]
    local teamIndex = tostring(teamIndex)

    if not Utils:VerifyString(name, 64) then
        playerClass:SendWarning("Invalid team name!")
        return false
    end

    local filteredName = GeneralUtils:GetFilteredText(player, name)
    if filteredName ~= name then
        playerClass:SendWarning("Invalid or inappropriate team name!")
        return false
    end

    local teamData = playerClass:Get({ "TeamData", teamIndex })
    if not teamData then
        teamData = UnitTeams.GetDefaultTeamData(filteredName)
        playerClass:Set({ "TeamData", teamIndex }, teamData)
    else
        playerClass:Set({ "TeamData", teamIndex, "Name" }, filteredName)
    end

    playerClass:SendSuccess(`Successfully renamed Team #{teamIndex} to {filteredName}!`)
    return true
end

-- // NODE Connections

-- SERVER ONLY

-- SERVER / CLIENT
Nodes.UNIT_LOAD_TEAM:Connect(UnitTeams.LoadTeam)
Nodes.UNIT_SAVE_TEAM:Connect(UnitTeams.SaveTeam)
Nodes.UNIT_RENAME_TEAM:HandleRequest(UnitTeams.RenameTeam)
-- Keep edit acknowledgements private to the requesting player.
Nodes.UNIT_EDIT_TEAM_SLOT_RequestNODE:Connect(function(player: Player, requestId: number, teamIndex: number, edit: {})
    if not Utils:VerifyNumber(requestId, 1, 2147483647, true) then
        return
    end
    local success, accepted, reason = pcall(UnitTeams.EditSlot, player, teamIndex, edit)
    Nodes.UNIT_EDIT_TEAM_SLOT_ReturnNODE:FireClient(
        player,
        requestId,
        success and accepted == true,
        if success then reason else "Could not save this slot. Please try again."
    )
end)
