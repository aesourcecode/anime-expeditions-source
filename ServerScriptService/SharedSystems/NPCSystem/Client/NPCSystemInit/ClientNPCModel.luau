local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Actions = require(ReplicatedStorage.FusionPackage.Actions)
local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local CreatedNPCModels = {} -- [replica] = npcModel

local function createNPC(replica: ReplicaClient.Replica)
    if CreatedNPCModels[replica] then
        return CreatedNPCModels[replica]
    end

    local unitName: string? = replica.Data.Unit
    local modelCFrame: CFrame? = replica.Data.CFrame
    if not unitName or not modelCFrame then
        return
    end

    if not replica.Maid or (replica.IsActive and not replica:IsActive()) then
        return
    end
    local npcMaid = Maid.new()
    local npcModel: Model? = UnitUtils:BuildUnitClient(unitName, { Skin = replica.Data.Skin, Scale = 1.1 })

    if not replica.Maid or (replica.IsActive and not replica:IsActive()) then
        if npcModel then
            npcModel:Destroy()
        end
        return
    end
    CreatedNPCModels[replica] = npcModel

    npcMaid:GiveTask(function()
        if CreatedNPCModels[replica] then
            CreatedNPCModels[replica] = nil
        end
    end)

    replica.Maid:Add(npcMaid)

    npcMaid:GiveTask(npcModel)
    npcModel:PivotTo(modelCFrame)
    npcModel:SetAttribute("Gradient", replica.Data.Gradient)
    npcModel:SetAttribute("NPCReplicaId", replica.Id)
    npcModel.Parent = workspace.NPCS

    local name: string? = replica.Data.Name
    npcModel:SetAttribute("ObjectText", name)

    if replica.Data.Animation then
        local animation = ReplicatedStorage.Assets.Animations:FindFirstChild(replica.Data.Animation)
        if animation then
            GeneralUtils:PlayAnimation(npcModel, animation, Enum.AnimationPriority.Action, true)
        end
    end

    -- CFrame
    replica:OnChange(
        function(action: "Set" | "SetValues" | "TableInsert" | "TableRemove", path: { any }, param1, param2)
            if path[1] == "CFrame" then
                local cframe: CFrame? = param1
                if cframe then
                    npcModel:PivotTo(cframe)
                end
            end
        end
    )

    -- Dialogue
    local dialogue = replica.Data.Dialogue
    local maxActivationDistance = replica.Data.MaxActivationDistance

    if dialogue then
        if typeof(dialogue) == "Instance" and dialogue:IsA("ModuleScript") then
            dialogue = require(dialogue)
        end

        npcModel:SetAttribute("ActionText", "Speak")
        npcModel:SetAttribute("MaxActivationDistance", maxActivationDistance or 10)
        npcModel:AddTag("Interactable")

        Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(npcModel, function()
            local updatedDialogue = replica.Data.Dialogue
            if typeof(updatedDialogue) == "Instance" and updatedDialogue:IsA("ModuleScript") then
                updatedDialogue = require(updatedDialogue)
            end

            local dialogue = TableUtils.Merge({
                Name = replica.Data.Name,
                Unit = replica.Data.Unit,
                Skin = replica.Data.Skin,
                Gradient = replica.Data.Gradient
            }, updatedDialogue)

            Nodes.PROMPT_DIALOGUE:FireSelf(dialogue)
            replica:FireServer("Interacted")
        end)
    end

    -- Actions
    local function updateActions(actions: {}?)
        if not actions then
            npcMaid.ActionListener = nil
            npcModel:SetAttribute("ActionText", nil)
            npcModel:SetAttribute("MaxActivationDistance", nil)
            npcModel:RemoveTag("Interactable")
            return
        end

        npcModel:SetAttribute("ActionText", "Speak")
        npcModel:SetAttribute("MaxActivationDistance", maxActivationDistance or 10)
        npcModel:AddTag("Interactable")

        npcMaid.ActionListener = Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(npcModel, function()
            for _, action in actions do
                if typeof(action) == "string" then
                    Actions[action]()
                elseif typeof(action) == "table" then
                    Actions[action.Action](table.unpack(action.Arguments or {}))
                end
            end
        end)
    end
    updateActions(replica.Data.Actions)

    -- Sub Text
    local function updateSubText()
        local subText = replica.Data.SubText or {}
        if #subText > 0 then
            for index = 1, 3 do
                local parameters = subText[index] or {}
                local attributeIndex = if index == 1 then "" else index
                for _, parameter in { "Text", "Icon", "Gradient" } do
                    local attribute = `Sub{parameter}{attributeIndex}`
                    npcModel:SetAttribute(attribute, parameters[parameter])
                end
            end
            npcModel:AddTag("NPCOverhead")
        else
            npcModel:RemoveTag("NPCOverhead")
        end
    end
    updateSubText()
    replica:OnChange(function(_, path: { string })
        if path[1] == "SubText" then
            updateSubText()
        end
        if path[1] == "Actions" then
            updateActions(replica.Data.Actions)
        end
    end)

    Nodes.NPC_MODEL_REPLICATED:FireSelf(npcModel, replica)

    return npcModel
end
-- catch up for existing replicas
Nodes.NPC_REPLICAS_READY:Connect(
    function() --unnecessary in THIS module because it's required by the script creating this node. i'm setting a precedent
        for replica in Nodes.NPC_GET_REPLICAS:InvokeSelf() do
            createNPC(replica)
        end
    end
)

-- new replicas
Nodes.NPC_REPLICA_RECEIVED:Connect(createNPC)

task.defer(function()
    Nodes.NPC_MODELS_READY:FireSelf()
end)

return {}
