local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local function getExpeditionPart(sectionName: string, partName: string)
    local gamemodeEffectClass = Nodes.GET_GAMEMODE_EFFECT_CLASS:InvokeSelf()
    local expeditionEffect = gamemodeEffectClass and gamemodeEffectClass:GetEffect("Expedition")
    if not expeditionEffect then
        return
    end
    return expeditionEffect:GetActiveSectionPart(sectionName, partName)
end

local BoundReplicas = {}

local function bindExpeditionNpc(npcModel: Model, replica: ReplicaClient.Replica)
    if BoundReplicas[replica] then
        return
    end
    local extraData = replica.Data.ExtraData or {}
    local source, sectionName, partName = extraData.Source, extraData.SectionName, extraData.PartName
    if source ~= "Expeditions" or not partName or not sectionName then
        return
    end
    BoundReplicas[replica] = true
    local currentWeld, currentAttachmentPart

    local function attach()
        local attachmentPart = getExpeditionPart(sectionName, partName)
        if not attachmentPart or not npcModel or not npcModel.Parent then
            return false
        end

        if currentAttachmentPart == attachmentPart then
            return false
        end

        if currentWeld then
            currentWeld:Destroy()
            currentWeld = nil
        end

        currentAttachmentPart = attachmentPart
        npcModel.PrimaryPart.Anchored = false
        npcModel:PivotTo(attachmentPart.CFrame)
        local weld = Instance.new("WeldConstraint")
        weld.Part0 = npcModel.PrimaryPart
        weld.Part1 = attachmentPart
        weld.Parent = npcModel
        currentWeld = weld
        replica.Maid:Add(weld)

        return true
    end

    local isActive = true
    replica.Maid:Add(function()
        isActive = false
    end)

    task.spawn(function()
        while isActive do
            if attach() then
                break
            end
            task.wait(0.1)
        end
        -- be quick at first, backup slower loop
        while isActive do
            attach()
            task.wait(5)
        end
    end)
end

-- Since Expeditions map is rendered on the client & moves Weld the npc to its placement
-- part
Nodes.NPC_MODEL_REPLICATED:Connect(bindExpeditionNpc)

-- catch up for existing replicas
ReplicaClient.OnNew("NPCData", function(replica)
    local extraData = replica.Data.ExtraData or {}
    if extraData.Source ~= "Expeditions" then
        return
    end
    task.spawn(function()
        local npcFolder = workspace:WaitForChild("NPCS", 200)
        if not npcFolder then
            return
        end
        local deadline = os.clock() + 120
        while os.clock() < deadline do
            if BoundReplicas[replica] then
                return
            end
            for _, child in npcFolder:GetChildren() do
                print("child", child)
                if child:IsA("Model") and child:GetAttribute("NPCReplicaId") == replica.Id then
                    bindExpeditionNpc(child, replica)
                    return
                end
            end
            task.wait(1)
        end
    end)
end)
