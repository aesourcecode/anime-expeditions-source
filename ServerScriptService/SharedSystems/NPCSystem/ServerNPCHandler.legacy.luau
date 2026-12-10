local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)

const NPC_TAG = "NPCZone"
local activeNPCs = {}

Information:WaitForSync()

local function setupZoneNPC(spawnPart: BasePart)
    if not spawnPart:IsDescendantOf(workspace) then
        return
    end

    local _dialogueModule = spawnPart:FindFirstChild("Dialogue")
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

    if npcInfo.IsMapNPC then
        local proceed, reason = Nodes.GAME_VERIFY_NPC:InvokeSelf(npcInfo, spawnPart)
        if not proceed and reason ~= "Not part of map" then
            return
        end
    end

    local npc = NPCClass.new(
        spawnPart.Name,
        TableUtils.Merge({
            Dialogue = ReplicatedStorage.Dialogue:FindFirstChild(spawnPart.Name),
            CFrame = spawnPart:GetPivot()
        }, npcInfo)
    )
    npc:LoadInfo(npcInfo)

    activeNPCs[spawnPart] = npc
    npc:Initialize()
end

local function cleanupZoneNPC(spawnPart: BasePart)
    if activeNPCs[spawnPart] then
        activeNPCs[spawnPart]:Destroy()
        activeNPCs[spawnPart] = nil
    end
end

CollectionService:GetInstanceAddedSignal(NPC_TAG):Connect(setupZoneNPC)
CollectionService:GetInstanceRemovedSignal(NPC_TAG):Connect(cleanupZoneNPC)

for _, tagged in CollectionService:GetTagged(NPC_TAG) do
    setupZoneNPC(tagged)
end

Nodes.SETUP_ZONE_NPC:IgnoreClient()
Nodes.SETUP_ZONE_NPC:Connect(setupZoneNPC)

Nodes.CLEANUP_ZONE_NPC:IgnoreClient()
Nodes.CLEANUP_ZONE_NPC:Connect(cleanupZoneNPC)
