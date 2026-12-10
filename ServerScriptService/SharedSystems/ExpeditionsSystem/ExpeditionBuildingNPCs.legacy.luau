local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
local ExpeditionPlayerClass = require(script.Parent.ExpeditionPlayerClass)

const TAG_NAME = "ExpeditionBuildingNPC"

local function createNPC(player: Player, spawnPart: BasePart): NPCClass.Class
    local infoModule = spawnPart:FindFirstChild("Info")

    -- Info
    if not infoModule then
        warn(`NPCZone NPC must have a child Info module!`)
        return
    end

    local success, result = pcall(require, infoModule)
    if not success then
        warn(result)
        return
    end

    local npcInfo = result
    local npc = NPCClass.new(
        spawnPart.Name,
        TableUtils.Merge({
            Dialogue = ReplicatedStorage.Dialogue:FindFirstChild(spawnPart.Name),
            CFrame = spawnPart:GetPivot()
        }, npcInfo)
    )
    npc:LoadInfo(npcInfo)
    npc.Replica:Subscribe(player)

    return npc
end

local function setupPlayer(_, expeditionPlayerClass: ExpeditionPlayerClass.Class)
    local player = expeditionPlayerClass.Player
    local playerClass = expeditionPlayerClass.PlayerClass
    local activeNPCs = {}

    local function updateTags()
        local npcZones = CollectionService:GetTagged(TAG_NAME)

        for spawnPart, npc in activeNPCs do
            if not spawnPart:IsDescendantOf(workspace) or not table.find(npcZones, spawnPart) then
                expeditionPlayerClass.Maid[spawnPart] = nil
                activeNPCs[spawnPart] = nil
            end
        end
        for _, spawnPart: BasePart in npcZones do
            if not spawnPart:IsDescendantOf(workspace) then
                continue
            end

            local buildingName = spawnPart.Name
            local buildingUpgrade = playerClass:Get({ "ExpeditionData", "Buildings", buildingName, "Upgrade" }) or 0
            local hasBuilding = buildingUpgrade > 0

            if hasBuilding and not activeNPCs[spawnPart] then
                local npc = createNPC(player, spawnPart)
                expeditionPlayerClass.Maid[spawnPart] = npc
                activeNPCs[spawnPart] = npc
            elseif not hasBuilding and activeNPCs[spawnPart] then
                expeditionPlayerClass.Maid[spawnPart] = nil
                activeNPCs[spawnPart] = nil
            end
        end
    end
    expeditionPlayerClass.ConstructedBuilding:Connect(updateTags)
    expeditionPlayerClass.Maid:GiveTask(CollectionService:GetInstanceAddedSignal(TAG_NAME):Connect(updateTags))
    expeditionPlayerClass.Maid:GiveTask(CollectionService:GetInstanceRemovedSignal(TAG_NAME):Connect(updateTags))
    updateTags()
end

Nodes.PLAYER_EXPEDITION_CLASS_LOADED:Connect(setupPlayer)

for _, player in Players:GetPlayers() do
    local expeditionPlayerClass = Nodes.GET_EXPEDITION_CLASS:InvokeSelf(player)
    if expeditionPlayerClass then
        setupPlayer(player, expeditionPlayerClass)
    end
end
